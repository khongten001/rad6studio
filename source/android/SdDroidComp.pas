{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit SdDroidComp;

{ D6 Studio - the Android compiler: Delphi 7 Pascal without pointers compiled into a DEX file.

  The units are parsed by SdPasCheck's tree mode (Error Insight's grammar, one parser), declared into SdDroidSyms'
  model, and their code generated through SdDex's assembler. The program's runtime is Pascal too: the units System,
  SysUtils ... of the search path, compiled with it; System holds the helpers the generated code calls (_StrCat,
  _Raise ...). A program becomes a class whose static main() runs the units' initialization and the program's
  block, started by an Activity the compiler adds (Main), which shows what the program wrote.

  The generated code:
  * a routine's frame: v0 .. v5 scratch registers for the instructions with 4-bit register fields, then the locals
    and the temporaries; the arguments (and this) at the frame's end, copied into locals on entry;
  * a class of the program rooted at TObject: Java's <init>() makes the object and sets its fields, the Pascal
    constructors are virtual methods called after it (Create ...); a class with a Java ancestor gets Java
    constructors (<init>(...));
  * var parameters: one-element arrays, written back after the call;
  * exceptions: raise throws System._Raise(E) (the object in a Throwable) with its stack trace filled at the raise, a
    handler catches every Throwable and
    tests its object (System._ExceptObject) against its 'on' types; finally blocks are copied onto every way out. }

interface

uses
  SysUtils, Classes, SdPasLex, SdPasCheck, SdDex, SdDroidSyms, SdHash, SdDroidForms, SdFileNames, SdDroidRules, SdCompat;

const
  { the unit of Run | Apply Form Changes, and its Java package }
  ReloadUnit = 'D6SFormReload';
  ReloadPackage = 'd6sformreload';

type
  EDroid = class(Exception)
  public
    FileName: string;
    Line, Col: Integer;
  end;

  TDroidUnit = class
  public
    Name, FileName, Pkg, Desc: string;
    Tree: TPasCheck;
    Intf, Impl: TDScope;
    IntfUses, ImplUses: TList;     // TDroidUnit
    IntfDone, ImplDone, Generated, Inited: Boolean;
    IsProgram: Boolean;
    DfmClass: string;              // the class of the unit's form (its .dfm), '' none
    LineCount: Integer;            // its source's lines
    Globals: TList;                // TDSym: variables and typed constants of the unit
    Routines: TList;               // TDSym: the unit's routines with bodies
    Types: TList;                  // TDType: its classes, to generate
    InitNode, FinalNode: Integer;
    { a routine's own constants and types (a TDScope each, owned) by its routine node: declared before the code is
      generated, so that its typed constants are the unit's static fields and its classes are generated with the unit's }
    LocalScopes: TStringList;
    ThreadVarCount: Integer;       // its threadvars
    constructor Create;
    destructor Destroy; override;
    function LocalScope(Node: Integer): TDScope;
    { the routine's scope of LocalScopes that declares S; nil: S is the unit's }
    function ScopeOf(S: TDSym): TDScope;
  end;

  { a source's text as its program has it - an editor's unsaved text, a designer's form; False: the file's }
  TDroidSourceFunc = function(const FileName: string; out Text: string): Boolean of object;
  { the compile reached FileName (Line its lines, TotalLines those of every file read so far); False: it stops }
  TDroidProgressFunc = function(const FileName: string; Line, TotalLines: Integer): Boolean of object;

  TDroidCompiler = class
  private
    FUnits: TStringList;
    FOrder: TList;
    FBuiltin: TDScope;
    FTypes: TList;                 // the types the compiler made (freed with it)
    FDex: TDexFile;
    FCur: TDroidUnit;
    FProgram: TDroidUnit;
    FSystem: TDroidUnit;
    FAnon: Integer;                // anonymous types numbered
    FTypeSyms: TList;              // the signatures of procedural types (freed with the compiler)
    FPendingPointers: TList;       // pointer types whose pointee is not declared yet (TDType, dtPointer)
    FTotalLines: Integer;          // the lines of the units read so far
    FLibrary: Boolean;             // the program is a library (an Android library, .aar)
    FExportNode: Integer;          // its exports clause's node (-1 none)
    FReloadFile, FReloadText: string; // the unit of Apply Form Changes, made by ReloadUnitText
    procedure MakeBuiltins;
    function NewType(Kind: TDTypeKind; const Name, Desc: string): TDType;
    { T = type Base: a type of its own, Base's representation }
    function DistinctType(Base: TDType; const Name, UnitName: string): TDType;
    function FindFile(const UnitName: string): string;
    { unit Name, read and declared once: from InPath (a uses clause's in, its folder that of the file naming it) when
      given, else from the search path }
    function LoadUnit(const Name: string; Tok: Integer; const InPath: string = ''): TDroidUnit;
    procedure ParseUnit(U: TDroidUnit);
    { a source's text: SourceFunc's, else the file's }
    function SourceText(const FileName: string): string;
    { ProgressFunc told of U (Read: its lines counted); EDroid when it says stop }
    procedure Reached(U: TDroidUnit; Read: Boolean);
    procedure DeclareIntf(U: TDroidUnit);
    procedure DeclareImpl(U: TDroidUnit);
    { the program's variables whose address @ takes (AddressedNames): kept in boxes - before any code, which reaches
      them through their boxes }
    procedure MarkAddressed;
    { the fields among Scope's members named in Names, and the fields read by properties named there: boxed }
    procedure MarkMembers(Scope: TDScope; Names: TStringList);
    procedure UsesList(U: TDroidUnit; Node: Integer; List: TList);
    procedure DeclList(U: TDroidUnit; Node: Integer; Scope: TDScope; InImpl: Boolean);
    procedure GenerateUnit(U: TDroidUnit);
    procedure DeclareRoutineLocals(U: TDroidUnit);
    procedure JavaInits(U: TDroidUnit; T: TDType; Cls: TDexClass; const Super: string);
    procedure RecordBytes(U: TDroidUnit; T: TDType; Cls: TDexClass; Put: Boolean);
    procedure GenerateThreadVars(U: TDroidUnit; Cls: TDexClass);
    procedure GenerateClass(U: TDroidUnit; T: TDType);
    procedure GenerateMain;
    { a library's exports clause into LibExports, each routine checked: Java calls it }
    procedure ResolveExports;
    { a library's class D7Exports: init - the units' initialization and the library's block, once - and a static method
      for each export that calls its routine }
    procedure GenerateExports;
    { the unit of Apply Form Changes: for each form or frame of FormTexts that ReloadFrom's text differs from, a routine
      that gives a running one the changes, ApplyForms calling them through Forms.ApplyFormChanges; '' when nothing
      changed or ReloadWhy says why the program must be built and run again }
    function ReloadUnitText: string;
  public
    SearchPath: TStringList;
    { the texts of the sources the program that compiles holds (nil: the files) }
    SourceFunc: TDroidSourceFunc;
    { the compile's position (nil: none) }
    ProgressFunc: TDroidProgressFunc;
    { the files of the APK's assets the forms need (their pictures): names, SdDroidForms.TDroidAsset objects }
    Assets: TStringList;
    Defines: TStringList;
    AppPackage: string;            // the Java package of the program's Activity
    { a library's exports, after a compile: the name Java calls it by = its routine's method reference ('Lpkg/Unit;->
      name(..)R') }
    LibExports: TStringList;
    ThemeMode: Integer;            // the program's theme: 0 the device's, 1 light, 2 dark (System.ThemeMode)
    ControlsLook: Integer;         // the controls' look: 0 as designed, 1 the device's widgets (System.ControlsLook)
    { the top app bar (System._SetAppBar): its ground (0 the theme's, 1 the primary colour, 2 AppBarColor, 3 none), the
      title's colour (a TColor, clDefault: the ground's), the shadow in dp (-1 the theme's), the subtitle }
    AppBarKind, AppBarColor, AppBarTitleColor, AppBarElevation: Integer;
    AppBarSubtitle: string;
    { the error of the last compile }
    ErrorText: string;
    ErrorFile: string;
    ErrorLine, ErrorCol: Integer;
    { the program's forms and frames after a compile: unit names, their .dfm texts as TDroidAsset objects (owned), in the
      order their units were read }
    FormTexts: TStringList;
    { Run | Apply Form Changes: the texts of FormTexts the running program was built with (nil: a program is compiled).
      CompileProgram's Dex is then a part loaded beside the running program - the package ReloadPackage, its unit's
      ApplyForms -, or '' when ReloadCount is 0: no change, or ReloadWhy }
    ReloadFrom: TStrings;
    ReloadWhy: string;
    ReloadCount: Integer;           // the forms and frames changed
    { true types the generated code needs }
    TInt, TCard, TInt64, TByte, TWord, TShortInt, TSmallInt, TBool, TChar, TDouble, TSingle, TStr, TNil, TPChar, TVariant, TUntyped,
      TJObject, TJClass, TJThrowable, TObj: TDType;
    TFile, TText: TDType;          // file, TextFile (Text): System's TFileVar
    TIntf, TGuid: TDType;          // System's IInterface - the root of the program's interfaces - and TGUID
    constructor Create;
    destructor Destroy; override;
    { the program's classes.dex; False: ErrorText says why }
    function CompileProgram(const FileName: string; out Dex: string): Boolean;
    { the DEX being built (valid after CompileProgram): a mixed build adds C++ classes to it, then calls Build itself }
    property DexFile: TDexFile read FDex;
    { the program class's descriptor (valid after CompileProgram): a mixed build's Activity runs its $init before the
      C++ code, so the RTL (System, Application, Forms) is ready; '' before a compile }
    function ProgramClassDesc: string;
    { the class model the units compiled so far declare, as pipe-delimited lines, for the C++ front end to know the RTL's
      classes: C|Name|Desc|Super, M|OwnerDesc|JvmName|Proto|Static(0/1), and for a property with a routine accessor
      G|OwnerDesc|Prop|PropDesc|GetterJvm|GetterProto / S|...|SetterJvm|SetterProto, or with a field accessor
      GF|OwnerDesc|Prop|PropDesc|FieldJvm|FieldDesc / SF|... }
    procedure DumpModel(Strings: TStrings);
    { the unit-level routines (free procedures/functions) of the units compiled so far, as the C++ front end's ExtFuncs
      lines 'Name=OwnerDesc|JvmName|Proto|RetDesc' - so C++ code can call the RTL's own routines (ShowMessage, ...).
      A name is written once (its first overload) }
    procedure DumpRoutines(ExtFuncs: TStrings);
    { the units compiled, in their order of initialization }
    function UnitCount: Integer;
    function UnitAt(I: Integer): TDroidUnit;
    { Into: the permissions the units compiled ask Android for - a unit names one with the directive
      PERMISSION 'android.permission.X' (AndroidNet's the network) -, each once }
    procedure UnitPermissions(Into: TStrings);
    { the last compile's source was a library; the Java class of its exports (D7Exports), its descriptor }
    property IsLibrary: Boolean read FLibrary;
    function ExportsClass: string;
    { the program's or library's name, as its source names it }
    function ProgramName: string;
    { Into: the arguments of the directive Name in the units compiled, the program's too, each once, quotes taken out -
      PERMISSION's, INTENTFILTER's (an intent the program takes: its action and MIME type, AndroidShare's), QUERY's (an
      intent of other apps the program looks for: AndroidSpeech's speech engine), SERVICE's (a class of the program
      Android makes as a service: its Java name and foreground type, AndroidService's) }
    procedure UnitDirectives(const Name: string; Into: TStrings);
  end;

implementation

const
  ScratchRegs = 6;                 // v0 .. v5
  ArgBase = $4000;                 // the arguments' registers until the frame is known

  { the compiler's own routines }
  inExit = 1; inBreak = 2; inContinue = 3; inInc = 4; inDec = 5; inOrd = 6; inChr = 7; inLength = 8;
  inSetLength = 9; inHigh = 10; inLow = 11; inAssigned = 12; inWriteln = 13; inWrite = 14; inTrunc = 15;
  inRound = 16; inAbs = 17; inOdd = 18; inSucc = 19; inPred = 20; inSizeOf = 21; inHalt = 22; inInclude = 23;
  inExclude = 24; inNew = 25; inDispose = 26; inRead = 27; inReadln = 28; inBlockRead = 29; inBlockWrite = 30;
  inGetMem = 31; inFreeMem = 32; inReallocMem = 33; inAllocMem = 34; inFillChar = 35; inMove = 36; inTypeOf = 37;

type
  TItemKind = (ikValue, ikType, ikUnit, ikRoutine, ikVoid, ikLoc);
  TLocKind = (lkNone, lkReg, lkStatic, lkField, lkArray, lkBox, lkProp, lkStrChar, lkBytes);

  TIntArray = array of Integer;
  { a dry run's saved state: what a look at an expression's type or value without its code puts back }
  TDryState = record
    Emit: Boolean;
    Mark, MaxReg: Integer;
  end;
  PItem = ^TItem;
  { an expression or designator while it is analysed or generated }
  TItem = record
    Kind: TItemKind;
    Typ: TDType;
    Sym: TDSym;
    Reg: Integer;                  // ikValue: its register
    Loc: TLocKind;                 // where it can be assigned
    ObjReg, IdxReg: Integer;       // lkField / lkProp: the object; lkArray: the array and the index; lkBytes: a
                                   // ByteBuffer over a record's bytes (TDType.VarStore) and the value's offset there
    FieldRef: string;              // lkStatic / lkField
    IsConst: Boolean;
    Value: TDConstValue;
    Unit_: TDroidUnit;
    SelfReg: Integer;              // ikRoutine: the object a method is called on (-1 none)
    Super: Boolean;                // ikRoutine: inherited
    ClassRef: Boolean;             // ikType used as a class reference (TFoo.Create)
    ClassReg: Integer;             // a constructor called through a class reference's value (C.Create): the register of
                                   // its java.lang.Class (-1: the class named)
    StrLoc: PItem;                 // lkStrChar: the string's own place
    PropArgs: array of Integer;    // lkProp of an array property: its index arguments' registers, a wide one's two
    PropIndexed: Boolean;          // ... given (its brackets read)
    Recast: Boolean;               // an absolute variable of another object type: its value checked as its type when read
    PtrReg, PtrIdx: Integer;       // a place in what a pointer's P^ holds: the pointer (System's TPtr) and the element's
                                   // index in its array - a view's element, given back after a store
  end;

  TLoop = record
    BreakL, ContinueL: TDexLabel;
    TryDepth: Integer;
  end;

  TTryRec = record
    IsFinally: Boolean;
    Node: Integer;                 // the finally's statements
    Handler: TDexLabel;
    SegStart: TDexLabel;
    Segments: array of TDexLabel;  // start, end, start, end ...
  end;

  { what reads a unit's syntax tree: its tokens, its nodes' kinds and children }
  TTreeUser = class
  public
    C: TDroidCompiler;
    U: TDroidUnit;
    T: TPasCheck;
    function Tok(I: Integer): PToken;
    function TokStr(I: Integer): string;
    function NodeKind(N: Integer): TPasNodeKind;
    { child Index of node N (-1: none) }
    function Child(N, Index: Integer): Integer;
    function ChildCount(N: Integer): Integer;
    { an expression node N's operands (its children) and its operators (the token after each operand but the last);
      the operands' count }
    function SplitChain(N: Integer; out Ops, Opnds: TIntArray): Integer;
  end;

  TGen = class(TTreeUser)
  private
    Code: TDexCode;
    Routine: TDSym;
    Locals: TDScope;
    SelfType: TDType;
    SelfReg: Integer;
    ResultReg: Integer;
    ExitL: TDexLabel;
    EndLine: Integer;              // the line of the body's closing end (0: none): its return's, where a step stops last
    NextReg, MaxReg: Integer;
    ArgWords: Integer;
    Emit: Boolean;
    Loops: array of TLoop;
    Tries: array of TTryRec;
    ExcRegs: array of Integer;     // the Throwables of the handlers being generated
    Calls: Integer;                // the calls generated or analysed so far (ArgCalls)
    CurStmt: Integer;              // the statement being generated: where an error without a node is
    Withs: array of TItem;         // the objects of the with statements around: their type and register
    OuterLocals: TDScope;          // a nested routine's: the scope of the routine around it
    Nested: TList;                 // the routines declared inside this one, generated after it
    { a routine with nested routines keeps its parameters and variables in boxes (one-element arrays) listed in its
      frame (FrameReg), which its nested routines get as their first argument (UpFrameReg: the frame of the routine
      around this one) }
    HasFrame: Boolean;
    FrameReg, UpFrameReg: Integer;
    FrameNames: TStringList;       // the names the nested routines use: the parameters and variables boxed
    AddrNames: TStringList;        // the names @ takes the address of in the routine: those variables boxed too
    TakeAddr: Boolean;             // the next designator is @'s: a routine it names is not called
    CallWant: TDType;              // the type the designator being called is wanted as (AllocMem's block)
    DexClass: TDexClass;           // the class its routines go into
    GotoLabels: TStringList;       // the routine's labels: their DEX labels (TDexLabel in Objects), made when first named
    procedure Error(N: Integer; const Msg: string);
    function LabelOf(const Name: string): TDexLabel;
    procedure GotoStmt(N: Integer);
    { registers }
    function Alloc(Typ: TDType): Integer;
    function AllocWords(N: Integer): Integer;
    procedure Release(Mark: Integer);
    function Scratch(Reg: Integer; Typ: TDType; Slot: Integer): Integer;
    procedure Move(Dst, Src: Integer; Typ: TDType);
    procedure LoadConst(Reg: Integer; Typ: TDType; const V: TDConstValue);
    procedure LoadInt(Reg: Integer; V: Int64; Wide: Boolean);
    procedure Invoke(Op: Byte; const Method: string; const Regs: array of Integer; Words: Integer);
    procedure MoveResult(Reg: Integer; Typ: TDType);
    { names }
    function Lookup(const Name: string): TDSym;
    { expressions }
    function Expr(N: Integer; Want: TDType): TItem;
    function ExprType(N: Integer): TDType;
    function Operand(N: Integer; Want: TDType): TItem;
    function Binary(N: Integer; const Ops: array of Integer; const Opnds: array of Integer; Lo, Hi: Integer;
      Want: TDType): TItem;
    function Desig(N: Integer; Want: TDType; AsStatement: Boolean): TItem;
    function ApplyPart(var It: TItem; P: Integer; IsLast, AsStatement: Boolean): Boolean;
    { @ of designator D: a Pointer (Delphi 7's @ without $T+) }
    function AddrOf(D: Integer; Want: TDType; N: Integer): TItem;
    { the pointer in register P moved by the number of elements in register Count (Minus: back): a pointer of its own }
    function PtrMove(P, Count: Integer; Minus: Boolean): Integer;
    { PChar + N, N + PChar, PChar - N, PChar - PChar: Delphi 7's pointer arithmetic }
    function PtrArith(const A, B: TItem; Minus: Boolean; NA, NB: Integer): TItem;
    { a simple value as a Variant (boxed), a Variant as a simple value of type Typ (Delphi 7's conversions) }
    function VarBox(const It: TItem; N: Integer): TItem;
    function VarUnbox(const It: TItem; Typ: TDType; N: Integer): TItem;
    { A Op B with a Variant: System._VarOp }
    function VarBinary(const A, B: TItem; Op: PToken; NA, NB: Integer): TItem;
    function ArgCalls(N: Integer; Want: TDType): Boolean;
    procedure ArgOrder(Args: TList; S: TDSym; var Order: array of Integer);
    function CallItem(var It: TItem; ArgsNode: Integer; AsStatement: Boolean): TItem;
    function ChooseOverload(First: TDSym; ArgsNode: Integer; out Err: string): TDSym;
    function Intrinsic(Sym: TDSym; ArgsNode, N: Integer; AsStatement: Boolean): TItem;
    function Load(const It: TItem; N: Integer): TItem;
    function Convert(const It: TItem; Typ: TDType; N: Integer; Explicit: Boolean): TItem;
    procedure Store(const Dst: TItem; const Val: TItem; N: Integer);
    function Compatible(From, Dest: TDType): Integer;
    function ToStr(const It: TItem; N: Integer): TItem;
    function ArgList(N: Integer): TList;
    procedure Branch(N: Integer; Target: TDexLabel; JumpIf: Boolean);
    function CompareOp(Op: Integer; const A, B: TItem; N: Integer; Target: TDexLabel; JumpIf: Boolean): Boolean;
    function ConstItem(const V: TDConstValue): TItem;
    function IsOp(TokI: Integer; Sym: TSymbolId): Boolean;
    function IsKwOp(TokI: Integer; K: TKeyword): Boolean;
    function RangeType(const Ops, Opnds: array of Integer; Lo, Hi: Integer): TDType;
    procedure BranchRange(N: Integer; const Ops, Opnds: array of Integer; Lo, Hi: Integer; Target: TDexLabel;
      JumpIf: Boolean);
    procedure AllocArray(Reg: Integer; Typ: TDType);
    { Reg: a new array of type Desc of Len (a register) elements of type Elem, each its first value }
    procedure NewElems(Reg, Len: Integer; const Desc: string; Elem: TDType);
    { the elements From .. Len - 1 (registers) of the array in Reg given their first values (InitValue), when Elem's
      need one; From's register counts on }
    procedure InitElems(Reg, From, Len: Integer; Elem: TDType);
    function ArrayLen(Arr: Integer): Integer;
    { a block of Size bytes (a register) for a pointer of type PT: a pointer to an array of its pointee - as many as fit,
      at least one; a pointer to a static array: that array of as many elements, in a box of its own; an untyped
      pointer's: bytes -; Old (a register, -1 none): a block whose elements are copied, as many as both hold }
    function MemBlock(PT: TDType; Size, Old: Integer): Integer;
    { FillChar(Dst, Count, Value): an array's elements from Dst on, as many as Count bytes hold, of Value's bytes; a
      whole variable that is no array its first value (Value 0) }
    procedure FillMem(const Dst: TItem; Count, Value: Integer; N: Integer);
    { Move(Src, Dst, Count): as many array elements as Count bytes hold, from Src's on to Dst's on; whole variables of
      one type: a copy }
    procedure MoveMem(const Src, Dst: TItem; Count: Integer; N: Integer);
    { an array's element place for a whole static array (its first) or an element already; the element's type }
    function ElemPlace(const It: TItem; N: Integer): TItem;
    { New(P, Init(...)), Dispose(P, Done): the call D (a method of the object type, its arguments) made on P^ }
    procedure CallOnPointee(const P: TItem; D: Integer);
    procedure InitValue(Reg: Integer; Typ: TDType);
    function MethodRef(S: TDSym): string;
    function NewItem(Kind: TItemKind; Typ: TDType): TItem;
    function Dest4(Reg, Slot: Integer): Integer;
    function TypeOfName(N: Integer): TDType;
    function MemberItem(S: TDSym; ObjReg: Integer): TItem;
    { field S of the object ObjReg: its place - the field, or the box it holds when its address is taken }
    function FieldItem(S: TDSym; ObjReg: Integer): TItem;
    { field S of a record's variant part in the record ObjReg: its place in the record's bytes }
    function BytesItem(S: TDSym; ObjReg: Integer): TItem;
    { the place Delta bytes after It's (lkBytes), its value of type Typ; Idx: a register of a number of Typ's sizes to
      add too (-1: none) }
    function BytesAt(const It: TItem; Delta, Idx: Integer; Typ: TDType): TItem;
    { a set of up to 64 elements (a long, element E bit E) at Off in Delphi 7's bytes: read, written }
    function SmallSetGet(BB, Off: Integer; Typ: TDType): Integer;
    procedure SmallSetPut(BB, Off, Reg: Integer; Typ: TDType);
    procedure WithStmt(N: Integer);
    function MethodPtr(const It: TItem; Want: TDType; N: Integer): TItem;
    function CallProc(const It: TItem; ArgsNode: Integer): TItem;
    { a typed pointer's pointee; P^: the element its TPtr points at }
    function Pointee(Typ: TDType; N: Integer): TDType;
    function Deref(const It: TItem; N: Integer; Delta: Integer = -1): TItem;
    procedure ViewSync(PtrReg, IdxReg: Integer; Push: Boolean);
    function NeedsView(F, Typ: TDType; N: Integer): Boolean;
    function PtrView(const It: TItem; Typ: TDType; N: Integer): TItem;
    function Overlay(const Base: TItem; Typ: TDType; N: Integer): TItem;
    function SizedPtr(Arr, Idx: Integer; Typ, PT: TDType): Integer;
    { Delphi 7's layout of a value in the bytes of a ByteBuffer BB (a register) at the offset in register Off: V written
      (PutValue), Dst read (GetValue) - typed files, untyped files' blocks; a record through its $put / $get, a static
      array element by element }
    procedure PutValue(BB, Off: Integer; const V: TItem; Typ: TDType; N: Integer);
    procedure GetValue(BB, Off: Integer; const Dst: TItem; Typ: TDType; N: Integer);
    procedure ElemLoop(BB, Off, Arr: Integer; Typ: TDType; Put: Boolean; N: Integer);
    function AddConst(Reg, Delta: Integer): Integer;
    function Narrowed(Reg: Integer; Op: Byte): Integer;
    { the I/O check after a file routine, under $I+ at the statement (the default) }
    procedure IOCheck;
    procedure FileWrite(const F: TItem; Args: TList; Line: Boolean);
    procedure FileRead(const F: TItem; Args: TList; Line: Boolean);
    procedure BlockIO(Args: TList; IsRead: Boolean);
    { Write's and Writeln's arguments from From on as one text, their widths and decimals Delphi's }
    function ArgsText(Args: TList; From: Integer): TItem;
    function VarArgBox(NArg: Integer; P: TDSym; var Box: Integer; var Loc: TItem): Integer;
    { the value of parameter P's default, an argument left out: its expression is a node of the unit that declares P }
    function DefaultArg(P: TDSym): TItem;
    { a pointer (System's TPtr, the elements' Delphi 7 size) to A: an element of an array, a whole array's first, a
      variable's box; else a box of its own with A's value - Box and Loc, for VarArgBack when WriteBack }
    function RefOf(const A: TItem; N: Integer; WriteBack: Boolean; var Box: Integer; var Loc: TItem): Integer;
    { RefOf's box (Box >= 0) written back into its variable Loc }
    procedure WriteBoxBack(Box: Integer; const Loc: TItem; N: Integer);
    procedure VarArgBack(Box: Integer; const Loc: TItem; P: TDSym; N: Integer);
    function Box(const V: TItem): Integer;
    function Unbox(Reg: Integer; Typ: TDType): Integer;
    function SetCons(N: Integer; Want: TDType): TItem;
    { the expression N is a bracket list alone: [a, b ...] }
    function IsBracketList(N: Integer): Boolean;
    { [a, b ...] as an open array of Want: its elements converted - for an array of const, TVarRecs of their kinds }
    function ArrayCons(N: Integer; Want: TDType): TItem;
    procedure InBranch(const X: TItem; SetNode: Integer; Target: TDexLabel; JumpIf: Boolean);
    procedure CopyRecord(Reg: Integer; Typ: TDType);
    { the elements of an array value '(a, b ...)' or the fields of a record value '(X: a; ...)' of the node N into
      Dst, made already: a structured constant }
    procedure StructValue(const Dst: TItem; Typ: TDType; N: Integer);
    { a call of System's large-set helper _Name (its signature Sig after the name); its result in a new register of
      ResultType (nil: none, -1 returned) }
    function HasNestedRoutines(Body: Integer): Boolean;
    { a parameter or variable of this routine its nested routines may use: kept in a box of the frame }
    function InFrame(const Name: string): Boolean;
    { the variable Name kept in a box: a nested routine uses it, or @ takes its address }
    function NeedsBox(const Name: string): Boolean;
    { Value's register in a new box of Typ (WithValue False: the box holds the type's default) }
    function BoxOf(Reg: Integer; Typ: TDType; WithValue: Boolean): Integer;
    procedure BuildFrame;
    { the register holding the frame of Owner, this routine or one around it }
    function FrameOf(Owner: TDSym; N: Integer): Integer;
    { the registers of a property accessor's call: the object, the index arguments, the index specifier's constant }
    function PropCallRegs(const It: TItem; out Words: Integer): TIntArray;
    { the brackets P of an array property's item (or of an object's default property) read as its index arguments }
    procedure IndexProperty(var It: TItem; P: Integer);
    { the index K of an array or a string: any ordinal - Boolean, Char, an enumeration - by its ordinal value }
    function IndexValue(K: Integer): TItem;
    { a dry run begins: no code, the registers it takes given back by EndDry }
    procedure BeginDry(out S: TDryState);
    procedure EndDry(const S: TDryState);
    { It is an array property not indexed yet }
    function IsArrayProp(const It: TItem): Boolean;
    { System's helper _Name of signature Sig called with Regs (Words of them); its result (ResultType: nil none) in Dest,
      else in a register of its own: that register }
    function SystemCall(const Name, Sig: string; const Regs: array of Integer; Words: Integer; ResultType: TDType;
      Dest: Integer = -1): Integer;
    { It as a value of the large set type Typ: a set of up to 64 elements made a BitSet }
    function BigSet(const It: TItem; Typ: TDType; N: Integer): TItem;
    function SymItem(S: TDSym; N: Integer): TItem;
    { statements }
    procedure Stmt(N: Integer);
    procedure StmtList(N: Integer);
    procedure SimpleStmt(N: Integer);
    procedure IfStmt(N: Integer);
    procedure CaseStmt(N: Integer);
    procedure ForStmt(N: Integer);
    procedure WhileStmt(N: Integer);
    procedure RepeatStmt(N: Integer);
    procedure TryStmt(N: Integer);
    procedure RaiseStmt(N: Integer);
    procedure JumpOut(Target: TDexLabel; TryDepth: Integer);
    procedure OpenSegment(var R: TTryRec);
    procedure CloseSegment(var R: TTryRec);
  public
    constructor Create(AC: TDroidCompiler; AU: TDroidUnit; ACode: TDexCode; ARoutine: TDSym; ASelf: TDType);
    procedure DeclareLocals(N: Integer);
    procedure Body(N: Integer);
    procedure Finish(ResultType: TDType);
    procedure InitGlobal(S: TDSym);
    procedure InitField(F: TDSym; ObjReg: Integer);
    { the fields of T in the object ObjReg: their initial values }
    procedure InitFields(T: TDType; ObjReg: Integer);
    procedure JavaConstructorStart(S: TDSym);
  end;

{ ---- the unit and the compiler -------------------------------------------------------------------------------- }

constructor TDroidUnit.Create;
begin
  inherited Create;
  IntfUses := TList.Create;
  ImplUses := TList.Create;
  Globals := TList.Create;
  Routines := TList.Create;
  Types := TList.Create;
  LocalScopes := TStringList.Create;
  LocalScopes.Sorted := True;
  InitNode := -1;
  FinalNode := -1;
end;

destructor TDroidUnit.Destroy;
var
  I: Integer;
begin
  for I := 0 to LocalScopes.Count - 1 do LocalScopes.Objects[I].Free;
  LocalScopes.Free;
  Tree.Free;
  Impl.Free;
  Intf.Free;
  IntfUses.Free;
  ImplUses.Free;
  Globals.Free;
  Routines.Free;
  Types.Free;
  inherited;
end;

function TDroidUnit.LocalScope(Node: Integer): TDScope;
var
  I: Integer;
begin
  if LocalScopes.Find(IntToStr(Node), I) then Result := TDScope(LocalScopes.Objects[I]) else Result := nil;
end;

function TDroidUnit.ScopeOf(S: TDSym): TDScope;
var
  I: Integer;
begin
  for I := 0 to LocalScopes.Count - 1 do
  begin
    Result := TDScope(LocalScopes.Objects[I]);
    if Result.FindHere(S.Name) = S then Exit;
  end;
  Result := nil;
end;

procedure RaiseAt(U: TDroidUnit; Tok: Integer; const Msg: string);
var
  E: EDroid;
begin
  E := EDroid.Create(Msg);
  if U <> nil then
  begin
    E.FileName := U.FileName;
    if (U.Tree <> nil) and (Tok >= 0) and (Tok < U.Tree.TokenCount) then
    begin
      E.Line := U.Tree.Token(Tok).Line;
      E.Col := U.Tree.Token(Tok).Col;
    end;
  end;
  raise E;
end;

constructor TDroidCompiler.Create;
begin
  inherited Create;
  FUnits := TStringList.Create;
  FUnits.Sorted := True;
  FUnits.CaseSensitive := False;
  AppBarTitleColor := $20000000;
  AppBarElevation := -1;
  FOrder := TList.Create;
  FTypes := TList.Create;
  FTypeSyms := TList.Create;
  FPendingPointers := TList.Create;
  SearchPath := TStringList.Create;
  LibExports := TStringList.Create;
  Assets := TStringList.Create;
  FormTexts := TStringList.Create;
  Defines := TStringList.Create;
  Defines.Add('ANDROID');
  Defines.Add('D7DROID');
  AppPackage := 'org.d6studio.app';
  MakeBuiltins;
end;

destructor TDroidCompiler.Destroy;
var
  I: Integer;
begin
  for I := 0 to FUnits.Count - 1 do FUnits.Objects[I].Free;
  FUnits.Free;
  FOrder.Free;
  FBuiltin.Free;
  for I := 0 to FTypes.Count - 1 do TObject(FTypes[I]).Free;
  FTypes.Free;
  for I := 0 to FTypeSyms.Count - 1 do TObject(FTypeSyms[I]).Free;
  FTypeSyms.Free;
  FPendingPointers.Free;
  LibExports.Free;
  FDex.Free;
  SearchPath.Free;
  for I := 0 to Assets.Count - 1 do Assets.Objects[I].Free;
  Assets.Free;
  for I := 0 to FormTexts.Count - 1 do FormTexts.Objects[I].Free;
  FormTexts.Free;
  Defines.Free;
  inherited;
end;

function TDroidCompiler.UnitCount: Integer;
begin
  Result := FOrder.Count;
end;

function TDroidCompiler.UnitAt(I: Integer): TDroidUnit;
begin
  Result := FOrder[I];
end;

procedure TDroidCompiler.UnitPermissions(Into: TStrings);
begin
  UnitDirectives('PERMISSION', Into);
end;

procedure TDroidCompiler.UnitDirectives(const Name: string; Into: TStrings);
var
  I, J: Integer;
  T: TPasCheck;
  S: string;
begin
  Into.Clear;
  for I := 0 to UnitCount - 1 do
  begin
    T := UnitAt(I).Tree;
    if T = nil then Continue;
    for J := 0 to T.DirectiveCount - 1 do
      if SameText(T.Directives[J].Name, Name) then
      begin
        S := Trim(StringReplace(T.Directives[J].Arg, '''', '', [rfReplaceAll]));
        if (S <> '') and (Into.IndexOf(S) < 0) then Into.Add(S);
      end;
  end;
end;

function TDroidCompiler.DistinctType(Base: TDType; const Name, UnitName: string): TDType;
begin
  Result := NewType(Base.Kind, Name, Base.Desc);
  Result.Bits := Base.Bits;
  Result.Unsigned := Base.Unsigned;
  Result.Low := Base.Low;
  Result.High := Base.High;
  Result.UnitName := UnitName;
end;

function TDroidCompiler.NewType(Kind: TDTypeKind; const Name, Desc: string): TDType;
begin
  Result := TDType.Create(Kind, Name, Desc);
  FTypes.Add(Result);
end;

procedure TDroidCompiler.MakeBuiltins;

  function IntType(const Name: string; Bits: Integer; Unsigned: Boolean; Lo, Hi: Int64): TDType;
  begin
    Result := NewType(dtInt, Name, 'I');
    Result.Bits := Bits;
    Result.Unsigned := Unsigned;
    Result.Low := Lo;
    Result.High := Hi;
  end;

  procedure AddType(const Name: string; T: TDType);
  var
    S: TDSym;
  begin
    S := TDSym.Create(dsType, Name);
    S.Typ := T;
    if T.Sym = nil then T.Sym := S;
    FBuiltin.Add(S);
  end;

  procedure AddConst(const Name: string; T: TDType; I: Int64);
  var
    S: TDSym;
  begin
    S := TDSym.Create(dsConst, Name);
    S.Typ := T;
    S.Value.Typ := T;
    S.Value.I := I;
    FBuiltin.Add(S);
  end;

  procedure AddIntrinsic(const Name: string; Code: Integer);
  var
    S: TDSym;
  begin
    S := TDSym.Create(dsRoutine, Name);
    S.Flags := [rfIntrinsic];
    S.Intrinsic := Code;
    FBuiltin.Add(S);
  end;

begin
  FBuiltin := TDScope.Create(nil);
  TInt := IntType('Integer', 32, False, -2147483647 - 1, 2147483647);
  TCard := IntType('Cardinal', 32, True, 0, 4294967295);
  TByte := IntType('Byte', 8, True, 0, 255);
  TWord := IntType('Word', 16, True, 0, 65535);
  TShortInt := IntType('ShortInt', 8, False, -128, 127);
  TSmallInt := IntType('SmallInt', 16, False, -32768, 32767);
  TInt64 := NewType(dtInt64, 'Int64', 'J');
  TInt64.Bits := 64;
  TInt64.Low := Low(Int64);
  TInt64.High := High(Int64);
  TBool := NewType(dtBool, 'Boolean', 'Z');
  TBool.High := 1;
  TChar := NewType(dtChar, 'Char', 'C');
  TChar.High := 65535;
  TDouble := NewType(dtFloat, 'Double', 'D');
  TDouble.Bits := 64;
  TSingle := NewType(dtFloat, 'Single', 'F');
  TStr := NewType(dtString, 'string', 'Ljava/lang/String;');
  TNil := NewType(dtNil, 'Pointer', 'Ljava/lang/Object;');
  TPChar := NewType(dtPointer, 'PChar', 'Lsystem/TPtr;');
  TPChar.Elem := TChar;
  TVariant := NewType(dtVariant, 'Variant', 'Ljava/lang/Object;');
  { an untyped var / const parameter's: a pointer to the argument (System's TPtr), read through a typecast }
  TUntyped := NewType(dtPointer, 'untyped', 'Lsystem/TPtr;');
  TFile := NewType(dtFile, 'file', 'Lsystem/TFileVar;');
  TText := NewType(dtFile, 'TextFile', 'Lsystem/TFileVar;');
  TText.IsText := True;
  AddType('Integer', TInt);
  AddType('LongInt', TInt);
  AddType('NativeInt', TInt);
  AddType('Cardinal', TCard);
  AddType('LongWord', TCard);
  AddType('DWORD', TCard);
  AddType('Byte', TByte);
  AddType('Word', TWord);
  AddType('ShortInt', TShortInt);
  AddType('SmallInt', TSmallInt);
  AddType('Int64', TInt64);
  AddType('Boolean', TBool);
  AddType('Char', TChar);
  AddType('PChar', TPChar);
  AddType('Variant', TVariant);
  AddType('OleVariant', TVariant);
  AddType('PAnsiChar', TPChar);
  AddType('PWideChar', TPChar);
  AddType('AnsiChar', TChar);
  AddType('WideChar', TChar);
  AddType('Double', TDouble);
  AddType('Real', TDouble);
  AddType('Extended', TDouble);
  AddType('Currency', TDouble);
  AddType('Single', TSingle);
  AddType('AnsiString', TStr);
  AddType('WideString', TStr);
  AddType('UTF8String', TStr);
  AddType('Pointer', TNil);
  AddType('TextFile', TText);
  AddType('Text', TText);
  AddConst('True', TBool, 1);
  AddConst('False', TBool, 0);
  AddConst('MaxInt', TInt, MaxInt);
  AddIntrinsic('Exit', inExit);
  AddIntrinsic('Break', inBreak);
  AddIntrinsic('Continue', inContinue);
  AddIntrinsic('Inc', inInc);
  AddIntrinsic('Dec', inDec);
  AddIntrinsic('Ord', inOrd);
  AddIntrinsic('Chr', inChr);
  AddIntrinsic('Length', inLength);
  AddIntrinsic('SetLength', inSetLength);
  AddIntrinsic('High', inHigh);
  AddIntrinsic('Low', inLow);
  AddIntrinsic('Assigned', inAssigned);
  AddIntrinsic('New', inNew);
  AddIntrinsic('Dispose', inDispose);
  AddIntrinsic('Read', inRead);
  AddIntrinsic('Readln', inReadln);
  AddIntrinsic('BlockRead', inBlockRead);
  AddIntrinsic('BlockWrite', inBlockWrite);
  AddIntrinsic('GetMem', inGetMem);
  AddIntrinsic('FreeMem', inFreeMem);
  AddIntrinsic('ReallocMem', inReallocMem);
  AddIntrinsic('AllocMem', inAllocMem);
  AddIntrinsic('FillChar', inFillChar);
  AddIntrinsic('Move', inMove);
  AddIntrinsic('TypeOf', inTypeOf);
  AddIntrinsic('Writeln', inWriteln);
  AddIntrinsic('Write', inWrite);
  AddIntrinsic('Trunc', inTrunc);
  AddIntrinsic('Round', inRound);
  AddIntrinsic('Abs', inAbs);
  AddIntrinsic('Odd', inOdd);
  AddIntrinsic('Succ', inSucc);
  AddIntrinsic('Pred', inPred);
  AddIntrinsic('SizeOf', inSizeOf);
  AddIntrinsic('Halt', inHalt);
  AddIntrinsic('Include', inInclude);
  AddIntrinsic('Exclude', inExclude);
end;

function TDroidCompiler.FindFile(const UnitName: string): string;
var
  I: Integer;
begin
  for I := 0 to SearchPath.Count - 1 do
  begin
    Result := IncludeTrailingPathDelimiter(SearchPath[I]) + UnitName + '.pas';
    if FileExists(Result) then Exit;
  end;
  Result := '';
end;


procedure TDroidCompiler.Reached(U: TDroidUnit; Read: Boolean);
begin
  if Read then Inc(FTotalLines, U.LineCount);
  if Assigned(ProgressFunc) and not ProgressFunc(U.FileName, U.LineCount, FTotalLines) then
    raise EDroid.Create('Compilation cancelled');
end;

function TDroidCompiler.SourceText(const FileName: string): string;
begin
  if (FReloadFile <> '') and SameText(FileName, FReloadFile) then
  begin
    Result := FReloadText;
    Exit;
  end;
  if not Assigned(SourceFunc) or not SourceFunc(FileName, Result) then Result := ReadFileU(FileName);
  { the IDE's text is UTF-8: a BOM goes }
  if Copy(Result, 1, 3) = #$EF#$BB#$BF then Delete(Result, 1, 3);
end;

{ U's Java package and class: its name's }
procedure NameUnit(U: TDroidUnit);
begin
  U.Pkg := UnitPackage(U.Name);
  U.Desc := ClassDesc(U.Pkg, U.Name);
end;

procedure TDroidCompiler.ParseUnit(U: TDroidUnit);
var
  I, Impl, Ofs: Integer;
  Text, Arg, Dfm, Loader, Err: string;
begin
  U.Tree := TPasCheck.Create;
  Text := SourceText(U.FileName);
  U.LineCount := 1;
  for I := 1 to Length(Text) do
    if Text[I] = #10 then Inc(U.LineCount);
  Reached(U, True);
  { a unit with a form: its .dfm as a _DfmLoad method on the implementation's last line }
  if U.Tree.Parse(Text, Defines, nil) and (U.Tree.Nodes[0].Kind = pnUnit) then
    for I := 0 to U.Tree.DirectiveCount - 1 do
      if (U.Tree.Directives[I].Name = 'R') and (Pos('.DFM', UpperCase(U.Tree.Directives[I].Arg)) > 0) then
      begin
        Dfm := ChangeFileExt(U.FileName, '.dfm');
        if not FileExists(Dfm) and not (Assigned(SourceFunc) and SourceFunc(Dfm, Arg)) then RaiseAt(U, U.Tree.Directives[I].Token, Format('File not found: ''%s''', [Dfm]));
        Arg := SourceText(Dfm);
        if Copy(Arg, 1, 4) = 'TPF0' then
          RaiseAt(U, U.Tree.Directives[I].Token, 'The form is saved in binary: save it as text (the form''s menu, Text DFM)');
        Loader := DfmLoaderText(Arg, Assets, U.DfmClass, Err);
        if Err <> '' then RaiseAt(U, U.Tree.Directives[I].Token, ExtractFileName(Dfm) + ': ' + Err);
        FormTexts.AddObject(U.Name, TDroidAsset.Create);
        TDroidAsset(FormTexts.Objects[FormTexts.Count - 1]).Data := Arg;
        Impl := U.Tree.Nodes[U.Tree.Nodes[0].Child].Next;
        if U.Tree.Nodes[Impl].Last >= U.Tree.Nodes[Impl].First then
          Ofs := U.Tree.Token(U.Tree.Nodes[Impl].Last).Start + U.Tree.Token(U.Tree.Nodes[Impl].Last).Len
        else
          Ofs := U.Tree.Token(U.Tree.Nodes[Impl].First - 1).Start + U.Tree.Token(U.Tree.Nodes[Impl].First - 1).Len;
        Text := Copy(Text, 1, Ofs) + ' ' + Loader + Copy(Text, Ofs + 1, MaxInt);
        Break;
      end;
  if not U.Tree.Parse(Text, Defines, nil) then
  begin
    if U.Tree.ErrorCount > 0 then
    begin
      FCur := U;
      I := 0;
      while (I < U.Tree.TokenCount - 1) and (U.Tree.Token(I).Start < U.Tree.Errors[0].Start) do Inc(I);
      RaiseAt(U, I, U.Tree.Errors[0].Msg);
    end;
    RaiseAt(U, -1, 'The text cannot be compiled');
  end;
  NameUnit(U);
end;

function TDroidCompiler.LoadUnit(const Name: string; Tok: Integer; const InPath: string): TDroidUnit;
var
  I: Integer;
  F, Held: string;
  Prev: TDroidUnit;
begin
  if FUnits.Find(Name, I) then
  begin
    Result := TDroidUnit(FUnits.Objects[I]);
    if not Result.IntfDone and (Result <> FSystem) then
      RaiseAt(FCur, Tok, Format('Circular unit reference to ''%s''', [Name]));
    Exit;
  end;
  F := '';
  if InPath <> '' then
  begin
    F := InPath;
    if not FileExists(F) and not (Assigned(SourceFunc) and SourceFunc(F, Held)) and not SameText(F, FReloadFile) then
      F := '';
  end;
  if F = '' then F := FindFile(Name);
  if F = '' then RaiseAt(FCur, Tok, Format('File not found: ''%s.pas''', [Name]));
  Result := TDroidUnit.Create;
  Result.Name := Name;
  Result.FileName := F;
  FUnits.AddObject(Name, Result);
  if SameText(Name, 'System') then FSystem := Result;
  Prev := FCur;
  try
    ParseUnit(Result);
    if (Result.Tree.NodeCount = 0) or (Result.Tree.Nodes[0].Kind <> pnUnit) then
      RaiseAt(Result, 0, Format('''%s'' is not a unit', [Name]));
    DeclareIntf(Result);
  finally
    FCur := Prev;
  end;
end;

{ the names of a uses clause loaded and declared }
procedure TDroidCompiler.UsesList(U: TDroidUnit; Node: Integer; List: TList);
var
  N, T: Integer;
  Name, InPath: string;
  Used: TDroidUnit;
begin
  N := U.Tree.Nodes[Node].Child;
  while N >= 0 do
  begin
    T := U.Tree.Nodes[N].First;
    Name := U.Tree.TokenStr(T);
    { Name in 'folder\file.pas': its file, the folder relative to the file naming it }
    InPath := '';
    if (T + 2 < U.Tree.TokenCount) and SameText(U.Tree.TokenStr(T + 1), 'in') then
    begin
      InPath := U.Tree.TokenStr(T + 2);
      if (Length(InPath) >= 2) and (InPath[1] = '''') then InPath := Copy(InPath, 2, Length(InPath) - 2);
      if InPath <> '' then InPath := ExpandFileName(ExtractFilePath(U.FileName) + InPath);
    end;
    if not SameText(Name, 'System') then
    begin
      Used := LoadUnit(Name, T, InPath);
      FCur := U;
      if List.IndexOf(Used) < 0 then List.Add(Used);
    end;
    N := U.Tree.Nodes[N].Next;
  end;
end;

{ ---- declarations ------------------------------------------------------------------------------------------- }

type
  { what declarations need of a unit and a scope }
  TDecl = class(TTreeUser)
    Scope: TDScope;
    InImpl: Boolean;
    { a routine's own declarations: the prefix of their Java names (its classes, its typed constants' static fields),
      which makes them unique in the unit; '' at the unit's level }
    Prefix: string;
    VarStart: Integer;             // RecordFields: where the record's variant part begins (-1: none)
    ThreadSection: Boolean;        // DeclVar: the variables follow threadvar
    procedure Error(Tk: Integer; const Msg: string);
    function Lookup(const Name: string): TDSym;
    function TypeOf(N: Integer; const Name: string): TDType;
    { the fields of field list K (A, B: T) into T's members; Names: a list to use }
    procedure DeclFields(T: TDType; K: Integer; Names: TStringList);
    { a field Name of type Ty (its name at token Tk) into T's members at Delphi 7's offset Off, aligned first (Align: the
      largest alignment so far) - a field of a variant part (InVariant) in the record's bytes where it can be -; the
      offset after it }
    function AddField(T: TDType; const Name: string; Ty: TDType; Tk, Off: Integer; InVariant: Boolean;
      var Align: Integer): Integer;
    { field list K from offset Off; the offset after it }
    function FieldNode(T: TDType; K, Off: Integer; InVariant: Boolean; Names: TStringList; var Align: Integer): Integer;
    { the field lists and the variant part from node K on - a record's, or a variant's up to the next variant's labels -
      from offset Off; the offset after them }
    function LayFields(T: TDType; K, Off: Integer; InVariant: Boolean; Names: TStringList; var Align: Integer): Integer;
    function LayVariant(T: TDType; N, Off: Integer; Names: TStringList; var Align: Integer): Integer;
    procedure RecordFields(T: TDType; N: Integer);
    function TypeByName(N: Integer): TDType;
    function ConstValue(N: Integer): TDConstValue;
    function NamesBefore(N: Integer; Stop: TSymbolId; var Names: TStringList): Integer;
    procedure DeclConst(N: Integer);
    procedure DeclType(N: Integer);
    { the pointer types waiting for the type Name of this unit: Ty is their pointee }
    procedure ResolvePointers(const Name: string; Ty: TDType);
    procedure DeclVar(N: Integer; Into: TList; Place: TDVarPlace);
    function Heading(N: Integer; Owner: TDType): TDSym;
    procedure DeclRoutine(N: Integer);
    procedure Params(N: Integer; R: TDSym);
    procedure ClassBody(T: TDType; N: Integer);
    procedure PropertyDecl(T: TDType; N: Integer);
    procedure FormLoader(T: TDType);
  end;

const
  BBuf = 'Ljava/nio/ByteBuffer;';

function Marshallable(T: TDType): Boolean; forward;
function Overlays(S: TDSym): Boolean; forward;
function IsReference(T: TDType): Boolean; forward;

{ a sorted list of names without regard to case, each once }
function NewNameSet: TStringList;
begin
  Result := TStringList.Create;
  Result.Sorted := True;
  Result.Duplicates := dupIgnore;
  Result.CaseSensitive := False;
end;

{ a variable's field descriptor: its type's, or its box's (an array of one element) }
function VarDesc(S: TDSym): string;
begin
  if S.Boxed then Result := '[' + ElemDesc(S.Typ) else Result := S.Typ.Desc;
end;

{ a pointer to characters - PChar -, the one pointer Delphi 7 does arithmetic on and indexes }
function IsPChar(T: TDType): Boolean;
begin
  Result := (T <> nil) and (T.Kind = dtPointer) and (T.Elem <> nil) and (T.Elem.Kind = dtChar);
end;

{ the types a Variant holds and is converted to: Delphi 7's simple ones }
function VariantScalar(T: TDType): Boolean;
begin
  Result := (T <> nil) and (T.Kind in [dtInt, dtInt64, dtFloat, dtBool, dtChar, dtString, dtEnum]);
end;

{ a zero-based array of Char: Delphi 7 takes it as a PChar (its extended syntax) }
function IsCharBuffer(T: TDType): Boolean;
begin
  Result := (T <> nil) and (T.Kind = dtArray) and (T.Low = 0) and (T.Elem <> nil) and (T.Elem.Kind = dtChar);
end;

{ the names after @ in tokens First .. Last of T, into Names: the variables whose address is taken - by name, so that one
  of the name is kept in a box wherever it is (a box too many costs little). The variable an Interlocked function of
  Windows is given too: in its box the function reads and writes the variable itself under its lock, where a variable
  of another place would be copied in and written back after it }
procedure AddressedNames(T: TPasCheck; First, Last: Integer; Names: TStringList; Members: TStringList = nil);
var
  I, K: Integer;
begin
  for I := First to Last - 1 do
    if ((T.Token(I).Kind = tkSymbol) and (T.Token(I).Symbol = syAt) or (T.Token(I).Kind = tkSymbol) and
      (T.Token(I).Symbol = syLParen) and (I > First) and (T.Token(I - 1).Kind = tkIdent) and
      (Pos(',' + LowerCase(T.TokenStr(I - 1)) + ',', ',interlockedincrement,interlockeddecrement,interlockedexchange,' +
      'interlockedexchangeadd,') > 0)) and (T.Token(I + 1).Kind = tkIdent) then
    begin
      { @X: a variable; @R.F, @Obj.Prop: the names after the dots (Members) a field, a property's field }
      K := I + 1;
      Names.Add(T.TokenStr(K));
      while (K + 2 <= Last) and (T.Token(K + 1).Kind = tkSymbol) and (T.Token(K + 1).Symbol = syDot) and
        (T.Token(K + 2).Kind = tkIdent) do
      begin
        Inc(K, 2);
        if Members <> nil then Members.Add(T.TokenStr(K));
      end;
    end;
end;

{ Name in the interfaces of the units Units lists, the last first (nil: none) }
function UsesLookup(Units: TList; const Name: string): TDSym;
var
  I: Integer;
begin
  Result := nil;
  for I := Units.Count - 1 downto 0 do
  begin
    Result := TDroidUnit(Units[I]).Intf.FindHere(Name);
    if Result <> nil then Exit;
  end;
end;

{ lookup from a unit: its scopes, the units it uses (the last first), System, the compiler's own }
function UnitLookup(C: TDroidCompiler; U: TDroidUnit; const Name: string): TDSym;
var
  I: Integer;
begin
  Result := nil;
  if U.Impl <> nil then Result := U.Impl.FindHere(Name);
  if (Result = nil) and (U.Intf <> nil) then Result := U.Intf.FindHere(Name);
  if Result <> nil then Exit;
  Result := UsesLookup(U.ImplUses, Name);
  if Result = nil then Result := UsesLookup(U.IntfUses, Name);
  if Result <> nil then Exit;
  if (C.FSystem <> nil) and (C.FSystem <> U) and (C.FSystem.Intf <> nil) then
  begin
    Result := C.FSystem.Intf.FindHere(Name);
    if Result <> nil then Exit;
  end;
  Result := C.FBuiltin.FindHere(Name);
  { a unit's name, for qualified names }
  if Result = nil then
    for I := 0 to C.FUnits.Count - 1 do
      if SameText(C.FUnits[I], Name) then
      begin
        Result := TDroidUnit(C.FUnits.Objects[I]).Intf.FindHere('$unit');
        Break;
      end;
end;


procedure TDecl.Error(Tk: Integer; const Msg: string);
begin
  RaiseAt(U, Tk, Msg);
end;

function TDecl.Lookup(const Name: string): TDSym;
begin
  Result := nil;
  if Scope <> nil then Result := Scope.Find(Name);
  if Result = nil then Result := UnitLookup(C, U, Name);
end;

{ a type named by a pnTypeName (dotted: Unit.Type) }
function TDecl.TypeByName(N: Integer): TDType;
var
  I: Integer;
  S: TDSym;
  Name: string;
begin
  I := T.Nodes[N].First;
  if (Tok(I).Kind = tkKeyword) and (Tok(I).Keyword = kwString) then
  begin
    Result := C.TStr;
    Exit;
  end;
  if (Tok(I).Kind = tkKeyword) and (Tok(I).Keyword = kwFile) then
  begin
    Result := C.TFile;
    Exit;
  end;
  Name := TokStr(I);
  S := Lookup(Name);
  while (S <> nil) and (S.Kind = dsUnit) and (I + 2 <= T.Nodes[N].Last) do
  begin
    Inc(I, 2);
    Name := TokStr(I);
    S := TDroidUnit(S.Owner).Intf.FindHere(Name);
  end;
  if S = nil then Error(I, Format('Undeclared identifier: ''%s''', [Name]));
  if S.Kind <> dsType then Error(I, 'Type identifier expected');
  Result := S.Typ;
end;

function TDecl.ConstValue(N: Integer): TDConstValue;
var
  G: TGen;
  It: TItem;
begin
  G := TGen.Create(C, U, nil, nil, nil);
  try
    G.Locals := Scope;
    G.Emit := False;
    It := G.Expr(N, nil);
    if not It.IsConst then Error(T.Nodes[N].First, 'Constant expression expected');
    Result := It.Value;
  finally
    G.Free;
  end;
end;

{ the names before Stop (':' or '='): a declaration's identifiers; returns the token of Stop }
function TDecl.NamesBefore(N: Integer; Stop: TSymbolId; var Names: TStringList): Integer;
var
  I: Integer;
begin
  I := T.Nodes[N].First;
  while (I <= T.Nodes[N].Last) and not ((Tok(I).Kind = tkSymbol) and (Tok(I).Symbol = Stop)) do
  begin
    if Tok(I).Kind = tkIdent then Names.AddObject(TokStr(I), TObject(I));
    Inc(I);
  end;
  Result := I;
end;

procedure TDecl.DeclConst(N: Integer);
var
  S: TDSym;
  Name: string;
  V: Integer;
begin
  Name := TokStr(T.Nodes[N].First);
  V := Child(N, 0);
  if NodeKind(V) = pnExpr then
  begin
    S := TDSym.Create(dsConst, Name);
    S.Value := ConstValue(V);
    S.Typ := S.Value.Typ;
  end
  else
  begin
    { a typed constant: a variable with a value }
    S := TDSym.Create(dsVar, Name);
    S.Typ := TypeOf(V, '');
    S.Default := Child(N, 1);
    S.Place := vpGlobal;
    S.IsStatic := True;
    U.Globals.Add(S);
  end;
  S.UnitName := U.Name;
  S.Node := N;
  S.JavaName := Prefix + Name;
  if Scope <> nil then
  begin
    if not Scope.Add(S) then Error(T.Nodes[N].First, Format('Identifier redeclared: ''%s''', [Name]));
  end
  else if InImpl then
  begin
    if not U.Impl.Add(S) then Error(T.Nodes[N].First, Format('Identifier redeclared: ''%s''', [Name]));
  end
  else if not U.Intf.Add(S) then Error(T.Nodes[N].First, Format('Identifier redeclared: ''%s''', [Name]));
end;

function AddTo(D: TDecl; S: TDSym; Tk: Integer): Boolean;
var
  Target: TDScope;
begin
  if D.Scope <> nil then Target := D.Scope
  else if D.InImpl then Target := D.U.Impl
  else Target := D.U.Intf;
  Result := Target.Add(S);
  if not Result then D.Error(Tk, Format('Identifier redeclared: ''%s''', [S.Name]));
end;

procedure TDecl.DeclType(N: Integer);
var
  Name, Arg: string;
  S, Old: TDSym;
  Ty: TDType;
  TN: Integer;
begin
  Name := TokStr(T.Nodes[N].First);
  TN := Child(N, 0);
  { a forward class or interface completed }
  Old := nil;
  if Scope = nil then
  begin
    if InImpl then Old := U.Impl.FindHere(Name) else Old := U.Intf.FindHere(Name);
  end;
  if (Old <> nil) and (Old.Kind = dsType) and Old.Typ.Forward and (NodeKind(TN) in [pnClassType, pnInterfaceType]) then
  begin
    Old.Typ.Forward := False;
    if T.DirectiveAt(T.Nodes[N].First, 'JAVA', Arg) then
    begin
      Old.Typ.IsJava := True;
      Old.Typ.Desc := JavaDesc(Trim(StringReplace(Arg, '''', '', [rfReplaceAll])));
    end;
    ClassBody(Old.Typ, TN);
    if SameText(Name, U.DfmClass) then FormLoader(Old.Typ);
    if not Old.Typ.IsJava then U.Types.Add(Old.Typ);
    ResolvePointers(Name, Old.Typ);
    Exit;
  end;
  if NodeKind(TN) in [pnClassType, pnInterfaceType] then
  begin
    { the type exists before its members: they may name it }
    if NodeKind(TN) = pnClassType then Ty := C.NewType(dtClass, Name, '') else Ty := C.NewType(dtInterface, Name, '');
    Ty.UnitName := U.Name;
    if T.DirectiveAt(T.Nodes[N].First, 'JAVA', Arg) then
    begin
      Ty.IsJava := True;
      Ty.Desc := JavaDesc(Trim(StringReplace(Arg, '''', '', [rfReplaceAll])));
    end
    else
      Ty.Desc := ClassDesc(U.Pkg, Prefix + Name);
    S := TDSym.Create(dsType, Name);
    S.Typ := Ty;
    S.UnitName := U.Name;
    Ty.Sym := S;
    AddTo(Self, S, T.Nodes[N].First);
    if T.Nodes[TN].Child < 0 then
    begin
      { 'class;' forward, or 'class(TParent);' }
      if (T.Nodes[TN].Last = T.Nodes[TN].First) then
      begin
        Ty.Forward := True;
        Exit;
      end;
    end;
    ResolvePointers(Name, Ty);
    ClassBody(Ty, TN);
    if SameText(Name, U.DfmClass) then FormLoader(Ty);
    if not Ty.IsJava then U.Types.Add(Ty);
    Exit;
  end;
  if NodeKind(TN) = pnObjectType then
  begin
    { an object type: a record with methods and an ancestor, a class of its own - declared before its members, which
      may name it; its constructors and destructors methods that set it up and take it down }
    Ty := C.NewType(dtRecord, Name, ClassDesc(U.Pkg, Prefix + Name));
    Ty.ObjectType := True;
    Ty.UnitName := U.Name;
    Ty.Members := TDScope.Create(nil);
    Ty.Members.Owner := Ty;
    S := TDSym.Create(dsType, Name);
    S.Typ := Ty;
    S.UnitName := U.Name;
    Ty.Sym := S;
    AddTo(Self, S, T.Nodes[N].First);
    ResolvePointers(Name, Ty);
    ClassBody(Ty, TN);
    U.Types.Add(Ty);
    Exit;
  end;
  Ty := TypeOf(TN, Name);
  { T = type Double: a type of its own with its base's representation - TDateTime is Variant's varDate by it }
  if (Tok(T.Nodes[TN].First - 1).Kind = tkKeyword) and (Tok(T.Nodes[TN].First - 1).Keyword = kwType) and
    (Ty.Kind in [dtInt, dtInt64, dtFloat, dtBool, dtChar, dtString]) then
    Ty := C.DistinctType(Ty, Name, U.Name);
  S := TDSym.Create(dsType, Name);
  S.Typ := Ty;
  S.UnitName := U.Name;
  if Ty.Sym = nil then Ty.Sym := S;
  AddTo(Self, S, T.Nodes[N].First);
  ResolvePointers(Name, Ty);
end;

procedure TDecl.ResolvePointers(const Name: string; Ty: TDType);
var
  I: Integer;
  P: TDType;
begin
  for I := C.FPendingPointers.Count - 1 downto 0 do
  begin
    P := C.FPendingPointers[I];
    if SameText(P.PointeeName, Name) and SameText(P.UnitName, U.Name) then
    begin
      P.Elem := Ty;
      P.PointeeName := '';
      C.FPendingPointers.Delete(I);
    end;
  end;
end;

function TDecl.TypeOf(N: Integer; const Name: string): TDType;
var
  K, Lo: Integer;
  E: TDSym;
  V1, V2: TDConstValue;
  Idx: TList;
  I: Integer;
  Elem, Inner: TDType;
begin
  case NodeKind(N) of
    pnTypeName:
      Result := TypeByName(N);
    pnStringType:
      Result := C.TStr;
    pnSubrange:
      begin
        V1 := ConstValue(Child(N, 0));
        V2 := ConstValue(Child(N, 1));
        Result := C.NewType(V1.Typ.Kind, Name, V1.Typ.Desc);
        Result.Bits := V1.Typ.Bits;
        Result.Elem := V1.Typ;
        Result.Low := V1.I;
        Result.High := V2.I;
        if V1.Typ.Kind = dtEnum then
        begin
          Result.EnumNames := TStringList.Create;
          Result.EnumNames.Assign(V1.Typ.EnumNames);
        end;
      end;
    pnEnum:
      begin
        Result := C.NewType(dtEnum, Name, 'I');
        Result.EnumNames := TStringList.Create;
        K := T.Nodes[N].Child;
        Lo := 0;
        while K >= 0 do
        begin
          E := TDSym.Create(dsConst, TokStr(T.Nodes[K].First));
          E.Typ := Result;
          E.Value.Typ := Result;
          if T.Nodes[K].Child >= 0 then Lo := ConstValue(T.Nodes[K].Child).I;
          E.Value.I := Lo;
          E.UnitName := U.Name;
          Result.EnumNames.Add(E.Name);
          Result.High := Lo;
          AddTo(Self, E, T.Nodes[K].First);
          Inc(Lo);
          K := T.Nodes[K].Next;
        end;
        Result.UnitName := U.Name;
      end;
    pnArrayType:
      begin
        Idx := TList.Create;
        try
          K := T.Nodes[N].Child;
          Elem := nil;
          while K >= 0 do
          begin
            if T.Nodes[K].Next < 0 then
              Elem := TypeOf(K, '')
            else
              Idx.Add(Pointer(K));
            K := T.Nodes[K].Next;
          end;
          if Elem = nil then Error(T.Nodes[N].First, 'Type expected');
          if Idx.Count = 0 then
          begin
            Result := C.NewType(dtDynArray, Name, '[' + ElemDesc(Elem));
            Result.Elem := Elem;
          end
          else
          begin
            { array[A, B] of T: an array of arrays }
            Inner := Elem;
            for I := Idx.Count - 1 downto 0 do
            begin
              Result := C.NewType(dtArray, '', '[' + ElemDesc(Inner));
              Result.Elem := Inner;
              Elem := TypeOf(Integer(Idx[I]), '');
              if not Elem.IsOrdinal then Error(T.Nodes[Integer(Idx[I])].First, 'Ordinal type required');
              if (Elem.Kind = dtInt) and (Elem.High - Elem.Low > 100000000) then
                Error(T.Nodes[Integer(Idx[I])].First, 'Data type too large');
              Result.Low := Elem.Low;
              Result.High := Elem.High;
              Result.Unsigned := Elem.Kind = dtEnum;
              Inner := Result;
            end;
            Result := Inner;
            Result.Name := Name;
          end;
        finally
          Idx.Free;
        end;
      end;
    pnClassRef:
      begin
        Result := C.NewType(dtClassRef, Name, 'Ljava/lang/Class;');
        Result.Elem := TypeByName(Child(N, 0));
      end;
    pnRecordType:
      begin
        Inc(C.FAnon);
        if Name = '' then Result := C.NewType(dtRecord, '', ClassDesc(U.Pkg, 'Rec' + IntToStr(C.FAnon)))
        else Result := C.NewType(dtRecord, Name, ClassDesc(U.Pkg, Prefix + Name));
        Result.UnitName := U.Name;
        { 'packed record': the word before the node or its first }
        K := T.Nodes[N].First;
        Result.IsPacked := ((Tok(K).Kind = tkKeyword) and (Tok(K).Keyword = kwPacked)) or ((K > 0) and
          (Tok(K - 1).Kind = tkKeyword) and (Tok(K - 1).Keyword = kwPacked));
        Result.Members := TDScope.Create(nil);
        Result.Members.Owner := Result;
        RecordFields(Result, N);
        U.Types.Add(Result);
      end;
    pnSetType:
      begin
        Elem := TypeOf(Child(N, 0), '');
        if not Elem.IsOrdinal or (Elem.Low < 0) or (Elem.High > 65535) then
          Error(T.Nodes[N].First, 'Sets have ordinal elements between 0 and 65535');
        { up to 64 elements a long, more a java.util.BitSet }
        if Elem.High > 63 then
        begin
          Result := C.NewType(dtSet, Name, 'Ljava/util/BitSet;');
          Result.Bits := 0;
        end
        else
        begin
          Result := C.NewType(dtSet, Name, 'J');
          Result.Bits := 64;
        end;
        Result.Elem := Elem;
      end;
    pnProcType:
      begin
        Result := C.NewType(dtProc, Name, 'Lsystem/TMethod;');
        Result.ProcRoutine := Heading(N, nil);
        C.FTypeSyms.Add(Result.ProcRoutine);
        Result.OfObject := True;
      end;
    pnPointerType:
      begin
        { System's TPtr; ^T before T is declared (PNode = ^TNode, TNode below): resolved when T is (ResolvePointers) }
        Result := C.NewType(dtPointer, Name, 'Lsystem/TPtr;');
        Result.UnitName := U.Name;
        K := Child(N, 0);
        if (K >= 0) and (NodeKind(K) = pnTypeName) and (T.Nodes[K].First = T.Nodes[K].Last) and
          (Lookup(TokStr(T.Nodes[K].First)) = nil) then
        begin
          Result.PointeeName := TokStr(T.Nodes[K].First);
          C.FPendingPointers.Add(Result);
        end
        else
          Result.Elem := TypeOf(K, '');
      end;
    pnFileType:
      begin
        { file of T: its records in Delphi 7's layout; file: untyped }
        K := Child(N, 0);
        if K < 0 then
          Result := C.TFile
        else
        begin
          Result := C.NewType(dtFile, Name, 'Lsystem/TFileVar;');
          Result.Elem := TypeOf(K, '');
        end;
      end;
    pnObjectType:
      begin
        Error(T.Nodes[N].First, 'An object type is declared as a type of its own on Android');
        Result := nil;
      end;
  else
    Error(T.Nodes[N].First, 'Type expected');
    Result := nil;
  end;
end;

procedure TDecl.DeclFields(T: TDType; K: Integer; Names: TStringList);
var
  Align: Integer;
begin
  Align := 1;
  FieldNode(T, K, 0, False, Names, Align);
end;

function TDecl.AddField(T: TDType; const Name: string; Ty: TDType; Tk, Off: Integer; InVariant: Boolean;
  var Align: Integer): Integer;
var
  A: Integer;
  F: TDSym;
begin
  if not T.IsPacked then
  begin
    A := DelphiAlign(Ty);
    Off := (Off + A - 1) div A * A;
    if A > Align then Align := A;
  end;
  if InVariant and (Ty.Kind in [dtString, dtDynArray, dtInterface]) then
    Error(Tk, Format('Type ''%s'' needs finalization - not allowed in variant record', [Ty.DisplayName]));
  { a variant's value in the record's bytes; an object or a pointer in a slot of its own (no bytes to overlay) }
  if InVariant and Marshallable(Ty) then
    F := TDSym.Create(dsVarField, Name)
  else
  begin
    if InVariant and not (Ty.Kind in [dtClass, dtClassRef, dtPointer, dtNil, dtProc]) then
      Error(Tk, Format('Type ''%s'' cannot be in a variant part on Android', [Ty.DisplayName]));
    F := TDSym.Create(dsField, Name);
  end;
  F.Typ := Ty;
  F.Owner := T;
  F.JavaName := Name;
  F.UnitName := U.Name;
  F.Offset := Off;
  if not T.Members.Add(F) then Error(Tk, 'Identifier redeclared');
  Result := Off + DelphiSize(Ty);
end;

function TDecl.FieldNode(T: TDType; K, Off: Integer; InVariant: Boolean; Names: TStringList;
  var Align: Integer): Integer;
var
  I: Integer;
  Ty: TDType;
begin
  Names.Clear;
  NamesBefore(K, syColon, Names);
  Ty := TypeOf(Child(K, 0), '');
  for I := 0 to Names.Count - 1 do
    Off := AddField(T, Names[I], Ty, Integer(Names.Objects[I]), Off, InVariant, Align);
  Result := Off;
end;

function TDecl.LayFields(T: TDType; K, Off: Integer; InVariant: Boolean; Names: TStringList;
  var Align: Integer): Integer;
begin
  while (K >= 0) and (NodeKind(K) <> pnRange) do
  begin
    if NodeKind(K) = pnField then Off := FieldNode(T, K, Off, InVariant, Names, Align)
    else if NodeKind(K) = pnVariant then Off := LayVariant(T, K, Off, Names, Align);
    K := Self.T.Nodes[K].Next;
  end;
  Result := Off;
end;

{ Delphi 7 starts a variant part - its tag too - at a multiple of 4 (measured; a packed record not), every variant at
  the same offset: the offset after the longest }
function TDecl.LayVariant(T: TDType; N, Off: Integer; Names: TStringList; var Align: Integer): Integer;
var
  K, Tk, Start, Last: Integer;
  Ty: TDType;
begin
  if not T.IsPacked then Off := (Off + 3) div 4 * 4;
  if VarStart < 0 then VarStart := Off;
  K := Child(N, 0);
  Ty := TypeOf(K, '');
  { case Tag: T of }
  Tk := Self.T.Nodes[N].First + 1;
  if (Tok(Tk + 1).Kind = tkSymbol) and (Tok(Tk + 1).Symbol = syColon) then
    Off := AddField(T, TokStr(Tk), Ty, Tk, Off, True, Align);
  Start := Off;
  Result := Off;
  K := Self.T.Nodes[K].Next;
  while K >= 0 do
  begin
    { a variant's labels, then its fields }
    while (K >= 0) and (NodeKind(K) = pnRange) do K := Self.T.Nodes[K].Next;
    Last := LayFields(T, K, Start, True, Names, Align);
    if Last > Result then Result := Last;
    while (K >= 0) and (NodeKind(K) <> pnRange) do K := Self.T.Nodes[K].Next;
  end;
end;

{ a record's fields in Delphi 7's layout; with a variant part its bytes from that part on are the field $v, a static
  array of Byte, and the part's fields that can be bytes are read and written there (dsVarField, TGen.BytesItem) }
procedure TDecl.RecordFields(T: TDType; N: Integer);
var
  Size, Align: Integer;
  Names: TStringList;
  Store: TDType;
  V: TDSym;
begin
  Names := TStringList.Create;
  try
    Align := 1;
    VarStart := -1;
    Size := LayFields(T, Self.T.Nodes[N].Child, 0, False, Names, Align);
  finally
    Names.Free;
  end;
  if VarStart < 0 then Exit;      // DelphiRecordLayout works it out
  T.DAlign := Align;
  T.DSize := (Size + Align - 1) div Align * Align;
  Store := C.NewType(dtArray, '', '[B');
  Store.Elem := C.TByte;
  Store.Low := 0;
  Store.High := T.DSize - VarStart - 1;
  V := TDSym.Create(dsField, '$v');
  V.Typ := Store;
  V.Owner := T;
  V.JavaName := '$v';
  V.UnitName := U.Name;
  V.Offset := VarStart;
  T.Members.Add(V);
  T.VarStore := V;
end;

procedure TDecl.DeclVar(N: Integer; Into: TList; Place: TDVarPlace);
var
  Names: TStringList;
  I, A: Integer;
  S, Target: TDSym;
  Ty: TDType;
begin
  Names := TStringList.Create;
  try
    { the section's word before its first variable }
    if Tok(T.Nodes[N].First - 1).Kind = tkKeyword then ThreadSection := Tok(T.Nodes[N].First - 1).Keyword = kwThreadvar;
    if ThreadSection and (Place <> vpGlobal) then
      Error(T.Nodes[N].First, 'Thread local variables cannot be local to a function');
    NamesBefore(N, syColon, Names);
    Ty := TypeOf(Child(N, 0), '');
    { X: T absolute Y - another name of Y's place, Y of the same type }
    Target := nil;
    A := Child(N, 1);
    if (A >= 0) and (Tok(T.Nodes[A].First - 1).Kind = tkIdent) and SameText(TokStr(T.Nodes[A].First - 1), 'absolute')
    then
    begin
      if T.Nodes[A].First = T.Nodes[A].Last then Target := Lookup(TokStr(T.Nodes[A].First));
      if (Target = nil) or (Target.Kind <> dsVar) then Error(T.Nodes[A].First, 'Variable required');
      if Target.AliasOf <> nil then Target := Target.AliasOf;
      { another type: an object reference over another (Btn: TButton absolute Sender), or the other's bytes read as this
        type's (B: array[0..3] of Byte absolute I: Overlays) }
      if (Target.Typ <> Ty) and (Target.Typ.Desc <> Ty.Desc) and not ((Target.Typ.Kind in [dtClass, dtInterface, dtNil])
        and (Ty.Kind in [dtClass, dtInterface, dtNil])) and not (Marshallable(Ty) and Marshallable(Target.Typ)) then
        Error(T.Nodes[A].First, 'absolute over a variable of another type needs two types of Delphi 7''s bytes on Android');
    end;
    for I := 0 to Names.Count - 1 do
    begin
      S := TDSym.Create(dsVar, Names[I]);
      S.AliasOf := Target;
      S.Typ := Ty;
      S.Place := Place;
      S.UnitName := U.Name;
      S.JavaName := Names[I];
      S.IsStatic := Place = vpGlobal;
      S.Node := N;
      if Target = nil then S.Default := Child(N, 1) else S.Default := -1;
      if ThreadSection then
      begin
        if Target <> nil then Error(T.Nodes[N].First, 'Thread local variables cannot be ABSOLUTE');
        if S.Default >= 0 then Error(T.Nodes[N].First, 'Cannot initialize thread local variables');
        S.IsThreadVar := True;
        S.Boxed := True;
        S.ThreadSlot := U.ThreadVarCount;
        Inc(U.ThreadVarCount);
      end;
      AddTo(Self, S, Integer(Names.Objects[I]));
      if Into <> nil then Into.Add(S);
    end;
  finally
    Names.Free;
  end;
end;

procedure TDecl.Params(N: Integer; R: TDSym);
var
  G, I, Ty: Integer;
  Names: TStringList;
  Mode: TDParamMode;
  P: TDSym;
  PT: TDType;
  Elem: TDType;
begin
  if R.Params = nil then R.Params := TList.Create;
  if N < 0 then Exit;
  G := T.Nodes[N].Child;
  Names := TStringList.Create;
  try
    while G >= 0 do
    begin
      Names.Clear;
      I := T.Nodes[G].First;
      Mode := pmValue;
      if Tok(I).Kind = tkKeyword then
      begin
        if Tok(I).Keyword = kwVar then Mode := pmVar
        else if Tok(I).Keyword = kwConst then Mode := pmConst;
      end
      else if Tok(I).Directive = dvOut then
        Mode := pmOut;
      NamesBefore(G, syColon, Names);
      { out is a directive, lexed as a name }
      if (Mode = pmOut) and (Names.Count > 0) then Names.Delete(0);
      Ty := Child(G, 0);
      if (Ty < 0) and (Mode = pmValue) then Error(T.Nodes[G].First, 'Parameter type required');
      if Ty < 0 then
        PT := C.TUntyped
      else if NodeKind(Ty) = pnOpenArray then
      begin
        { array of const: an open array of System's TVarRec }
        if Child(Ty, 0) < 0 then Elem := C.FSystem.Intf.FindHere('TVarRec').Typ
        else Elem := TypeOf(Child(Ty, 0), '');
        PT := C.NewType(dtOpenArray, '', '[' + ElemDesc(Elem));
        PT.Elem := Elem;
      end
      else
        PT := TypeOf(Ty, '');
      for I := 0 to Names.Count - 1 do
      begin
        P := TDSym.Create(dsVar, Names[I]);
        P.Typ := PT;
        P.Place := vpParam;
        P.Mode := Mode;
        P.Untyped := Ty < 0;
        P.Boxed := (Mode in [pmVar, pmOut]) and not P.Untyped;
        P.Default := Child(G, 1);
        P.UnitName := U.Name;
        R.Params.Add(P);
      end;
      G := T.Nodes[G].Next;
    end;
  finally
    Names.Free;
  end;
end;

{ a routine's heading: its kind, name, parameters, result and directives }
function TDecl.Heading(N: Integer; Owner: TDType): TDSym;
var
  I, K, Last: Integer;
  Name: string;
  IsClass: Boolean;
  Kw: TKeyword;
  Over: TDSym;
  Arg: string;
begin
  I := T.Nodes[N].First;
  IsClass :=(Tok(I).Kind = tkKeyword) and (Tok(I).Keyword = kwClass);
  if IsClass then Inc(I);
  Kw := Tok(I).Keyword;
  Inc(I);
  Name := TokStr(I);
  Result := TDSym.Create(dsRoutine, Name);
  Result.Node := N;
  Result.UnitName := U.Name;
  Result.Owner := Owner;
  Result.JavaName := Name;
  if Kw = kwFunction then Include(Result.Flags, rfFunction);
  if Kw = kwConstructor then Include(Result.Flags, rfConstructor);
  if Kw = kwDestructor then Include(Result.Flags, rfDestructor);
  if IsClass then Include(Result.Flags, rfClassMethod);
  { the heading's children: the parameters, the result type }
  K := T.Nodes[N].Child;
  Last := T.Nodes[N].Last;
  if (K >= 0) and (NodeKind(K) = pnParams) then
  begin
    Params(K, Result);
    K := T.Nodes[K].Next;
  end
  else
    Params(-1, Result);
  if (rfFunction in Result.Flags) and (K >= 0) and (NodeKind(K) = pnTypeName) then
  begin
    Result.ResultType := TypeOf(K, '');
    K := T.Nodes[K].Next;
  end;
  if K >= 0 then Last := T.Nodes[K].First - 1;
  { the directives }
  while I <= Last do
  begin
    if Tok(I).Kind = tkIdent then
      case Tok(I).Directive of
        dvVirtual: Include(Result.Flags, rfVirtual);
        dvDynamic: Include(Result.Flags, rfVirtual);
        dvOverride: Include(Result.Flags, rfOverride);
        dvAbstract: Include(Result.Flags, rfAbstract);
        dvOverload: Include(Result.Flags, rfOverload);
        dvForward: Include(Result.Flags, rfForward);
        dvExternal: Include(Result.Flags, rfExternal);
        dvReintroduce: Include(Result.Flags, rfReintroduce);
      end;
    Inc(I);
  end;
  { a routine of the runtime that is the compiler's own (the directive INTRINSIC before it - AllocMem of SysUtils, where
    Delphi 7 declares it): its calls are the intrinsic's, which knows the type it makes }
  if (Owner = nil) and T.DirectiveAt(T.Nodes[N].First, 'INTRINSIC', Arg) then
  begin
    Over := C.FBuiltin.FindHere(Name);
    if (Over = nil) or not (rfIntrinsic in Over.Flags) then
      Error(T.Nodes[N].First, Format('No standard routine ''%s''', [Name]));
    Include(Result.Flags, rfIntrinsic);
    Result.Intrinsic := Over.Intrinsic;
  end;
  if (Owner <> nil) and (rfOverride in Result.Flags) then
  begin
    Over := FindMember(Owner.Parent, Name);
    while (Over <> nil) and ((Over.Kind <> dsRoutine) or not Over.SameHeading(Result)) do Over := Over.Overloads;
    if Over = nil then Error(T.Nodes[N].First, Format('Method ''%s'' not found in base class', [Name]));
    Result.Overridden := Over;
    Result.JavaName := Over.JavaName;
  end
  else if (Owner <> nil) and not Owner.IsJava and (Owner.Parent <> nil) then
  begin
    { a method that hides an ancestor's (Delphi's static methods, a new virtual one of the name): a Java name of its
      own, else Java would take it for an override - TThread's private Run called a descendant's Run }
    Over := FindMember(Owner.Parent, Name);
    while (Over <> nil) and ((Over.Kind <> dsRoutine) or not Over.SameHeading(Result)) do Over := Over.Overloads;
    { an object type's virtual method of a virtual one's name overrides it, as in Turbo Pascal }
    if (Over <> nil) and (Over.Owner <> nil) and not Over.Owner.IsJava and not Over.Owner.JavaRoot and
      (Over.JavaName <> '<init>') and not (Owner.ObjectType and (rfVirtual in Result.Flags) and
      (rfVirtual in Over.Flags)) then
      Result.JavaName := Name + '$' + Owner.Name;
  end;
  if (Owner <> nil) and (rfConstructor in Result.Flags) and (Owner.IsJava or Owner.JavaRoot) then
    Result.JavaName := '<init>';
  if (Owner <> nil) and (rfClassMethod in Result.Flags) then Include(Result.Flags, rfStatic);
end;

procedure TDecl.ClassBody(T: TDType; N: Integer);
var
  K, H: Integer;
  Anc: TDType;
  R: TDSym;
  Names: TStringList;
begin
  if T.Members = nil then
  begin
    T.Members := TDScope.Create(nil);
    T.Members.Owner := T;
  end;
  K := Self.T.Nodes[N].Child;
  if (K >= 0) and (NodeKind(K) = pnHeritage) then
  begin
    H := Self.T.Nodes[K].Child;
    while H >= 0 do
    begin
      Anc := TypeByName(H);
      if (Anc.Kind = dtClass) and (T.Parent = nil) and (T.Kind = dtClass) or Anc.ObjectType and T.ObjectType and
        (T.Parent = nil) then
        T.Parent := Anc
      else if Anc.Kind = dtInterface then
      begin
        if T.Kind = dtInterface then
          T.Parent := Anc;
        if T.Interfaces = nil then T.Interfaces := TList.Create;
        T.Interfaces.Add(Anc);
      end
      else
        Error(Self.T.Nodes[H].First, 'Class or interface type required');
      H := Self.T.Nodes[H].Next;
    end;
    K := Self.T.Nodes[K].Next;
  end;
  { a Pascal interface without an ancestor descends from System's IInterface, as in Delphi 7 }
  if (T.Kind = dtInterface) and not T.IsJava then
    if (U = C.FSystem) and SameText(T.Name, 'IInterface') then
      C.TIntf := T
    else if (T.Parent = nil) and (C.TIntf <> nil) then
    begin
      T.Parent := C.TIntf;
      if T.Interfaces = nil then T.Interfaces := TList.Create;
      T.Interfaces.Add(C.TIntf);
    end;
  { the root: TObject, or Java's Object for the classes of the import units }
  if (T.Kind = dtClass) and (T.Parent = nil) and not (SameText(T.Name, 'TObject') and (U = C.FSystem)) and
    not (T.IsJava and (T.Desc = 'Ljava/lang/Object;')) then
  begin
    if T.IsJava then T.Parent := C.TJObject else T.Parent := C.TObj;
  end;
  Anc := T.Parent;
  while Anc <> nil do
  begin
    if Anc.IsJava and (Anc.Desc <> 'Ljava/lang/Object;') then T.JavaRoot := not T.IsJava;
    Anc := Anc.Parent;
  end;
  if (T.Parent <> nil) and T.Parent.JavaRoot then T.JavaRoot := True;
  Names := TStringList.Create;
  try
    while K >= 0 do
    begin
      case NodeKind(K) of
        pnField: DeclFields(T, K, Names);
        pnRoutine:
          begin
            R := Heading(K, T);
            { an object's constructor and destructor: methods called on the object }
            if T.ObjectType then R.Flags := R.Flags - [rfConstructor, rfDestructor];
            if rfAbstract in R.Flags then T.Abstract := True;
            if not T.Members.Add(R) then Error(Self.T.Nodes[K].First, 'Identifier redeclared');
          end;
        pnProperty:
          PropertyDecl(T, K);
      else
        { an interface's identification, its GUID in brackets }
        if T.Kind = dtInterface then T.Guid := ConstValue(K).S;
      end;
      K := Self.T.Nodes[K].Next;
    end;
  finally
    Names.Free;
  end;
end;

{ the form's or frame's _DfmLoad: an override of TCustomForm's or TCustomFrame's, its body the one ParseUnit wrote from the
  .dfm }
procedure TDecl.FormLoader(T: TDType);
var
  R, Over: TDSym;
begin
  Over := FindMember(T.Parent, '_DfmLoad');
  if (Over = nil) or (Over.Kind <> dsRoutine) then
    Error(-1, Format('The class of the form, %s, must descend from TForm or TFrame (the unit Forms)', [T.Name]));
  R := TDSym.Create(dsRoutine, '_DfmLoad');
  R.Owner := T;
  R.UnitName := U.Name;
  R.Params := TList.Create;
  R.Flags := [rfOverride];
  R.Overridden := Over;
  R.JavaName := Over.JavaName;
  T.Members.Add(R);
end;

procedure TDecl.PropertyDecl(T: TDType; N: Integer);
var
  P, Inh: TDSym;
  I, K, NameAt: Integer;
  Dir: TDirective;
begin
  I := Self.T.Nodes[N].First + 1;
  P := TDSym.Create(dsProperty, TokStr(I));
  P.Owner := T;
  P.UnitName := U.Name;
  K := Self.T.Nodes[N].Child;
  if (K >= 0) and (NodeKind(K) = pnParams) then
  begin
    Params(K, P);
    P.IndexParams := P.Params;
    P.Params := nil;
    K := Self.T.Nodes[K].Next;
  end;
  if (K >= 0) and (NodeKind(K) = pnTypeName) and (Self.T.Nodes[K].First > I) and
    (Tok(Self.T.Nodes[K].First - 1).Kind = tkSymbol) and (Tok(Self.T.Nodes[K].First - 1).Symbol = syColon) then
    P.Typ := TypeOf(K, '')
  else
  begin
    { a property redeclared with another visibility: the ancestor's }
    Inh := FindMember(T.Parent, P.Name);
    if (Inh = nil) or (Inh.Kind <> dsProperty) then Error(I, 'Property type expected');
    P.Typ := Inh.Typ;
    P.ReadSym := Inh.ReadSym;
    P.WriteSym := Inh.WriteSym;
    P.PropIndex := Inh.PropIndex;
    P.IndexParams := nil;
  end;
  { read / write / index / default specifiers, in order: an accessor is the next pnTypeName; the property's own name
    (Index, Default ...) is none }
  NameAt := Self.T.Nodes[N].First + 1;
  I := Self.T.Nodes[N].First;
  while I <= Self.T.Nodes[N].Last do
  begin
    if (Tok(I).Kind = tkIdent) and (I <> NameAt) then
    begin
      Dir := Tok(I).Directive;
      if (Dir in [dvRead, dvWrite]) and (I + 1 <= Self.T.Nodes[N].Last) then
      begin
        if Dir = dvRead then P.ReadSym := FindMember(T, TokStr(I + 1)) else P.WriteSym := FindMember(T, TokStr(I + 1));
        if ((Dir = dvRead) and (P.ReadSym = nil)) or ((Dir = dvWrite) and (P.WriteSym = nil)) then
          Error(I + 1, Format('Undeclared identifier: ''%s''', [TokStr(I + 1)]));
        Inc(I);
      end
      else if (Dir = dvDefault) and (I + 1 <= Self.T.Nodes[N].Last) and (Tok(I + 1).Kind = tkSymbol) and
        (Tok(I + 1).Symbol = sySemicolon) then
        P.IsDefault := True
      else if (Dir = dvIndex) and ((Self.T.Nodes[N].Child < 0) or (NodeKind(Self.T.Nodes[N].Child) <> pnParams) or
        (I > Self.T.Nodes[Self.T.Nodes[N].Child].Last)) then
      begin
        { index N: the constant expression after it, the accessors' last argument }
        K := Self.T.Nodes[N].Child;
        while (K >= 0) and (Self.T.Nodes[K].First <> I + 1) do K := Self.T.Nodes[K].Next;
        if K >= 0 then P.PropIndex := Integer(ConstValue(K).I)
        else
        begin
          { a single token: a number, or a constant's name }
          Inh := Scope.Find(TokStr(I + 1));
          if (Inh <> nil) and (Inh.Kind = dsConst) then P.PropIndex := Integer(Inh.Value.I)
          else P.PropIndex := StrToIntDef(TokStr(I + 1), MaxInt);
          if P.PropIndex = MaxInt then Error(I + 1, 'Constant expression expected');
        end;
      end;
    end;
    Inc(I);
  end;
  if not T.Members.Add(P) then Error(Self.T.Nodes[N].First, 'Identifier redeclared');
end;

{ a routine of a section: a method's implementation, an interface routine's body, or a new routine }
procedure TDecl.DeclRoutine(N: Integer);
var
  I: Integer;
  ClassName, Name: string;
  Cls: TDSym;
  R, Decl: TDSym;
  Body: Integer;
  K: Integer;
begin
  I := T.Nodes[N].First;
  if (Tok(I).Kind = tkKeyword) and (Tok(I).Keyword = kwClass) then Inc(I);
  Inc(I);
  { the body: the last child that is a compound statement }
  Body := -1;
  K := T.Nodes[N].Child;
  while K >= 0 do
  begin
    if NodeKind(K) in [pnCompound, pnAsm] then Body := K;
    K := T.Nodes[K].Next;
  end;
  if (Body >= 0) and (NodeKind(Body) = pnAsm) then Error(T.Nodes[Body].First, DroidRefusalMsgs[arAsm]);
  if (I + 2 <= T.Nodes[N].Last) and (Tok(I + 1).Kind = tkSymbol) and (Tok(I + 1).Symbol = syDot) then
  begin
    { TFoo.Bar }
    ClassName := TokStr(I);
    Cls := Lookup(ClassName);
    if (Cls = nil) or (Cls.Kind <> dsType) or not ((Cls.Typ.Kind = dtClass) or Cls.Typ.ObjectType) then
      Error(I, Format('Undeclared identifier: ''%s''', [ClassName]));
    R := Heading(N, Cls.Typ);
    R.Name := TokStr(I + 2);
    Decl := Cls.Typ.Members.FindHere(R.Name);
    while (Decl <> nil) and ((Decl.Kind <> dsRoutine) or ((R.ParamCount > 0) or (R.ResultType <> nil)) and
      not Decl.SameHeading(R)) do
      Decl := Decl.Overloads;
    if Decl = nil then Error(I + 2, Format('Undeclared identifier: ''%s''', [R.Name]));
    if Decl.Body >= 0 then Error(I + 2, Format('Method ''%s'' already has a body', [R.Name]));
    Decl.Body := N;
    R.Free;
    U.Routines.Add(Decl);
    Exit;
  end;
  Name := TokStr(I);
  R := Heading(N, nil);
  R.Body := -1;
  if InImpl and (Scope = nil) then
  begin
    Decl := U.Intf.FindHere(Name);
    while (Decl <> nil) and ((Decl.Kind <> dsRoutine) or (Decl.Body >= 0) or
      ((R.ParamCount > 0) or (R.ResultType <> nil)) and not Decl.SameHeading(R)) do
      Decl := Decl.Overloads;
    if (Decl <> nil) and (Decl.Kind = dsRoutine) then
    begin
      R.Free;
      if Body >= 0 then
      begin
        Decl.Body := N;
        U.Routines.Add(Decl);
      end;
      Exit;
    end;
  end;
  if (Body >= 0) or not InImpl then
  begin
    if Body >= 0 then R.Body := N;
    AddTo(Self, R, I);
    if (Body >= 0) and (Scope = nil) then U.Routines.Add(R);
  end
  else
    R.Free;
end;

procedure TDroidCompiler.DeclList(U: TDroidUnit; Node: Integer; Scope: TDScope; InImpl: Boolean);
var
  D: TDecl;
  N: Integer;
begin
  D := TDecl.Create;
  try
    D.C := Self;
    D.U := U;
    D.T := U.Tree;
    D.Scope := Scope;
    D.InImpl := InImpl;
    N := U.Tree.Nodes[Node].Child;
    while N >= 0 do
    begin
      case U.Tree.Nodes[N].Kind of
        pnConst, pnResStr: D.DeclConst(N);
        pnTypeDecl: D.DeclType(N);
        pnVar: D.DeclVar(N, U.Globals, vpGlobal);
        pnRoutine: D.DeclRoutine(N);
        { a program's labels: its main block's, made when named (TGen.LabelOf) }
        pnLabels: ;
        { a library's: Java calls its routines (ResolveExports); a unit's or a program's: no DLL to export from }
        pnExports:
          if U.IsProgram and FLibrary then FExportNode := N
          else RaiseAt(U, U.Tree.Nodes[N].First, DroidRefusalMsgs[arExports]);
      end;
      N := U.Tree.Nodes[N].Next;
    end;
  finally
    D.Free;
  end;
end;

{ the prefix of routine node R's own declarations: the names of the routines around it and its own, each with its node
  (overloads and methods of one name stay apart) - 'Outer$12$Inner$40$' }
function RoutinePrefix(T: TPasCheck; R: Integer): string;
var
  I: Integer;
  Name: string;
begin
  Result := '';
  while R >= 0 do
  begin
    if T.Nodes[R].Kind = pnRoutine then
    begin
      I := T.Nodes[R].First;
      if (T.Token(I).Kind = tkKeyword) and (T.Token(I).Keyword = kwClass) then Inc(I);
      Inc(I);
      Name := T.TokenStr(I);
      while (I + 2 <= T.Nodes[R].Last) and (T.Token(I + 1).Kind = tkSymbol) and (T.Token(I + 1).Symbol = syDot) do
      begin
        Inc(I, 2);
        Name := Name + '_' + T.TokenStr(I);
      end;
      Result := Name + '$' + IntToStr(R) + '$' + Result;
    end;
    R := T.Nodes[R].Parent;
  end;
end;

{ every routine's own constants and types, declared before the code is generated (U.LocalScopes): a typed constant is
  a static field of the unit, initialized with the unit's variables, and a record type a class generated with the unit's
  - which a declaration made while a method's code is generated would come too late for. A nested routine's scope
  looks in the one of the routine around it }
procedure TDroidCompiler.DeclareRoutineLocals(U: TDroidUnit);
var
  D: TDecl;
  R, K, P: Integer;
  Up: TDScope;
  Own: Boolean;
begin
  D := TDecl.Create;
  try
    D.C := Self;
    D.U := U;
    D.T := U.Tree;
    D.InImpl := True;
    for R := 0 to U.Tree.NodeCount - 1 do
    begin
      if U.Tree.Nodes[R].Kind <> pnRoutine then Continue;
      Own := False;
      K := U.Tree.Nodes[R].Child;
      while K >= 0 do
      begin
        if U.Tree.Nodes[K].Kind in [pnConst, pnResStr, pnTypeDecl] then Own := True;
        K := U.Tree.Nodes[K].Next;
      end;
      if not Own then Continue;
      Up := nil;
      P := U.Tree.Nodes[R].Parent;
      while (P >= 0) and (Up = nil) do
      begin
        if U.Tree.Nodes[P].Kind = pnRoutine then Up := U.LocalScope(P);
        P := U.Tree.Nodes[P].Parent;
      end;
      D.Scope := TDScope.Create(Up);
      U.LocalScopes.AddObject(IntToStr(R), D.Scope);
      D.Prefix := RoutinePrefix(U.Tree, R);
      K := U.Tree.Nodes[R].Child;
      while K >= 0 do
      begin
        case U.Tree.Nodes[K].Kind of
          pnConst, pnResStr: D.DeclConst(K);
          pnTypeDecl: D.DeclType(K);
        end;
        K := U.Tree.Nodes[K].Next;
      end;
    end;
  finally
    D.Free;
  end;
end;

procedure TDroidCompiler.DeclareIntf(U: TDroidUnit);
var
  Sec, N: Integer;
  Self_: TDSym;
begin
  FCur := U;
  U.Intf := TDScope.Create(nil);
  U.Impl := TDScope.Create(nil);
  Self_ := TDSym.Create(dsUnit, '$unit');
  Self_.Owner := TDType(U);
  U.Intf.Add(Self_);
  if U.IsProgram then
  begin
    { a program: its uses, its declarations, its block }
    N := U.Tree.Nodes[0].Child;
    while N >= 0 do
    begin
      if U.Tree.Nodes[N].Kind = pnUses then UsesList(U, N, U.IntfUses);
      N := U.Tree.Nodes[N].Next;
    end;
    FCur := U;
    DeclList(U, 0, nil, True);
    N := U.Tree.Nodes[0].Child;
    while N >= 0 do
    begin
      if U.Tree.Nodes[N].Kind = pnBlock then U.InitNode := N;
      N := U.Tree.Nodes[N].Next;
    end;
    U.IntfDone := True;
    U.ImplDone := True;
    Exit;
  end;
  Sec := U.Tree.Nodes[0].Child;          // pnInterface
  N := U.Tree.Nodes[Sec].Child;
  if (N >= 0) and (U.Tree.Nodes[N].Kind = pnUses) then UsesList(U, N, U.IntfUses);
  FCur := U;
  DeclList(U, Sec, nil, False);
  U.IntfDone := True;
  if U = FSystem then
  begin
    TObj := U.Intf.FindHere('TObject').Typ;
    TJObject := U.Intf.FindHere('JObject').Typ;
    TJClass := U.Intf.FindHere('JClass').Typ;
    TJThrowable := U.Intf.FindHere('JThrowable').Typ;
    TGuid := U.Intf.FindHere('TGUID').Typ;
  end;
end;

procedure TDroidCompiler.DeclareImpl(U: TDroidUnit);
var
  Sec, N: Integer;
begin
  if U.ImplDone then Exit;
  U.ImplDone := True;
  FCur := U;
  Sec := U.Tree.Nodes[U.Tree.Nodes[0].Child].Next;     // pnImplementation
  N := U.Tree.Nodes[Sec].Child;
  if (N >= 0) and (U.Tree.Nodes[N].Kind = pnUses) then UsesList(U, N, U.ImplUses);
  FCur := U;
  DeclList(U, Sec, nil, True);
  N := U.Tree.Nodes[Sec].Next;
  while N >= 0 do
  begin
    if U.Tree.Nodes[N].Kind = pnInitialization then U.InitNode := N;
    if U.Tree.Nodes[N].Kind = pnFinalization then U.FinalNode := N;
    N := U.Tree.Nodes[N].Next;
  end;
end;

{ a character code as the IDE's text (UTF-8) }
function WideCharUtf8(Code: Int64): string;
var
  W: WideString;
begin
  W := WideChar(Word(Code));
  Result := UTF8Encode(W);
end;
{ ---- code generation: registers and instructions ---------------------------------------------------------------- }

constructor TGen.Create(AC: TDroidCompiler; AU: TDroidUnit; ACode: TDexCode; ARoutine: TDSym; ASelf: TDType);
begin
  inherited Create;
  C := AC;
  U := AU;
  T := AU.Tree;
  Code := ACode;
  Routine := ARoutine;
  SelfType := ASelf;
  SelfReg := -1;
  ResultReg := -1;
  CurStmt := -1;
  NextReg := ScratchRegs;
  MaxReg := ScratchRegs;
  Emit := ACode <> nil;
  if Emit then ExitL := Code.NewLabel;
end;

procedure TGen.Error(N: Integer; const Msg: string);
begin
  if (N < 0) or (N >= T.NodeCount) then N := CurStmt;
  if (N >= 0) and (N < T.NodeCount) then RaiseAt(U, T.Nodes[N].First, Msg) else RaiseAt(U, -1, Msg);
end;

function TTreeUser.Tok(I: Integer): PToken;
begin
  Result := T.Token(I);
end;

function TTreeUser.TokStr(I: Integer): string;
begin
  Result := T.TokenStr(I);
end;

function TTreeUser.NodeKind(N: Integer): TPasNodeKind;
begin
  Result := T.Nodes[N].Kind;
end;

function TTreeUser.Child(N, Index: Integer): Integer;
begin
  Result := T.Nodes[N].Child;
  while (Result >= 0) and (Index > 0) do
  begin
    Result := T.Nodes[Result].Next;
    Dec(Index);
  end;
end;

function TTreeUser.SplitChain(N: Integer; out Ops, Opnds: TIntArray): Integer;
var
  K: Integer;
begin
  SetLength(Opnds, ChildCount(N));
  SetLength(Ops, Length(Opnds));
  K := T.Nodes[N].Child;
  Result := 0;
  while K >= 0 do
  begin
    Opnds[Result] := K;
    if T.Nodes[K].Next >= 0 then Ops[Result] := T.Nodes[K].Last + 1;
    Inc(Result);
    K := T.Nodes[K].Next;
  end;
end;

function TTreeUser.ChildCount(N: Integer): Integer;
var
  K: Integer;
begin
  Result := 0;
  K := T.Nodes[N].Child;
  while K >= 0 do
  begin
    Inc(Result);
    K := T.Nodes[K].Next;
  end;
end;

function TGen.AllocWords(N: Integer): Integer;
begin
  Result := NextReg;
  Inc(NextReg, N);
  if NextReg > MaxReg then MaxReg := NextReg;
  if NextReg > 250 then Error(-1, 'The routine is too large: split it');
end;

function TGen.Alloc(Typ: TDType): Integer;
begin
  if (Typ <> nil) and Typ.IsWide then Result := AllocWords(2) else Result := AllocWords(1);
end;

procedure TGen.Release(Mark: Integer);
begin
  NextReg := Mark;
end;

function MoveKind(Typ: TDType): Integer;     // 0 narrow, 1 wide, 2 object (no type: an object)
begin
  if Typ = nil then Result := 2
  else if Typ.IsWide then Result := 1
  else if Typ.IsObject then Result := 2
  else Result := 0;
end;

procedure TGen.Move(Dst, Src: Integer; Typ: TDType);
const
  Ops: array[0..2, 0..2] of Byte = ((OP_MOVE, OP_MOVE_FROM16, OP_MOVE_16),
    (OP_MOVE_WIDE, OP_MOVE_WIDE_FROM16, OP_MOVE_WIDE_16), (OP_MOVE_OBJECT, OP_MOVE_OBJECT_FROM16, OP_MOVE_OBJECT_16));
var
  K: Integer;
begin
  if not Emit or (Dst = Src) then Exit;
  K := MoveKind(Typ);
  if (Dst < 16) and (Src < 16) then Code.I12x(Ops[K, 0], Dst, Src)
  else if Dst < 256 then Code.I22x(Ops[K, 1], Dst, Src)
  else Code.I32x(Ops[K, 2], Dst, Src);
end;

{ Reg in a register below 16: itself, or copied into scratch slot Slot (0 .. 2; a wide value takes two) }
function TGen.Scratch(Reg: Integer; Typ: TDType; Slot: Integer): Integer;
begin
  if Reg < 16 then
  begin
    Result := Reg;
    Exit;
  end;
  Result := Slot * 2;
  Move(Result, Reg, Typ);
end;

procedure TGen.LoadInt(Reg: Integer; V: Int64; Wide: Boolean);
begin
  if not Emit then Exit;
  if Wide then
  begin
    if (V >= -32768) and (V <= 32767) then Code.I21s(OP_CONST_WIDE_16, Reg, V)
    else if (V >= -2147483647 - 1) and (V <= 2147483647) then Code.I31i(OP_CONST_WIDE_32, Reg, V)
    else Code.I51l(OP_CONST_WIDE, Reg, V);
  end
  else if (V >= -32768) and (V <= 32767) then
    Code.I21s(OP_CONST_16, Reg, V)
  else
    Code.I31i(OP_CONST, Reg, Integer(V));
end;

procedure TGen.LoadConst(Reg: Integer; Typ: TDType; const V: TDConstValue);
var
  D: Double;
  S: Single;
  I64: Int64;
  I32: Integer;
begin
  if not Emit then Exit;
  case Typ.Kind of
    dtFloat:
      if Typ.Bits = 64 then
      begin
        if V.Typ.Kind = dtFloat then D := V.F else D := V.I;
        System.Move(D, I64, 8);
        Code.I51l(OP_CONST_WIDE, Reg, I64);
      end
      else
      begin
        if V.Typ.Kind = dtFloat then S := V.F else S := V.I;
        System.Move(S, I32, 4);
        Code.I31i(OP_CONST, Reg, I32);
      end;
    dtString:
      if V.Typ.Kind = dtChar then
      begin
        Code.I21s(OP_CONST_16, 0, Integer(V.I));
        Code.Invoke(OP_INVOKE_STATIC, 'Ljava/lang/String;->valueOf(C)Ljava/lang/String;', [0]);
        Code.I11x(OP_MOVE_RESULT_OBJECT, Reg);
      end
      else
        Code.I21c(OP_CONST_STRING, Reg, drString, V.S);
    dtNil, dtClass, dtInterface, dtDynArray, dtClassRef:
      Code.I21s(OP_CONST_16, Reg, 0);
    dtInt64, dtSet:
      LoadInt(Reg, V.I, True);
    dtProc, dtRecord:
      Code.I21s(OP_CONST_16, Reg, 0);
  else
    LoadInt(Reg, V.I, False);
  end;
end;

{ a call: the arguments in registers (Words of them); 35c when they fit, else copied into consecutive ones }
procedure TGen.Invoke(Op: Byte; const Method: string; const Regs: array of Integer; Words: Integer);
var
  Fits: Boolean;
  I, K: Integer;
  First: Integer;
  Params: TStringList;
begin
  if not Emit then Exit;
  Fits := Length(Regs) <= 5;
  for I := 0 to High(Regs) do
    if Regs[I] > 15 then Fits := False;
  if Fits then
  begin
    Code.Invoke(Op, Method, Regs);
    Exit;
  end;
  { consecutive registers: the arguments are in Regs in order, a wide one's two named }
  Fits := True;
  for I := 1 to High(Regs) do
    if Regs[I] <> Regs[0] + I then Fits := False;
  if Fits then
  begin
    Code.InvokeRange(Op, Method, Regs[0], Length(Regs));
    Exit;
  end;
  { each argument copied by its kind, which the prototype says: this an object, J and D two registers }
  First := AllocWords(Length(Regs));
  Params := DexParams(System.Copy(Method, Pos('(', Method), MaxInt));
  try
    I := 0;
    if Op <> OP_INVOKE_STATIC then
    begin
      Move(First, Regs[0], C.TNil);
      I := 1;
    end;
    for K := 0 to Params.Count - 1 do
    begin
      if I > High(Regs) then Break;
      case Params[K][1] of
        'J', 'D':
          begin
            Move(First + I, Regs[I], C.TInt64);
            Inc(I, 2);
          end;
        'L', '[':
          begin
            Move(First + I, Regs[I], C.TNil);
            Inc(I);
          end;
      else
        Move(First + I, Regs[I], C.TInt);
        Inc(I);
      end;
    end;
  finally
    Params.Free;
  end;
  Code.InvokeRange(Op, Method, First, Length(Regs));
  Release(First);
end;

procedure TGen.MoveResult(Reg: Integer; Typ: TDType);
begin
  if not Emit then Exit;
  case MoveKind(Typ) of
    0: Code.I11x(OP_MOVE_RESULT, Reg);
    1: Code.I11x(OP_MOVE_RESULT_WIDE, Reg);
  else
    Code.I11x(OP_MOVE_RESULT_OBJECT, Reg);
  end;
end;

{ ---- names ------------------------------------------------------------------------------------------------------ }

function TGen.Lookup(const Name: string): TDSym;
var
  Sc: TDScope;
begin
  Result := nil;
  Sc := Locals;
  while (Sc <> nil) and (Result = nil) do
  begin
    Result := Sc.FindHere(Name);
    Sc := Sc.Parent;
  end;
  if (Result = nil) and (SelfType <> nil) then Result := FindMember(SelfType, Name);
  if Result = nil then Result := UnitLookup(C, U, Name);
end;

{ ---- expressions ------------------------------------------------------------------------------------------------- }

function TGen.ConstItem(const V: TDConstValue): TItem;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Kind := ikValue;
  Result.IsConst := True;
  Result.Value := V;
  Result.Typ := V.Typ;
  Result.Reg := -1;
  Result.SelfReg := -1;
end;

function EmptyItem: TItem;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Reg := -1;
  Result.SelfReg := -1;
  Result.ObjReg := -1;
  Result.IdxReg := -1;
  Result.PtrReg := -1;
  Result.PtrIdx := -1;
  Result.ClassReg := -1;
end;

function TGen.ExprType(N: Integer): TDType;
var
  Dry: TDryState;
  It: TItem;
begin
  BeginDry(Dry);
  try
    It := Expr(N, nil);
    Result := It.Typ;
    { a class named as a value: its class reference }
    if (It.Kind = ikType) and (Result <> nil) and (Result.Kind in [dtClass, dtInterface]) then
    begin
      Result := C.NewType(dtClassRef, '', 'Ljava/lang/Class;');
      Result.Elem := It.Typ;
    end;
  finally
    EndDry(Dry);
  end;
end;

function TGen.IsOp(TokI: Integer; Sym: TSymbolId): Boolean;
begin
  Result := (Tok(TokI).Kind = tkSymbol) and (Tok(TokI).Symbol = Sym);
end;

function TGen.IsKwOp(TokI: Integer; K: TKeyword): Boolean;
begin
  Result := (Tok(TokI).Kind = tkKeyword) and (Tok(TokI).Keyword = K);
end;

function OpPrec(T: PToken): Integer;
begin
  Result := 0;
  case T.Kind of
    tkSymbol:
      case T.Symbol of
        syStar, sySlash: Result := 3;
        syPlus, syMinus: Result := 2;
        syEqual, syNotEqual, syLess, syLessEq, syGreater, syGreaterEq: Result := 1;
      end;
    tkKeyword:
      case T.Keyword of
        kwDiv, kwMod, kwAnd, kwShl, kwShr, kwAs: Result := 3;
        kwOr, kwXor: Result := 2;
        kwIn, kwIs: Result := 1;
      end;
  end;
end;

{ an expression node: its operands with the operators between them, by precedence (left to right) }
function TGen.Expr(N: Integer; Want: TDType): TItem;
var
  Opnds, Ops: TIntArray;
  Cnt: Integer;
begin
  if NodeKind(N) <> pnExpr then
  begin
    Result := Operand(N, Want);
    Exit;
  end;
  Cnt := ChildCount(N);
  if Cnt = 1 then
  begin
    Result := Operand(T.Nodes[N].Child, Want);
    Exit;
  end;
  Cnt := SplitChain(N, Ops, Opnds);
  Result := Binary(N, Ops, Opnds, 0, Cnt - 1, Want);
end;

function FoldInt(Op: PToken; A, B: Int64; out R: Int64): Boolean;
begin
  Result := True;
  if Op.Kind = tkSymbol then
    case Op.Symbol of
      syPlus: R := A + B;
      syMinus: R := A - B;
      syStar: R := A * B;
    else
      Result := False;
    end
  else
    case Op.Keyword of
      kwDiv: if B = 0 then Result := False else R := A div B;
      kwMod: if B = 0 then Result := False else R := A mod B;
      kwAnd: R := A and B;
      kwOr: R := A or B;
      kwXor: R := A xor B;
      kwShl: R := A shl B;
      kwShr: R := A shr B;
    else
      Result := False;
    end;
end;

function TGen.Binary(N: Integer; const Ops: array of Integer; const Opnds: array of Integer; Lo, Hi: Integer;
  Want: TDType): TItem;
var
  I, Split, P, Best, OpTok, Mark: Integer;
  A, B: TItem;
  Op: PToken;
  RT: TDType;
  V: TDConstValue;
  R64: Int64;
  BinOp: Byte;
  Lt, Done: TDexLabel;
  Ra, Rb: Integer;
  Dry: TDryState;
begin
  if Lo = Hi then
  begin
    Result := Operand(Opnds[Lo], Want);
    Exit;
  end;
  { the last operator of the lowest precedence: left associative }
  Split := -1;
  Best := 99;
  for I := Lo to Hi - 1 do
  begin
    P := OpPrec(Tok(Ops[I]));
    if P <= Best then
    begin
      Best := P;
      Split := I;
    end;
  end;
  OpTok := Ops[Split];
  Op := Tok(OpTok);
  { comparisons and the boolean operators of conditions: through branches }
  if (Best = 1) or ((Op.Kind = tkKeyword) and (Op.Keyword in [kwAnd, kwOr]) and
    (RangeType(Ops, Opnds, Lo, Split) = C.TBool)) then
  begin
    if (Op.Kind = tkKeyword) and (Op.Keyword in [kwIs]) then
    begin
      A := Binary(N, Ops, Opnds, Lo, Split, nil);
      B := Binary(N, Ops, Opnds, Split + 1, Hi, nil);
      if B.Kind <> ikType then Error(Opnds[Split + 1], 'Class type expected');
      Result := EmptyItem;
      Result.Kind := ikValue;
      Result.Typ := C.TBool;
      if Emit then
      begin
        A := Load(A, Opnds[Lo]);
        Result.Reg := Alloc(C.TBool);
        Code.I22c(OP_INSTANCE_OF, Dest4(Result.Reg, 1), Scratch(A.Reg, A.Typ, 0), drType, B.Typ.Desc);
        if Result.Reg > 15 then Move(Result.Reg, 2, C.TBool);
      end;
      Exit;
    end;
    { X in [...]: tested, never made into a set; constant comparisons fold }
    if not ((Op.Kind = tkKeyword) and (Op.Keyword = kwIn) and (Split + 1 = Hi) and (NodeKind(Opnds[Hi]) = pnSetCons)) then
    begin
      { constant comparisons fold: the operands looked at without their code, which the branches below make (and,
        or: the right one only when the left one does not decide) }
      BeginDry(Dry);
      try
        A := Binary(N, Ops, Opnds, Lo, Split, nil);
        B := Binary(N, Ops, Opnds, Split + 1, Hi, nil);
      finally
        EndDry(Dry);
      end;
      if (Op.Kind = tkKeyword) and (Op.Keyword = kwIn) and A.IsConst and B.IsConst and (B.Typ.Kind = dtSet) then
      begin
        Result := ConstItem(A.Value);
        Result.Typ := C.TBool;
        Result.Value.Typ := C.TBool;
        Result.Value.I := (B.Value.I shr A.Value.I) and 1;
        Exit;
      end;
      if A.IsConst and B.IsConst and (A.Typ.IsOrdinal) and (B.Typ.IsOrdinal) then
      begin
        Result := ConstItem(A.Value);
        Result.Typ := C.TBool;
        Result.Value.Typ := C.TBool;
        case Op.Symbol of
          syEqual: Result.Value.I := Ord(A.Value.I = B.Value.I);
          syNotEqual: Result.Value.I := Ord(A.Value.I <> B.Value.I);
          syLess: Result.Value.I := Ord(A.Value.I < B.Value.I);
          syLessEq: Result.Value.I := Ord(A.Value.I <= B.Value.I);
          syGreater: Result.Value.I := Ord(A.Value.I > B.Value.I);
          syGreaterEq: Result.Value.I := Ord(A.Value.I >= B.Value.I);
        else
          if Op.Kind = tkKeyword then
            case Op.Keyword of
              kwAnd: Result.Value.I := Ord((A.Value.I <> 0) and (B.Value.I <> 0));
              kwOr: Result.Value.I := Ord((A.Value.I <> 0) or (B.Value.I <> 0));
            end;
        end;
        Exit;
      end;
    end;
    Result := EmptyItem;
    Result.Kind := ikValue;
    Result.Typ := C.TBool;
    if not Emit then Exit;
    { a boolean from branches: 0, then 1 when the condition holds }
    Result.Reg := Alloc(C.TBool);
    Lt := Code.NewLabel;
    Done := Code.NewLabel;
    Mark := NextReg;
    BranchRange(N, Ops, Opnds, Lo, Hi, Lt, True);
    Release(Mark);
    LoadInt(Result.Reg, 0, False);
    Code.Goto_(Done);
    Code.Mark(Lt);
    LoadInt(Result.Reg, 1, False);
    Code.Mark(Done);
    Exit;
  end;
  A := Binary(N, Ops, Opnds, Lo, Split, nil);
  B := Binary(N, Ops, Opnds, Split + 1, Hi, nil);
  { X as T: X checked to be a T (nil stays nil) - Java's ClassCastException where Delphi 7 raises EInvalidCast }
  if (Op.Kind = tkKeyword) and (Op.Keyword = kwAs) then
  begin
    if (B.Kind <> ikType) or not (B.Typ.Kind in [dtClass, dtInterface]) then
      Error(Opnds[Split + 1], 'Class or interface type required');
    if not (A.Typ.Kind in [dtClass, dtInterface, dtNil]) then
      Error(Opnds[Lo], 'Operator not applicable to this operand type');
    Result := NewItem(ikValue, B.Typ);
    if not Emit then Exit;
    A := Load(A, Opnds[Lo]);
    Result.Reg := Alloc(B.Typ);
    Move(Result.Reg, A.Reg, B.Typ);
    Code.I21c(OP_CHECK_CAST, Result.Reg, drType, B.Typ.Desc);
    Exit;
  end;
  if (A.Typ.Kind = dtVariant) or (B.Typ.Kind = dtVariant) then
  begin
    Result := VarBinary(A, B, Op, Opnds[Lo], Opnds[Split + 1]);
    Exit;
  end;
  { strings: + concatenates }
  if (A.Typ.Kind in [dtString, dtChar]) and (B.Typ.Kind in [dtString, dtChar]) and (Op.Kind = tkSymbol) and
    (Op.Symbol = syPlus) then
  begin
    if A.IsConst and B.IsConst then
    begin
      V.Typ := C.TStr;
      if A.Typ.Kind = dtChar then V.S := WideCharUtf8(A.Value.I) else V.S := A.Value.S;
      if B.Typ.Kind = dtChar then V.S := V.S + WideCharUtf8(B.Value.I) else V.S := V.S + B.Value.S;
      Result := ConstItem(V);
      Exit;
    end;
    Result := EmptyItem;
    Result.Kind := ikValue;
    Result.Typ := C.TStr;
    if not Emit then Exit;
    A := ToStr(A, Opnds[Lo]);
    B := ToStr(B, Opnds[Split + 1]);
    Result.Reg := SystemCall('StrCat', '(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;', [A.Reg, B.Reg], 2,
      C.TStr);
    Exit;
  end;
  if ((A.Typ.Kind = dtPointer) or (B.Typ.Kind = dtPointer)) and (Op.Kind = tkSymbol) and
    (Op.Symbol in [syPlus, syMinus]) then
  begin
    Result := PtrArith(A, B, Op.Symbol = syMinus, Opnds[Lo], Opnds[Split + 1]);
    Exit;
  end;
  { sets: + union, - difference, * intersection }
  if (A.Typ.Kind = dtSet) or (B.Typ.Kind = dtSet) then
  begin
    if not ((A.Typ.Kind = dtSet) and (B.Typ.Kind = dtSet)) or (Op.Kind <> tkSymbol) or
      not (Op.Symbol in [syPlus, syMinus, syStar]) then
      Error(Opnds[Lo], 'Operator not applicable to this operand type');
    if A.Typ.Elem <> nil then RT := A.Typ else RT := B.Typ;
    { large sets: System's helpers }
    if A.Typ.IsBigSet or B.Typ.IsBigSet then
    begin
      if not RT.IsBigSet then if A.Typ.IsBigSet then RT := A.Typ else RT := B.Typ;
      A := BigSet(A, RT, Opnds[Lo]);
      B := BigSet(B, RT, Opnds[Split + 1]);
      Result := NewItem(ikValue, RT);
      if not Emit then Exit;
      A := Load(A, Opnds[Lo]);
      B := Load(B, Opnds[Split + 1]);
      case Op.Symbol of
        syPlus: Result.Reg := SystemCall('SetUnion', '(Ljava/util/BitSet;Ljava/util/BitSet;)Ljava/util/BitSet;', [A.Reg, B.Reg], 2, RT);
        syStar: Result.Reg := SystemCall('SetInter', '(Ljava/util/BitSet;Ljava/util/BitSet;)Ljava/util/BitSet;', [A.Reg, B.Reg], 2, RT);
      else
        Result.Reg := SystemCall('SetDiff', '(Ljava/util/BitSet;Ljava/util/BitSet;)Ljava/util/BitSet;', [A.Reg, B.Reg], 2, RT);
      end;
      Exit;
    end;
    if A.IsConst and B.IsConst then
    begin
      V := A.Value;
      V.Typ := RT;
      case Op.Symbol of
        syPlus: V.I := A.Value.I or B.Value.I;
        syMinus: V.I := A.Value.I and not B.Value.I;
        syStar: V.I := A.Value.I and B.Value.I;
      end;
      Result := ConstItem(V);
      Exit;
    end;
    Result := NewItem(ikValue, RT);
    if not Emit then Exit;
    A := Load(A, Opnds[Lo]);
    B := Load(B, Opnds[Split + 1]);
    Result.Reg := Alloc(RT);
    case Op.Symbol of
      syPlus: Code.I23x(OP_OR_LONG, Result.Reg, A.Reg, B.Reg);
      syStar: Code.I23x(OP_AND_LONG, Result.Reg, A.Reg, B.Reg);
    else
      Ra := Alloc(RT);
      LoadInt(Ra, -1, True);
      Code.I23x(OP_XOR_LONG, Ra, B.Reg, Ra);
      Code.I23x(OP_AND_LONG, Result.Reg, A.Reg, Ra);
    end;
    Exit;
  end;
  { numbers: the wider type, '/' a Double }
  if not ((A.Typ.Kind in [dtInt, dtInt64, dtFloat, dtBool, dtEnum, dtChar]) and
    (B.Typ.Kind in [dtInt, dtInt64, dtFloat, dtBool, dtEnum, dtChar])) then
    Error(Opnds[Lo], Format('Operator not applicable to this operand type (%s, %s)', [A.Typ.DisplayName,
      B.Typ.DisplayName]));
  if (Op.Kind = tkSymbol) and (Op.Symbol = sySlash) then RT := C.TDouble
  else if (A.Typ.Kind = dtFloat) or (B.Typ.Kind = dtFloat) then RT := C.TDouble
  else if (A.Typ.Kind = dtInt64) or (B.Typ.Kind = dtInt64) then RT := C.TInt64
  else if (A.Typ.Kind = dtBool) and (B.Typ.Kind = dtBool) then RT := C.TBool
  else RT := C.TInt;
  if (RT = C.TDouble) and (Op.Kind = tkKeyword) and (Op.Keyword in [kwDiv, kwMod, kwAnd, kwOr, kwXor, kwShl, kwShr])
  then
    Error(Opnds[Lo], 'Operator not applicable to this operand type');
  if A.IsConst and B.IsConst then
  begin
    V.Typ := RT;
    if RT = C.TDouble then
    begin
      if A.Typ.Kind = dtFloat then V.F := A.Value.F else V.F := A.Value.I;
      case Op.Symbol of
        syPlus: if B.Typ.Kind = dtFloat then V.F := V.F + B.Value.F else V.F := V.F + B.Value.I;
        syMinus: if B.Typ.Kind = dtFloat then V.F := V.F - B.Value.F else V.F := V.F - B.Value.I;
        syStar: if B.Typ.Kind = dtFloat then V.F := V.F * B.Value.F else V.F := V.F * B.Value.I;
        sySlash: if B.Typ.Kind = dtFloat then V.F := V.F / B.Value.F else V.F := V.F / B.Value.I;
      end;
      Result := ConstItem(V);
      Exit;
    end;
    if FoldInt(Op, A.Value.I, B.Value.I, R64) then
    begin
      if RT = C.TInt then R64 := Integer(R64);
      V.I := R64;
      Result := ConstItem(V);
      Exit;
    end;
  end;
  Result := EmptyItem;
  Result.Kind := ikValue;
  Result.Typ := RT;
  if not Emit then Exit;
  A := Convert(Load(A, Opnds[Lo]), RT, Opnds[Lo], False);
  B := Convert(Load(B, Opnds[Split + 1]), RT, Opnds[Split + 1], False);
  if Op.Kind = tkSymbol then
    case Op.Symbol of
      syPlus: BinOp := OP_ADD_INT;
      syMinus: BinOp := OP_SUB_INT;
      syStar: BinOp := OP_MUL_INT;
      sySlash: BinOp := OP_DIV_INT;
    else
      BinOp := OP_ADD_INT;
    end
  else
    case Op.Keyword of
      kwDiv: BinOp := OP_DIV_INT;
      kwMod: BinOp := OP_REM_INT;
      kwAnd: BinOp := OP_AND_INT;
      kwOr: BinOp := OP_OR_INT;
      kwXor: BinOp := OP_XOR_INT;
      kwShl: BinOp := OP_SHL_INT;
      kwShr: BinOp := OP_USHR_INT;
    else
      BinOp := OP_ADD_INT;
    end;
  if RT = C.TInt64 then Inc(BinOp, $0B)
  else if RT = C.TDouble then Inc(BinOp, $1B);
  Result.Reg := Alloc(RT);
  Ra := A.Reg;
  Rb := B.Reg;
  if (RT = C.TInt64) and (BinOp in [OP_SHL_LONG, OP_SHR_LONG, OP_USHR_LONG]) then
  begin
    { a long shifted by an int }
    Rb := Alloc(C.TInt);
    Code.I12x(OP_LONG_TO_INT, 0, Scratch(B.Reg, C.TInt64, 1));
    Move(Rb, 0, C.TInt);
  end;
  Code.I23x(BinOp, Result.Reg, Ra, Rb);
end;

function TGen.RangeType(const Ops, Opnds: array of Integer; Lo, Hi: Integer): TDType;
var
  Dry: TDryState;
begin
  BeginDry(Dry);
  try
    Result := Binary(-1, Ops, Opnds, Lo, Hi, nil).Typ;
  finally
    EndDry(Dry);
  end;
end;

function TGen.NewItem(Kind: TItemKind; Typ: TDType): TItem;
begin
  Result := EmptyItem;
  Result.Kind := Kind;
  Result.Typ := Typ;
end;

{ ---- operands --------------------------------------------------------------------------------------------------- }

{ a string constant's text: quoted parts, #nn characters, ^X control characters; UTF-8 }
function DecodeString(G: TGen; N: Integer): string;
var
  I, K: Integer;
  S: string;
  Parts: TLiteralParts;
begin
  Result := '';
  for I := G.T.Nodes[N].First to G.T.Nodes[N].Last do
  begin
    S := G.TokStr(I);
    if (G.Tok(I).Kind = tkSymbol) and (G.Tok(I).Symbol = syCaret) then Continue;
    if (I > G.T.Nodes[N].First) and (G.Tok(I - 1).Kind = tkSymbol) and (G.Tok(I - 1).Symbol = syCaret) then
    begin
      Result := Result + Chr(Ord(UpCase(S[1])) xor $40);
      Continue;
    end;
    Parts := LiteralParts(S);
    for K := 0 to High(Parts) do
      if Parts[K].Quoted then Result := Result + Parts[K].Text
      else if Parts[K].Code >= 0 then Result := Result + WideCharUtf8(Parts[K].Code);
  end;
end;

function TGen.Operand(N: Integer; Want: TDType): TItem;
var
  S: string;
  V: TDConstValue;
  W: WideString;
  A: TItem;
  K, P: Integer;
  E: Integer;
  D: Double;
begin
  case NodeKind(N) of
    pnExpr:
      Result := Expr(N, Want);
    pnNumber:
      begin
        S := TokStr(T.Nodes[N].First);
        FillChar(V, SizeOf(V), 0);
        if (S[1] <> '$') and ((Pos('.', S) > 0) or (Pos('e', LowerCase(S)) > 0)) then
        begin
          V.Typ := C.TDouble;
          Val(S, D, E);
          if E <> 0 then Error(N, 'Invalid number');
          V.F := D;
        end
        else
        begin
          V.I := StrToInt64(S);
          if (V.I >= -2147483647 - 1) and (V.I <= 2147483647) then V.Typ := C.TInt else V.Typ := C.TInt64;
        end;
        Result := ConstItem(V);
      end;
    pnString:
      begin
        FillChar(V, SizeOf(V), 0);
        V.S := DecodeString(Self, N);
        W := UTF8Decode(V.S);
        if (Length(W) = 1) or ((W = '') and (Length(V.S) = 1)) then
        begin
          V.Typ := C.TChar;
          if Length(W) = 1 then V.I := Ord(W[1]) else V.I := Ord(V.S[1]);
        end
        else
          V.Typ := C.TStr;
        Result := ConstItem(V);
      end;
    pnNil:
      begin
        FillChar(V, SizeOf(V), 0);
        V.Typ := C.TNil;
        Result := ConstItem(V);
      end;
    pnParen:
      begin
        Result := Expr(Child(N, 0), Want);
        K := T.Nodes[Child(N, 0)].Next;
        if K >= 0 then
        begin
          while K >= 0 do
          begin
            ApplyPart(Result, K, T.Nodes[K].Next < 0, False);
            K := T.Nodes[K].Next;
          end;
          { (X).Method: called, as a designator's last method is (Desig) }
          if Result.Kind = ikRoutine then
            if (Want <> nil) and (Want.Kind = dtProc) then Result := MethodPtr(Result, Want, N)
            else Result := CallItem(Result, -1, False);
        end;
      end;
    pnNot:
      begin
        A := Operand(Child(N, 0), nil);
        if A.Typ.Kind = dtVariant then
        begin
          Result := NewItem(ikValue, A.Typ);
          if Emit then
            Result.Reg := SystemCall('VarNot', '(Ljava/lang/Object;)Ljava/lang/Object;', [Load(A, N).Reg], 1, A.Typ);
          Exit;
        end;
        if not (A.Typ.Kind in [dtBool, dtInt, dtInt64]) then Error(N, 'Operator not applicable to this operand type');
        if A.IsConst then
        begin
          Result := A;
          if A.Typ.Kind = dtBool then Result.Value.I := Ord(A.Value.I = 0) else Result.Value.I := not A.Value.I;
          Exit;
        end;
        Result := NewItem(ikValue, A.Typ);
        if not Emit then Exit;
        A := Load(A, N);
        Result.Reg := Alloc(A.Typ);
        if A.Typ.Kind = dtBool then
          Code.I22b(OP_XOR_INT_LIT8, Result.Reg, A.Reg, 1)
        else if A.Typ.Kind = dtInt64 then
        begin
          Code.I12x(OP_NOT_LONG, 0, Scratch(A.Reg, A.Typ, 0));
          Move(Result.Reg, 0, A.Typ);
        end
        else
        begin
          Code.I12x(OP_NOT_INT, 0, Scratch(A.Reg, A.Typ, 0));
          Move(Result.Reg, 0, A.Typ);
        end;
      end;
    pnUnary:
      begin
        A := Operand(Child(N, 0), Want);
        if IsOp(T.Nodes[N].First, syPlus) then
        begin
          Result := A;
          Exit;
        end;
        if A.Typ.Kind = dtVariant then
        begin
          Result := NewItem(ikValue, A.Typ);
          if Emit then
            Result.Reg := SystemCall('VarNeg', '(Ljava/lang/Object;)Ljava/lang/Object;', [Load(A, N).Reg], 1, A.Typ);
          Exit;
        end;
        if not (A.Typ.Kind in [dtInt, dtInt64, dtFloat]) then Error(N, 'Operator not applicable to this operand type');
        if A.IsConst then
        begin
          Result := A;
          if A.Typ.Kind = dtFloat then Result.Value.F := -A.Value.F else Result.Value.I := -A.Value.I;
          Exit;
        end;
        Result := NewItem(ikValue, A.Typ);
        if A.Typ.Kind = dtInt then Result.Typ := C.TInt;
        if not Emit then Exit;
        A := Load(A, N);
        Result.Reg := Alloc(Result.Typ);
        case A.Typ.Kind of
          dtInt64: P := OP_NEG_LONG;
          dtFloat: if A.Typ.Bits = 64 then P := OP_NEG_DOUBLE else P := OP_NEG_FLOAT;
        else
          P := OP_NEG_INT;
        end;
        Code.I12x(P, 0, Scratch(A.Reg, A.Typ, 0));
        Move(Result.Reg, 0, Result.Typ);
      end;
    pnDesig:
      Result := Desig(N, Want, False);
    pnAddr:
      Result := AddrOf(Child(N, 0), Want, N);
    pnSetCons:
      if (Want <> nil) and (Want.Kind = dtOpenArray) then Result := ArrayCons(N, Want)
      else Result := SetCons(N, Want);
  else
    Error(N, 'Expression expected');
    Result := EmptyItem;
  end;
end;

{ ---- designators ------------------------------------------------------------------------------------------------- }

function UnitDescOf(C: TDroidCompiler; const UnitName: string): string;
begin
  Result := ClassDesc(UnitPackage(UnitName), UnitName);
end;

function TGen.MethodRef(S: TDSym): string;
begin
  if S.Owner <> nil then
    Result := S.Owner.Desc + '->' + S.JavaName + S.Proto
  else
    Result := UnitDescOf(C, S.UnitName) + '->' + S.JavaName + S.Proto;
end;

{ the call of a property's reader or writer S: an interface's through invoke-interface }
function PropInvoke(S: TDSym): Integer;
begin
  if (S.Owner <> nil) and (S.Owner.Kind = dtInterface) then Result := OP_INVOKE_INTERFACE
  else Result := OP_INVOKE_VIRTUAL;
end;

function TGen.SymItem(S: TDSym; N: Integer): TItem;
var
  R: Integer;
  Alias: TDSym;
begin
  Alias := nil;
  if S.AliasOf <> nil then
  begin
    Alias := S;
    S := S.AliasOf;
  end;
  Result := EmptyItem;
  Result.Sym := S;
  Result.Typ := S.Typ;
  case S.Kind of
    dsConst:
      Result := ConstItem(S.Value);
    dsVar:
      begin
        Result.Kind := ikLoc;
        if S.IsThreadVar then
        begin
          { a threadvar: this thread's box, from its unit's ThreadLocal }
          Result.Loc := lkBox;
          Result.Reg := Alloc(nil);
          if Emit then
          begin
            Code.I21c(OP_SGET_OBJECT, Result.Reg, drField, UnitDescOf(C, S.UnitName) + '->$tv:Ljava/lang/ThreadLocal;');
            Code.Invoke(OP_INVOKE_VIRTUAL, 'Ljava/lang/ThreadLocal;->get()Ljava/lang/Object;', [Result.Reg]);
            Code.I11x(OP_MOVE_RESULT_OBJECT, Result.Reg);
            Code.I21c(OP_CHECK_CAST, Result.Reg, drType, '[Ljava/lang/Object;');
            R := Alloc(C.TInt);
            LoadInt(R, S.ThreadSlot, False);
            Code.I23x(OP_AGET_OBJECT, Result.Reg, Result.Reg, R);
            Code.I21c(OP_CHECK_CAST, Result.Reg, drType, '[' + ElemDesc(S.Typ));
          end;
        end
        else if S.Place = vpGlobal then
        begin
          Result.FieldRef := UnitDescOf(C, S.UnitName) + '->' + S.JavaName + ':' + VarDesc(S);
          if S.Boxed then
          begin
            { a variable whose address is taken: its box, from the static field }
            Result.Loc := lkBox;
            Result.Reg := Alloc(nil);
            if Emit then Code.I21c(OP_SGET_OBJECT, Result.Reg, drField, Result.FieldRef);
          end
          else
            Result.Loc := lkStatic;
        end
        else if (S.Home <> nil) and (S.Home <> Routine) then
        begin
          { a variable of a routine around this one: its box, from that routine's frame }
          if S.FrameSlot <= 0 then
            Error(N, Format('''%s'' of the routine around this one cannot be used here', [S.Name]));
          Result.Loc := lkBox;
          Result.Reg := Alloc(nil);
          if Emit then
          begin
            R := Alloc(C.TInt);
            LoadInt(R, S.FrameSlot, False);
            Code.I23x(OP_AGET_OBJECT, Result.Reg, FrameOf(S.Home, N), R);
            Code.I21c(OP_CHECK_CAST, Result.Reg, drType, '[' + ElemDesc(S.Typ));
          end;
        end
        else if S.Boxed then
        begin
          Result.Loc := lkBox;
          Result.Reg := S.Reg;
        end
        else
        begin
          Result.Loc := lkReg;
          Result.Reg := S.Reg;
        end;
      end;
    dsField:
      begin
        if SelfReg < 0 then Error(N, Format('Field ''%s'' is not accessible here', [S.Name]));
        Result := FieldItem(S, SelfReg);
      end;
    dsProperty:
      begin
        if SelfReg < 0 then Error(N, Format('Property ''%s'' is not accessible here', [S.Name]));
        Result.Kind := ikLoc;
        Result.Loc := lkProp;
        Result.ObjReg := SelfReg;
      end;
    dsType:
      Result.Kind := ikType;
    dsRoutine:
      begin
        Result.Kind := ikRoutine;
        if (S.Owner <> nil) and not (rfStatic in S.Flags) and not (rfConstructor in S.Flags) then
          Result.SelfReg := SelfReg
        else if (S.Owner <> nil) and (rfConstructor in S.Flags) then
          Result.SelfReg := SelfReg;     // a constructor called inside a method: as a method
      end;
    dsUnit:
      begin
        Result.Kind := ikUnit;
        Result.Unit_ := TDroidUnit(S.Owner);
      end;
  end;
  { an absolute variable over another type's bytes: P^ of a view of the box of the variable it names }
  if (Alias <> nil) and Overlays(Alias) then
  begin
    Result := Overlay(Result, Alias.Typ, N);
    Exit;
  end;
  { an absolute variable of another object type: the place's value read as its own type }
  if (Alias <> nil) and (Alias.Typ <> S.Typ) then
  begin
    Result.Typ := Alias.Typ;
    Result.Recast := Alias.Typ.Desc <> 'Ljava/lang/Object;';
  end;
end;

function TGen.Desig(N: Integer; Want: TDType; AsStatement: Boolean): TItem;
var
  I, P, Last: Integer;
  S: TDSym;
  Name: string;
  Addr: Boolean;
begin
  Addr := TakeAddr;
  TakeAddr := False;
  CallWant := Want;
  I := T.Nodes[N].First;
  P := T.Nodes[N].Child;
  if (Tok(I).Kind = tkKeyword) and (Tok(I).Keyword = kwInherited) then
  begin
    if (SelfType = nil) or (SelfReg < 0) then Error(N, 'inherited is only allowed in methods');
    if (P >= 0) and (T.Nodes[P].First = I + 1) or (I + 1 > T.Nodes[N].Last) or (Tok(I + 1).Kind <> tkIdent) then
    begin
      { a bare inherited: the ancestor's method of the same name, with the same arguments }
      S := FindMember(SelfType.Parent, Routine.Name);
      if S = nil then
      begin
        Result := NewItem(ikVoid, nil);
        Exit;
      end;
      Result := SymItem(S, N);
      Result.SelfReg := SelfReg;
      Result.Super := True;
      Result := CallItem(Result, -2, AsStatement);
      Exit;
    end;
    Name := TokStr(I + 1);
    S := FindMember(SelfType.Parent, Name);
    if S = nil then Error(N, Format('Undeclared identifier: ''%s''', [Name]));
    Result := SymItem(S, N);
    if S.Kind = dsRoutine then
    begin
      Result.SelfReg := SelfReg;
      Result.Super := True;
    end;
  end
  else if (Tok(I).Kind = tkKeyword) and (Tok(I).Keyword = kwString) then
  begin
    Result := NewItem(ikType, C.TStr);
  end
  else
  begin
    Name := TokStr(I);
    { the members of the with statements' objects first }
    S := nil;
    for Last := High(Withs) downto 0 do
    begin
      S := FindMember(Withs[Last].Typ, Name);
      if S <> nil then
      begin
        Result := MemberItem(S, Withs[Last].Reg);
        Break;
      end;
    end;
    if S <> nil then
    begin
      while P >= 0 do
      begin
        Last := T.Nodes[P].Next;
        ApplyPart(Result, P, Last < 0, AsStatement);
        P := Last;
      end;
      if Result.Kind = ikRoutine then
        if (Want <> nil) and (Want.Kind = dtProc) then Result := MethodPtr(Result, Want, N)
        else Result := CallItem(Result, -1, AsStatement);
      Exit;
    end;
    S := Lookup(Name);
    if S = nil then Error(N, Format('Undeclared identifier: ''%s''', [Name]));
    { a function's name assigned inside it: its result }
    if (S.Kind = dsRoutine) and (Routine <> nil) and (S = Routine) and (ResultReg >= 0) and (P < 0) then
    begin
      Result := NewItem(ikLoc, Routine.ResultType);
      Result.Loc := lkReg;
      Result.Reg := ResultReg;
      if not AsStatement then
      begin
        Result := SymItem(S, N);
        Result := CallItem(Result, -1, False);
      end;
      Exit;
    end;
    Result := SymItem(S, N);
  end;
  while P >= 0 do
  begin
    Last := T.Nodes[P].Next;
    ApplyPart(Result, P, Last < 0, AsStatement);
    P := Last;
  end;
  if (Result.Kind = ikRoutine) and not Addr then
    if (Want <> nil) and (Want.Kind = dtProc) then Result := MethodPtr(Result, Want, N)
    else Result := CallItem(Result, -1, AsStatement);
end;

function TGen.AddrOf(D: Integer; Want: TDType; N: Integer): TItem;
var
  It: TItem;
  A, I: Integer;
begin
  if (Want <> nil) and (Want.Kind = dtProc) then
  begin
    { @Proc as a procedural value: the routine itself }
    Result := Expr(D, Want);
    Exit;
  end;
  TakeAddr := True;
  try
    It := Expr(D, nil);
  finally
    TakeAddr := False;
  end;
  Result := NewItem(ikValue, C.TNil);
  if It.Kind = ikRoutine then Error(N, 'The address of a routine needs a procedural type on Android');
  if It.Kind <> ikLoc then Error(N, 'Variable required');
  { @Buffer of an untyped parameter: its pointer }
  if (It.Kind = ikLoc) and (It.Typ = C.TUntyped) then
  begin
    Result := Load(It, N);
    Result.Typ := C.TNil;
    Exit;
  end;
  { @Obj.Prop of a property that reads a field: the field's }
  if (It.Kind = ikLoc) and (It.Loc = lkProp) and (It.Sym.ReadSym <> nil) and (It.Sym.ReadSym.Kind = dsField) and
    (It.Sym.IndexParams = nil) then
    It := FieldItem(It.Sym.ReadSym, It.ObjReg);
  { @P of a procedural variable: its value }
  if It.Typ.Kind = dtProc then
  begin
    Result := Load(It, N);
    Result.Typ := C.TNil;
    Exit;
  end;
  A := -1;
  I := -1;
  case It.Loc of
    lkBox:
      { a variable kept in its box: element 0 of it }
      if Emit then
      begin
        A := It.Reg;
        I := Alloc(C.TInt);
        LoadInt(I, 0, False);
      end;
    lkArray:
      begin
        { @P^, @P[I]: the pointer moved to the element - a view's stays one }
        if (It.PtrReg >= 0) and (It.IdxReg = It.PtrIdx) then
        begin
          if Emit then
            Result.Reg := SystemCall('PtrTo', '(Lsystem/TPtr;I)Lsystem/TPtr;', [It.PtrReg, It.IdxReg], 2, C.TNil);
          Exit;
        end;
        A := It.ObjReg;
        I := It.IdxReg;
      end;
    lkStrChar:
      begin
        { @S[I]: a PChar over a copy of the string's characters, at I (a string of Android's cannot change) }
        if Emit then
          Result.Reg := PtrMove(SystemCall('StrToPChar', '(Ljava/lang/String;)Lsystem/TPtr;', [Load(It.StrLoc^, N).Reg], 1,
            C.TNil), AddConst(It.IdxReg, -1), False);
        Exit;
      end;
  else
    Error(N, 'The address of a field, a property or a character of a string is not supported on Android yet');
  end;
  if Emit then Result.Reg := SizedPtr(A, I, It.Typ, C.TNil);
end;

function TGen.PtrMove(P, Count: Integer; Minus: Boolean): Integer;
var
  R: Integer;
begin
  R := Count;
  if Minus then
  begin
    R := Alloc(C.TInt);
    LoadInt(R, 0, False);
    Code.I23x(OP_SUB_INT, R, R, Count);
  end;
  Result := SystemCall('PtrAdd', '(Lsystem/TPtr;I)Lsystem/TPtr;', [P, R], 2, C.TNil);
end;

function TGen.VarBox(const It: TItem; N: Integer): TItem;
var
  V: TItem;
  F: TDType;
begin
  Result := NewItem(ikValue, C.TVariant);
  if not Emit then Exit;
  F := It.Typ;
  if F.Kind in [dtString, dtChar] then
  begin
    { a string is a java.lang.String already }
    Result.Reg := ToStr(It, N).Reg;
    Exit;
  end;
  if F.Kind = dtBool then
  begin
    V := Load(It, N);
    Invoke(OP_INVOKE_STATIC, 'Ljava/lang/Boolean;->valueOf(Z)Ljava/lang/Boolean;', [V.Reg], 1);
  end
  else if (F.Kind = dtInt64) or (F.Kind = dtInt) and F.Unsigned and (F.Bits = 32) then
  begin
    { an Int64; a Cardinal by its value }
    V := Load(Convert(It, C.TInt64, N, False), N);
    Invoke(OP_INVOKE_STATIC, 'Ljava/lang/Long;->valueOf(J)Ljava/lang/Long;', [V.Reg, V.Reg + 1], 2);
  end
  else if (F.Kind = dtFloat) and (SameText(F.Name, 'TDateTime') or SameText(F.Name, 'TDate') or
    SameText(F.Name, 'TTime')) then
  begin
    { a date and time: varDate, System's TVarDate }
    V := Load(Convert(It, C.TDouble, N, False), N);
    Result.Reg := SystemCall('VarDate', '(D)Ljava/lang/Object;', [V.Reg, V.Reg + 1], 2, C.TVariant);
    Exit;
  end
  else if F.Kind = dtFloat then
  begin
    V := Load(Convert(It, C.TDouble, N, False), N);
    Invoke(OP_INVOKE_STATIC, 'Ljava/lang/Double;->valueOf(D)Ljava/lang/Double;', [V.Reg, V.Reg + 1], 2);
  end
  else
  begin
    V := Load(Convert(It, C.TInt, N, True), N);
    Invoke(OP_INVOKE_STATIC, 'Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;', [V.Reg], 1);
  end;
  Result.Reg := Alloc(C.TVariant);
  MoveResult(Result.Reg, C.TVariant);
end;

function TGen.VarUnbox(const It: TItem; Typ: TDType; N: Integer): TItem;
var
  V, S: TItem;
  One: Integer;
begin
  Result := NewItem(ikValue, Typ);
  if not Emit then Exit;
  V := Load(It, N);
  case Typ.Kind of
    dtString: Result.Reg := SystemCall('VarToStr', '(Ljava/lang/Object;)Ljava/lang/String;', [V.Reg], 1, Typ);
    dtChar:
      begin
        { a string's first character }
        S := NewItem(ikValue, C.TStr);
        S.Reg := SystemCall('VarToStr', '(Ljava/lang/Object;)Ljava/lang/String;', [V.Reg], 1, C.TStr);
        One := Alloc(C.TInt);
        LoadInt(One, 1, False);
        Result.Reg := SystemCall('StrChar', '(Ljava/lang/String;I)C', [S.Reg, One], 2, C.TChar);
      end;
    dtBool: Result.Reg := SystemCall('VarToBool', '(Ljava/lang/Object;)Z', [V.Reg], 1, Typ);
    dtInt64: Result.Reg := SystemCall('VarToInt64', '(Ljava/lang/Object;)J', [V.Reg], 1, Typ);
    dtFloat:
      begin
        S := NewItem(ikValue, C.TDouble);
        S.Reg := SystemCall('VarToFloat', '(Ljava/lang/Object;)D', [V.Reg], 1, C.TDouble);
        Result := Convert(S, Typ, N, True);
      end;
  else
    S := NewItem(ikValue, C.TInt);
    S.Reg := SystemCall('VarToInt', '(Ljava/lang/Object;)I', [V.Reg], 1, C.TInt);
    Result := Convert(S, Typ, N, True);
  end;
end;

function TGen.VarBinary(const A, B: TItem; Op: PToken; NA, NB: Integer): TItem;
var
  Code_: Integer;
  X, Y: TItem;
  R: Integer;
begin
  Code_ := -1;
  if Op.Kind = tkSymbol then
    case Op.Symbol of
      syPlus: Code_ := 0;
      syMinus: Code_ := 1;
      syStar: Code_ := 2;
      sySlash: Code_ := 3;
    end
  else if Op.Kind = tkKeyword then
    case Op.Keyword of
      kwDiv: Code_ := 4;
      kwMod: Code_ := 5;
      kwAnd: Code_ := 6;
      kwOr: Code_ := 7;
      kwXor: Code_ := 8;
    end;
  if Code_ < 0 then Error(NA, 'Operator not applicable to this operand type');
  X := Convert(A, C.TVariant, NA, False);
  Y := Convert(B, C.TVariant, NB, False);
  Result := NewItem(ikValue, C.TVariant);
  if not Emit then Exit;
  R := Alloc(C.TInt);
  LoadInt(R, Code_, False);
  Result.Reg := SystemCall('VarOp', '(ILjava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;',
    [R, Load(X, NA).Reg, Load(Y, NB).Reg], 3, C.TVariant);
end;

function TGen.PtrArith(const A, B: TItem; Minus: Boolean; NA, NB: Integer): TItem;
var
  X, Y: TItem;
begin
  if (A.Typ.Kind = dtPointer) and (B.Typ.Kind = dtPointer) then
  begin
    { the characters between two PChars into one array }
    if not Minus or not IsPChar(A.Typ) or not IsPChar(B.Typ) then
      Error(NA, 'Operator not applicable to this operand type');
    Result := NewItem(ikValue, C.TInt);
    if Emit then
      Result.Reg := SystemCall('PtrDiff', '(Lsystem/TPtr;Lsystem/TPtr;)I', [Load(A, NA).Reg, Load(B, NB).Reg], 2,
        C.TInt);
    Exit;
  end;
  if A.Typ.Kind = dtPointer then
  begin
    X := A;
    Y := Convert(B, C.TInt, NB, False);
  end
  else
  begin
    if Minus then Error(NA, 'Operator not applicable to this operand type');
    X := B;
    Y := Convert(A, C.TInt, NA, False);
  end;
  if not IsPChar(X.Typ) then Error(NA, 'Operator not applicable to this operand type');
  Result := NewItem(ikValue, X.Typ);
  if Emit then Result.Reg := PtrMove(Load(X, NA).Reg, Load(Y, NB).Reg, Minus);
end;

{ a place inside Base (a record's field, a static array's element) is in the element of the pointer Base was reached
  through too: a store into it gives that element back }
procedure KeepPointer(var It: TItem; const Base: TItem);
begin
  It.PtrReg := Base.PtrReg;
  It.PtrIdx := Base.PtrIdx;
end;

function TGen.ApplyPart(var It: TItem; P: Integer; IsLast, AsStatement: Boolean): Boolean;
var
  Name: string;
  S: TDSym;
  Obj, Idx, Via: TItem;
  K, J, Cnt, Arr, Pos: Integer;
  Cls: TDType;
begin
  Result := True;
  case NodeKind(P) of
    pnMember:
      begin
        Name := TokStr(T.Nodes[P].First + 1);
        if It.Kind = ikRoutine then It := CallItem(It, -1, False);
        case It.Kind of
          ikUnit:
            begin
              S := It.Unit_.Intf.FindHere(Name);
              if S = nil then Error(P, Format('Undeclared identifier: ''%s''', [Name]));
              It := SymItem(S, P);
              if It.Kind = ikRoutine then It.SelfReg := -1;
            end;
          ikType:
            begin
              Cls := It.Typ;
              if Cls.Kind = dtEnum then
              begin
                S := UnitLookup(C, U, Name);
                if (S = nil) or (S.Kind <> dsConst) then Error(P, Format('Undeclared identifier: ''%s''', [Name]));
                It := SymItem(S, P);
                Exit;
              end;
              S := FindMember(Cls, Name);
              if S = nil then Error(P, Format('Undeclared identifier: ''%s''', [Name]));
              It := SymItem(S, P);
              It.SelfReg := -1;
              if (S.Kind = dsRoutine) and (rfConstructor in S.Flags) then
              begin
                It.ClassRef := True;
                It.Typ := Cls;
              end
              else if (S.Kind = dsRoutine) and not (rfStatic in S.Flags) then
                Error(P, 'Method needs an object');
            end;
          ikValue, ikLoc:
            begin
              { P.X: the record or object P points at (Delphi's extended syntax) }
              if (It.Typ <> nil) and (It.Typ.Kind = dtPointer) then It := Deref(It, P);
              Cls := It.Typ;
              { a class reference's value: its class's constructor - an instance of the class it holds, the constructor
                called virtually, as Delphi's virtual constructors - or class method }
              if (Cls <> nil) and (Cls.Kind = dtClassRef) and (Cls.Elem <> nil) then
              begin
                S := FindMember(Cls.Elem, Name);
                if S = nil then Error(P, Format('Undeclared identifier: ''%s''', [Name]));
                if (S.Kind = dsRoutine) and (rfConstructor in S.Flags) then
                begin
                  if Cls.Elem.IsJava or Cls.Elem.JavaRoot then
                    Error(P, 'A Java class''s constructor is not called through a class reference');
                  if Emit then Obj := Load(It, P) else Obj := NewItem(ikValue, Cls);
                  It := SymItem(S, P);
                  It.SelfReg := -1;
                  It.ClassRef := True;
                  It.Typ := Cls.Elem;
                  It.ClassReg := Obj.Reg;
                  Exit;
                end;
                if (S.Kind = dsRoutine) and (rfStatic in S.Flags) then
                begin
                  { a virtual class method would be the class's own: Java's static methods have no such dispatch }
                  if (rfVirtual in S.Flags) or (rfOverride in S.Flags) then
                    Error(P, 'A virtual class method called through a class reference is not available on Android');
                  It := SymItem(S, P);
                  It.SelfReg := -1;
                  Exit;
                end;
                { ClassName of the class it holds: the java.lang.Class's simple name, the Pascal class's name }
                if SameText(Name, 'ClassName') then
                begin
                  S := UnitLookup(C, C.FSystem, 'JClass');
                  if S <> nil then S := FindMember(S.Typ, 'getSimpleName');
                  if S = nil then Error(P, 'Method needs an object');
                  if Emit then It := MemberItem(S, Load(It, P).Reg) else It := MemberItem(S, 0);
                  Exit;
                end;
                Error(P, 'Method needs an object');
              end;
              if not (Cls.Kind in [dtClass, dtInterface, dtString, dtRecord]) then
                Error(P, 'Record, object or class type required');
              if Cls.Kind = dtString then Cls := C.TStr;
              S := FindMember(Cls, Name);
              if (S = nil) and (Cls.Kind = dtString) then
              begin
                S := UnitLookup(C, C.FSystem, 'JString');
                if S <> nil then S := FindMember(S.Typ, Name);
              end;
              if S = nil then Error(P, Format('Undeclared identifier: ''%s''', [Name]));
              Via := It;
              if (It.Kind = ikLoc) and (It.Loc = lkBytes) then
              begin
                { a record in a record's bytes: its field is there too }
                It := BytesAt(It, DelphiFieldOffset(Cls, S), -1, S.Typ);
                KeepPointer(It, Via);
                Exit;
              end;
              Obj := Load(It, P);
              if Emit then It := MemberItem(S, Obj.Reg) else It := MemberItem(S, 0);
              if Cls.Kind = dtRecord then KeepPointer(It, Via);
            end;
        else
          Error(P, 'Record, object or class type required');
        end;
      end;
    pnIndex:
      begin
        if It.Kind = ikRoutine then It := CallItem(It, -1, False);
        if IsArrayProp(It) or ((It.Typ <> nil) and (It.Typ.Kind in [dtClass, dtInterface])) then
          K := -1                       // an array property: below
        else
          K := T.Nodes[P].Child;
        if K < 0 then IndexProperty(It, P);
        while K >= 0 do
        begin
          if (It.Kind = ikLoc) and (It.Loc = lkBytes) and (It.Typ.Kind = dtArray) then
          begin
            { an element of a static array in a record's bytes }
            Idx := IndexValue(K);
            Via := It;
            if Emit then
              It := BytesAt(It, -It.Typ.Low * DelphiSize(It.Typ.Elem), Load(Idx, K).Reg, It.Typ.Elem)
            else
              It := BytesAt(It, 0, -1, It.Typ.Elem);
            KeepPointer(It, Via);
            K := T.Nodes[K].Next;
            Continue;
          end;
          case It.Typ.Kind of
            dtArray, dtDynArray, dtOpenArray:
              begin
                Via := It;
                Obj := Load(It, P);
                Idx := IndexValue(K);
                It := NewItem(ikLoc, Obj.Typ.Elem);
                It.Loc := lkArray;
                if Obj.Typ.Kind = dtArray then KeepPointer(It, Via);
                if Emit then
                begin
                  It.ObjReg := Obj.Reg;
                  Idx := Load(Idx, K);
                  if (Obj.Typ.Kind = dtArray) and (Obj.Typ.Low <> 0) then
                  begin
                    It.IdxReg := Alloc(C.TInt);
                    if (-Obj.Typ.Low >= -32768) and (-Obj.Typ.Low <= 32767) then
                      Code.I22s(OP_ADD_INT_LIT16, Dest4(It.IdxReg, 1), Scratch(Idx.Reg, C.TInt, 0),
                        -Obj.Typ.Low)
                    else
                      Error(K, 'Array bound too large');
                    if It.IdxReg > 15 then Move(It.IdxReg, 2, C.TInt);
                  end
                  else
                    It.IdxReg := Idx.Reg;
                end;
              end;
            dtVariant:
              begin
                { V[I] / V[I, J] of a variant array: its element, a Variant, in the array's items - the indexes in an
                  int[] of their own, System's flat index of them }
                Obj := Load(It, P);
                Cnt := 0;
                J := K;
                while J >= 0 do
                begin
                  Inc(Cnt);
                  J := T.Nodes[J].Next;
                end;
                Arr := -1;
                Pos := -1;
                if Emit then
                begin
                  Arr := Alloc(C.TNil);
                  Pos := Alloc(C.TInt);
                  LoadInt(Pos, Cnt, False);
                  Code.I22c(OP_NEW_ARRAY, Dest4(Arr, 1), Scratch(Pos, C.TInt, 0), drType, '[I');
                  if Arr > 15 then Move(Arr, 2, C.TNil);
                end;
                J := 0;
                while True do
                begin
                  Idx := Convert(IndexValue(K), C.TInt, K, False);
                  if Emit then
                  begin
                    LoadInt(Pos, J, False);
                    Code.I23x(OP_APUT, Load(Idx, K).Reg, Arr, Pos);
                  end;
                  Inc(J);
                  if T.Nodes[K].Next < 0 then Break;
                  K := T.Nodes[K].Next;
                end;
                It := NewItem(ikLoc, C.TVariant);
                It.Loc := lkArray;
                if Emit then
                begin
                  It.ObjReg := SystemCall('VarArrayItems', '(Ljava/lang/Object;)[Ljava/lang/Object;', [Obj.Reg], 1,
                    C.TNil);
                  It.IdxReg := SystemCall('VarArrayIndex', '(Ljava/lang/Object;[I)I', [Obj.Reg, Arr], 2, C.TInt);
                end;
              end;
            dtPointer:
              begin
                { P[I] of a PChar: the character I after P's }
                if not IsPChar(It.Typ) then Error(P, 'Array type required');
                Idx := Convert(IndexValue(K), C.TInt, K, False);
                if Emit then It := Deref(It, K, Load(Idx, K).Reg) else It := Deref(It, K);
              end;
            dtString:
              begin
                Obj := It;
                Idx := IndexValue(K);
                It := NewItem(ikLoc, C.TChar);
                It.Loc := lkStrChar;
                New(It.StrLoc);
                It.StrLoc^ := Obj;
                if Emit then It.IdxReg := Load(Idx, K).Reg;
              end;
          else
            Error(P, 'Array type required');
          end;
          K := T.Nodes[K].Next;
        end;
      end;
    pnCall:
      begin
        case It.Kind of
          ikRoutine:
            It := CallItem(It, P, AsStatement and IsLast);
          ikValue, ikLoc:
            if It.Typ.Kind = dtProc then It := CallProc(It, P)
            else Error(P, 'Method, procedure or function expected');
          ikType:
            begin
              { a typecast }
              if ChildCount(P) <> 1 then Error(P, 'Invalid typecast');
              Obj := Expr(Child(Child(P, 0), 0), nil);
              It := Convert(Obj, It.Typ, P, True);
            end;
        else
          Error(P, 'Method, procedure or function expected');
        end;
      end;
    pnDeref:
      It := Deref(It, P);
  end;
end;

{ ---- calls ------------------------------------------------------------------------------------------------------ }

function TGen.ArgList(N: Integer): TList;
var
  K: Integer;
begin
  Result := TList.Create;
  if N < 0 then Exit;
  K := T.Nodes[N].Child;
  while K >= 0 do
  begin
    Result.Add(Pointer(T.Nodes[K].Child));       // the argument's expression
    K := T.Nodes[K].Next;
  end;
end;

{ how well a value of From fits a parameter of Dest: 0 not, 1 with a conversion, 2 the same kind, 3 the same type }
function TGen.Compatible(From, Dest: TDType): Integer;
begin
  Result := 0;
  if (From = nil) or (Dest = nil) then Exit;
  if From = Dest then
  begin
    Result := 3;
    Exit;
  end;
  { a distinct type and its base: one representation }
  if (From.Kind = Dest.Kind) and (From.Desc = Dest.Desc) and (From.Bits = Dest.Bits) and
    (From.Kind in [dtInt64, dtFloat, dtBool, dtChar, dtString]) then
  begin
    Result := 3;
    Exit;
  end;
  if (From.Kind = dtVariant) and VariantScalar(Dest) or (Dest.Kind = dtVariant) and VariantScalar(From) then
  begin
    Result := 1;
    Exit;
  end;
  case Dest.Kind of
    dtInt:
      if From.Kind = dtInt then Result := 2 else if From.Kind = dtInt64 then Result := 1;
    dtInt64:
      if From.Kind = dtInt64 then Result := 2 else if From.Kind = dtInt then Result := 1;
    dtFloat:
      if From.Kind = dtFloat then Result := 2 else if From.Kind in [dtInt, dtInt64] then Result := 1;
    dtBool:
      if From.Kind = dtBool then Result := 2;
    dtChar:
      if From.Kind = dtChar then Result := 2;
    dtString:
      if From.Kind = dtString then Result := 2 else if From.Kind = dtChar then Result := 1
      else if (From.Kind = dtNil) or IsPChar(From) or IsCharBuffer(From) then Result := 1;
    dtEnum:
      if (From.Kind = dtEnum) and ((From.EnumNames = nil) or (Dest.EnumNames = nil) or
        (From.EnumNames.Text = Dest.EnumNames.Text)) then Result := 2;
    dtClass, dtInterface:
      { nil: a reference before a string (TXMLDocument.Create(nil): its owner, not a file name) }
      if From.Kind = dtNil then Result := 2
      { an object for an interface it implements: a conversion, after a class it descends from }
      else if (From.Kind = dtClass) and (Dest.Kind = dtInterface) and From.InheritsFrom(Dest) then Result := 1
      else if (From.Kind in [dtClass, dtInterface]) and From.InheritsFrom(Dest) then Result := 2
      else if (Dest.Desc = 'Ljava/lang/Object;') and From.IsObject then Result := 1
      else if (From.Kind = dtString) and ((Dest.Desc = 'Ljava/lang/String;') or
        (Dest.Desc = 'Ljava/lang/CharSequence;')) then Result := 2;
    dtDynArray, dtOpenArray:
      if (From.Kind in [dtDynArray, dtOpenArray, dtArray]) and (From.Elem <> nil) and (Dest.Elem <> nil) and
        (From.Elem.Desc = Dest.Elem.Desc) then Result := 2
      else if From.Kind = dtNil then Result := 1;
    dtArray:
      if (From.Kind = dtArray) and (From.Desc = Dest.Desc) and (From.High - From.Low = Dest.High - Dest.Low) then
        Result := 2;
    dtClassRef:
      if (From.Kind = dtClassRef) and ((From.Elem = nil) or (Dest.Elem = nil) or From.Elem.InheritsFrom(Dest.Elem)) then
        Result := 2
      else if From.Kind = dtNil then Result := 1;
    dtSet:
      if From.Kind = dtSet then Result := 2;
    dtRecord:
      if (From.Kind = dtRecord) and From.ObjectType and From.InheritsFrom(Dest) then Result := 2
      { an interface type for a TGUID: its identification (Convert) }
      else if (From.Kind = dtClassRef) and (From.Elem <> nil) and (From.Elem.Kind = dtInterface) and
        (C.TGuid <> nil) and (Dest.Desc = C.TGuid.Desc) then Result := 2;
    dtProc:
      if From.Kind in [dtProc, dtNil] then Result := 2;
    dtNil:
      if From.IsObject then Result := 1;
    dtFile:
      if From.Kind = dtFile then Result := 2;
    dtPointer:
      if (From.Kind = dtPointer) and ((From.Elem = Dest.Elem) or (From.Elem = nil) or (Dest.Elem = nil)) then Result := 2
      else if From.Kind = dtNil then Result := 1
      else if IsPChar(Dest) and ((From.Kind in [dtString, dtChar]) or IsCharBuffer(From)) then Result := 1;
  end;
  if (Result = 0) and (Dest.Kind in [dtClass, dtInterface]) and (Dest.Desc = From.Desc) then Result := 2;
end;

{ A and B take the same parameters: an override and the method it overrides }
function SameParams(A, B: TDSym): Boolean;
var
  I: Integer;
begin
  Result := A.ParamCount = B.ParamCount;
  if Result then
    for I := 0 to A.ParamCount - 1 do
      if (A.Param(I).Typ <> B.Param(I).Typ) and (A.Param(I).Typ.Desc <> B.Param(I).Typ.Desc) then
      begin
        Result := False;
        Exit;
      end;
end;

{ one of First's overloads takes a procedural value as its parameter I }
function ProcParamAt(First: TDSym; I: Integer): Boolean;
var
  S: TDSym;
begin
  Result := True;
  S := First;
  while S <> nil do
  begin
    if (S.Kind = dsRoutine) and (I < S.ParamCount) and (S.Param(I).Typ <> nil) and (S.Param(I).Typ.Kind = dtProc) then
      Exit;
    S := S.Overloads;
  end;
  Result := False;
end;

function TGen.ChooseOverload(First: TDSym; ArgsNode: Integer; out Err: string): TDSym;
var
  Args: TList;
  S, Head: TDSym;
  I, Score, Best, Fit, Count: Integer;
  Ambiguous: Boolean;
  AT: TDType;
  Types: TList;
begin
  Result := nil;
  Err := '';
  Args := ArgList(ArgsNode);
  Types := TList.Create;
  try
    { a constructor [a, b ...] has no type of its own: an open array's or a set's, by the parameter }
    for I := 0 to Args.Count - 1 do
      if IsBracketList(Integer(Args[I])) then Types.Add(nil)
      else
        try
          Types.Add(ExprType(Integer(Args[I])));
        except
          { a method that takes parameters named for a procedural parameter (NewLink(Self, DataChange)): no call of it
            without its arguments - a method pointer, which the parameter's type makes }
          on E: EDroid do
            if ProcParamAt(First, I) then Types.Add(nil) else raise;
        end;
    Best := -1;
    Ambiguous := False;
    Count := 0;
    S := First;
    Head := First;
    while S <> nil do
    begin
      if S.Kind = dsRoutine then
      begin
        Inc(Count);
        if (Args.Count <= S.ParamCount) and ((Args.Count = S.ParamCount) or (S.Param(Args.Count).Default >= 0)) then
        begin
          Score := 0;
          for I := 0 to Args.Count - 1 do
          begin
            AT := TDType(Types[I]);
            { an untyped parameter takes any variable }
            if S.Param(I).Untyped then
            begin
              if AT <> nil then Fit := 1 else Fit := 0;
            end
            { a var parameter: Delphi's identical type first - Val's Cardinal, Byte ... overloads before Integer's,
              which share the JVM's int -; one of the same representation still fits }
            else if S.Param(I).Boxed then
            begin
              if (AT = nil) or (AT.Desc <> S.Param(I).Typ.Desc) then Fit := 0
              else if (AT = S.Param(I).Typ) or (AT.Kind = S.Param(I).Typ.Kind) and (AT.Bits = S.Param(I).Typ.Bits) and
                (AT.Unsigned = S.Param(I).Typ.Unsigned) then Fit := 3
              else Fit := 1;
            end
            { [a, b ...] given for an open array: an array constructor }
            else if IsBracketList(Integer(Args[I])) then
            begin
              if S.Param(I).Typ.Kind in [dtOpenArray, dtSet] then Fit := 2 else Fit := 0;
            end
            { a procedure named for a procedural parameter (Synchronize(Report)): the procedure, not a call - a
              call of it has no value to give }
            else if (AT = nil) and (S.Param(I).Typ.Kind = dtProc) then
              Fit := 2
            else
              Fit := Compatible(AT, S.Param(I).Typ);
            if Fit = 0 then
            begin
              Score := -1;
              Break;
            end;
            Inc(Score, Fit);
          end;
          if Score > Best then
          begin
            Best := Score;
            Result := S;
            Ambiguous := False;
          end
          else if (Score = Best) and (Score >= 0) and not SameParams(S, Result) then
            Ambiguous := True;
        end;
      end;
      S := S.Overloads;
      { a method declared overload leaves its class's ancestors' methods of the name callable }
      if (S = nil) and (rfOverload in Head.Flags) and (Head.Owner <> nil) and (Head.Owner.Kind = dtClass) and
        (Head.Owner.Parent <> nil) then
      begin
        S := FindMember(Head.Owner.Parent, Head.Name);
        if (S <> nil) and (S.Kind = dsRoutine) then Head := S else S := nil;
      end;
    end;
    if Result = nil then
    begin
      if Count > 1 then Err := 'There is no overloaded version of ''' + First.Name + ''' that can be called with these arguments'
      else if (First.ParamCount < Args.Count) then Err := 'Too many actual parameters'
      else if (Args.Count < First.ParamCount) then Err := 'Not enough actual parameters'
      else Err := 'Incompatible types';
    end
    else if Ambiguous and (Best >= 0) and (Count > 1) then
      Err := 'Ambiguous overloaded call to ''' + First.Name + '''';
  finally
    Args.Free;
    Types.Free;
  end;
end;

function ElemOp(const Desc: string; Base: Byte): Byte;
begin
  { aget / iget / sget and their puts: + 0 int, + 1 wide, + 2 object, + 3 boolean, + 4 byte, + 5 char, + 6 short }
  case Desc[1] of
    'J', 'D': Result := Base + 1;
    'L', '[': Result := Base + 2;
    'Z': Result := Base + 3;
    'B': Result := Base + 4;
    'C': Result := Base + 5;
    'S': Result := Base + 6;
  else
    Result := Base;
  end;
end;

{ whether argument N (for a parameter of type Want; nil: untyped) calls a routine or a property's reader: its value is
  made by code with effects, which Delphi 7 runs before it reads the plain values }
function TGen.ArgCalls(N: Integer; Want: TDType): Boolean;
var
  Dry: TDryState;
  It: TItem;
  Before: Integer;
begin
  BeginDry(Dry);
  try
    Before := Calls;
    It := Expr(N, Want);
    Result := (Calls <> Before) or (It.Kind = ikLoc) and (It.Loc = lkProp);
  finally
    EndDry(Dry);
  end;
end;

{ the order in which Delphi 7 evaluates the arguments Args of a call of S, into Order: those that call something (ArgCalls)
  from the last to the first, then the plain values - variables, constants, a default parameter's -, which it reads
  when the call is made }
procedure TGen.ArgOrder(Args: TList; S: TDSym; var Order: array of Integer);
var
  I, K: Integer;
  Calls_: array of Boolean;
  P: TDSym;
  Want: TDType;
begin
  SetLength(Calls_, Length(Order));
  for I := 0 to High(Order) do
  begin
    P := S.Param(I);
    if P.Untyped then Want := nil else Want := P.Typ;
    Calls_[I] := (I < Args.Count) and (Length(Order) > 1) and ArgCalls(Integer(Args[I]), Want);
  end;
  K := 0;
  for I := High(Order) downto 0 do
    if Calls_[I] then
    begin
      Order[K] := I;
      Inc(K);
    end;
  for I := High(Order) downto 0 do
    if not Calls_[I] then
    begin
      Order[K] := I;
      Inc(K);
    end;
end;

function TGen.CallItem(var It: TItem; ArgsNode: Integer; AsStatement: Boolean): TItem;
var
  S: TDSym;
  Err: string;
  Args: TList;
  Regs: array of Integer;
  Boxes: array of Integer;
  BoxLocs: array of TItem;
  ArgRegs, Order: array of Integer;
  I, K, NArg, Obj: Integer;
  V: TItem;
  P: TDSym;
  Op: Byte;
  Ref: string;
  NewObj, Skip: Boolean;
  SkipL: TDexLabel;

  procedure AddReg(R: Integer; Wide: Boolean);
  begin
    SetLength(Regs, Length(Regs) + 1);
    Regs[High(Regs)] := R;
    if Wide then
    begin
      SetLength(Regs, Length(Regs) + 1);
      Regs[High(Regs)] := R + 1;
    end;
  end;

begin
  Inc(Calls);
  S := It.Sym;
  if rfIntrinsic in S.Flags then
  begin
    Result := Intrinsic(S, ArgsNode, ArgsNode, AsStatement);
    Exit;
  end;
  if ArgsNode = -2 then
  begin
    { a bare inherited: the routine's own parameters }
    if Emit then
    begin
      SetLength(Regs, 0);
      AddReg(It.SelfReg, False);
      for I := 0 to Routine.ParamCount - 1 do
      begin
        P := Locals.FindHere(Routine.Param(I).Name);
        AddReg(P.Reg, P.Typ.IsWide and not P.Boxed);
      end;
      Invoke(OP_INVOKE_SUPER, MethodRef(S), Regs, Length(Regs));
    end;
    Result := NewItem(ikVoid, nil);
    Exit;
  end;
  S := ChooseOverload(S, ArgsNode, Err);
  if Err <> '' then Error(ArgsNode, Err);
  if (S.Owner <> nil) and not (rfStatic in S.Flags) and (It.SelfReg < 0) and not It.ClassRef then
    Error(ArgsNode, 'Method needs an object');
  if S.ResultType <> nil then Result := NewItem(ikValue, S.ResultType) else Result := NewItem(ikVoid, nil);
  NewObj := It.ClassRef and (rfConstructor in S.Flags);
  if NewObj then
  begin
    Result := NewItem(ikValue, It.Typ);
    if It.Typ.Abstract and not It.Typ.IsJava then ;   // an abstract class's instance: Delphi warns, the JVM refuses
  end;
  if not Emit then Exit;
  Args := ArgList(ArgsNode);
  try
    SetLength(Regs, 0);
    SetLength(Boxes, S.ParamCount);
    SetLength(BoxLocs, S.ParamCount);
    Obj := -1;
    if NewObj then
    begin
      Obj := Alloc(It.Typ);
      if It.ClassReg >= 0 then
      begin
        { the class a reference holds: its instance by its own <init>, the constructor called virtually below }
        Invoke(OP_INVOKE_VIRTUAL, 'Ljava/lang/Class;->newInstance()Ljava/lang/Object;', [It.ClassReg], 1);
        MoveResult(Obj, C.TNil);
        Code.I21c(OP_CHECK_CAST, Obj, drType, It.Typ.Desc);
        AddReg(Obj, False);
      end
      else
      begin
      Code.I21c(OP_NEW_INSTANCE, Obj, drType, It.Typ.Desc);
      if not (It.Typ.IsJava or It.Typ.JavaRoot) then
      begin
        Invoke(OP_INVOKE_DIRECT, It.Typ.Desc + '-><init>()V', [Obj], 1);
        AddReg(Obj, False);
      end
      else
        AddReg(Obj, False);
      end;
    end
    else if (S.Owner <> nil) and not (rfStatic in S.Flags) then
      AddReg(It.SelfReg, False);
    { a nested routine: the frame of the routine it is declared in }
    if S.FrameParam then AddReg(FrameOf(S.Outer, ArgsNode), False);
    { the arguments in Delphi 7's order (ArgOrder) }
    SetLength(ArgRegs, S.ParamCount);
    SetLength(Order, S.ParamCount);
    ArgOrder(Args, S, Order);
    for K := 0 to S.ParamCount - 1 do
    begin
      I := Order[K];
      P := S.Param(I);
      Boxes[I] := -1;
      if I < Args.Count then
        NArg := Integer(Args[I])
      else
        NArg := P.Default;
      if P.Boxed or P.Untyped then
        ArgRegs[I] := VarArgBox(NArg, P, Boxes[I], BoxLocs[I])
      else
      begin
        if I < Args.Count then V := Load(Convert(Expr(NArg, P.Typ), P.Typ, NArg, False), NArg)
        else V := DefaultArg(P);
        ArgRegs[I] := V.Reg;
      end;
    end;
    for I := 0 to S.ParamCount - 1 do AddReg(ArgRegs[I], not (S.Param(I).Boxed or S.Param(I).Untyped) and
      S.Param(I).Typ.IsWide);
    { the call }
    Skip := False;
    if NewObj and (It.Typ.IsJava or It.Typ.JavaRoot) then
    begin
      Op := OP_INVOKE_DIRECT;
      Ref := It.Typ.Desc + '-><init>' + S.Proto;
    end
    else if (S.Owner = nil) or (rfStatic in S.Flags) then
    begin
      Op := OP_INVOKE_STATIC;
      Ref := MethodRef(S);
    end
    else if It.Super then
    begin
      if S.JavaName = '<init>' then Op := OP_INVOKE_DIRECT else Op := OP_INVOKE_SUPER;
      Ref := MethodRef(S);
      { a Java constructor calls its direct ancestor's, which forwards to the one it inherits from when it has none }
      if (S.JavaName = '<init>') and (SelfType <> nil) and (SelfType.Parent <> nil) then
        Ref := SelfType.Parent.Desc + '-><init>' + S.Proto;
    end
    else if S.Owner.Kind = dtInterface then
    begin
      Op := OP_INVOKE_INTERFACE;
      Ref := MethodRef(S);
    end
    else
    begin
      Op := OP_INVOKE_VIRTUAL;
      Ref := MethodRef(S);
      { Free on nil does nothing }
      Skip := SameText(S.Name, 'Free') and (S.Owner = C.TObj);
    end;
    SkipL := -1;
    if Skip then
    begin
      SkipL := Code.NewLabel;
      Code.I21t(OP_IF_EQZ, Regs[0], SkipL);
    end;
    Invoke(Op, Ref, Regs, Length(Regs));
    { a Pascal object made: its AfterConstruction, as Delphi calls it after the outermost constructor }
    if NewObj and not (It.Typ.IsJava or It.Typ.JavaRoot) then
      Invoke(OP_INVOKE_VIRTUAL, C.TObj.Desc + '->AfterConstruction()V', [Obj], 1);
    if NewObj then
      Result.Reg := Obj
    else if S.ResultType <> nil then
    begin
      Result.Reg := Alloc(S.ResultType);
      MoveResult(Result.Reg, S.ResultType);
    end;
    if Skip then Code.Mark(SkipL);
    { System's file routines: InOutRes checked under $I+ }
    if SameText(S.UnitName, 'System') and (Pos(',' + LowerCase(S.Name) + ',',
      ',reset,rewrite,append,closefile,close,flush,erase,rename,truncate,seek,filepos,filesize,eof,eoln,') > 0) then
      IOCheck;
    { var parameters written back }
    for I := 0 to S.ParamCount - 1 do
      if Boxes[I] >= 0 then VarArgBack(Boxes[I], BoxLocs[I], S.Param(I), ArgsNode);
  finally
    Args.Free;
  end;
end;

{ ---- the compiler's routines -------------------------------------------------------------------------------------- }

{ a value of type T that starts as an object of its own (InitValue makes it): a string, a static array, a record, a
  file, a large set - a variable, a field, New's element }
function NeedsInit(T: TDType): Boolean;
begin
  Result := (T.Kind in [dtString, dtArray, dtRecord, dtFile]) or T.IsBigSet;
end;

function TGen.Intrinsic(Sym: TDSym; ArgsNode, N: Integer; AsStatement: Boolean): TItem;
var
  Dry: TDryState;
  Args: TList;
  A, B, V: TItem;
  I, R, Z: Integer;
  L1, L2: TDexLabel;
  Ty: TDType;
  S: string;

  function Arg(I: Integer): Integer;
  begin
    if I >= Args.Count then Error(ArgsNode, 'Not enough actual parameters');
    Result := Integer(Args[I]);
  end;

  procedure NeedArgs(Lo, Hi: Integer);
  begin
    if Args.Count < Lo then Error(ArgsNode, 'Not enough actual parameters');
    if Args.Count > Hi then Error(ArgsNode, 'Too many actual parameters');
  end;

begin
  Result := NewItem(ikVoid, nil);
  { AllocMem's block: the type the call is wanted as }
  Ty := CallWant;
  CallWant := nil;
  Args := ArgList(ArgsNode);
  try
    case Sym.Intrinsic of
      inExit:
        begin
          NeedArgs(0, 1);
          if Args.Count = 1 then
          begin
            if ResultReg < 0 then Error(ArgsNode, 'Too many actual parameters');
            A := Convert(Expr(Arg(0), Routine.ResultType), Routine.ResultType, Arg(0), False);
            if Emit then
            begin
              A := Load(A, Arg(0));
              Move(ResultReg, A.Reg, Routine.ResultType);
            end;
          end;
          if Emit then JumpOut(ExitL, 0);
        end;
      inBreak, inContinue:
        begin
          if Length(Loops) = 0 then Error(N, 'BREAK or CONTINUE outside of loop');
          if Emit then
            if Sym.Intrinsic = inBreak then JumpOut(Loops[High(Loops)].BreakL, Loops[High(Loops)].TryDepth)
            else JumpOut(Loops[High(Loops)].ContinueL, Loops[High(Loops)].TryDepth);
        end;
      inInc, inDec:
        begin
          NeedArgs(1, 2);
          A := Expr(Arg(0), nil);
          if (A.Kind = ikLoc) and (A.Typ.Kind = dtPointer) then
          begin
            { a typed pointer: on or back by elements }
            if Args.Count = 2 then B := Convert(Expr(Arg(1), C.TInt), C.TInt, Arg(1), False);
            if Emit then
            begin
              if Args.Count = 2 then B := Load(B, Arg(1))
              else
              begin
                B := NewItem(ikValue, C.TInt);
                B.Reg := Alloc(C.TInt);
                LoadInt(B.Reg, 1, False);
              end;
              V := NewItem(ikValue, A.Typ);
              V.Reg := PtrMove(Load(A, Arg(0)).Reg, B.Reg, Sym.Intrinsic = inDec);
              Store(A, V, Arg(0));
            end;
          end
          else
          begin
          if (A.Kind <> ikLoc) or not A.Typ.IsOrdinal then Error(Arg(0), 'Variable required');
          if Emit then
          begin
            V := Load(A, Arg(0));
            if Args.Count = 2 then B := Load(Convert(Expr(Arg(1), A.Typ), A.Typ, Arg(1), False), Arg(1))
            else
            begin
              B := NewItem(ikValue, A.Typ);
              B.Reg := Alloc(A.Typ);
              LoadInt(B.Reg, 1, A.Typ.IsWide);
            end;
            R := Alloc(A.Typ);
            if A.Typ.IsWide then
            begin
              if Sym.Intrinsic = inInc then Code.I23x(OP_ADD_LONG, R, V.Reg, B.Reg) else Code.I23x(OP_SUB_LONG, R, V.Reg, B.Reg);
            end
            else if Sym.Intrinsic = inInc then Code.I23x(OP_ADD_INT, R, V.Reg, B.Reg)
            else Code.I23x(OP_SUB_INT, R, V.Reg, B.Reg);
            V := NewItem(ikValue, A.Typ);
            V.Reg := R;
            Store(A, V, Arg(0));
          end;
          end;
        end;
      inOrd:
        begin
          NeedArgs(1, 1);
          A := Expr(Arg(0), nil);
          if not A.Typ.IsOrdinal then Error(Arg(0), 'Ordinal type required');
          if A.Typ.Kind = dtInt64 then Ty := C.TInt64 else Ty := C.TInt;
          if A.IsConst then
          begin
            Result := A;
            Result.Typ := Ty;
            Result.Value.Typ := Ty;
            Exit;
          end;
          Result := NewItem(ikValue, Ty);
          if Emit then Result.Reg := Load(A, Arg(0)).Reg;
        end;
      inChr:
        begin
          NeedArgs(1, 1);
          A := Convert(Expr(Arg(0), C.TInt), C.TInt, Arg(0), False);
          if A.IsConst then
          begin
            Result := A;
            Result.Typ := C.TChar;
            Result.Value.Typ := C.TChar;
            Exit;
          end;
          Result := NewItem(ikValue, C.TChar);
          if Emit then
          begin
            A := Load(A, Arg(0));
            Result.Reg := Alloc(C.TChar);
            Code.I12x(OP_INT_TO_CHAR, 0, Scratch(A.Reg, C.TInt, 0));
            Move(Result.Reg, 0, C.TChar);
          end;
        end;
      inLength:
        begin
          NeedArgs(1, 1);
          A := Expr(Arg(0), nil);
          Result := NewItem(ikValue, C.TInt);
          if A.IsConst and (A.Typ.Kind in [dtString, dtChar]) then
          begin
            Result := A;
            Result.Typ := C.TInt;
            Result.Value.Typ := C.TInt;
            if A.Typ.Kind = dtChar then Result.Value.I := 1 else Result.Value.I := Length(UTF8Decode(A.Value.S));
            Exit;
          end;
          if A.Typ.Kind = dtArray then
          begin
            FillChar(Result.Value, SizeOf(Result.Value), 0);
            Result.Value.Typ := C.TInt;
            Result.Value.I := A.Typ.High - A.Typ.Low + 1;
            Result.IsConst := True;
            Exit;
          end;
          if not Emit then Exit;
          A := Load(A, Arg(0));
          Result.Reg := Alloc(C.TInt);
          if A.Typ.Kind = dtString then
            SystemCall('StrLen', '(Ljava/lang/String;)I', [A.Reg], 1, C.TInt, Result.Reg)
          else if A.Typ.Kind in [dtDynArray, dtOpenArray] then
          begin
            { a nil array has no elements }
            L1 := Code.NewLabel;
            LoadInt(Result.Reg, 0, False);
            Code.I21t(OP_IF_EQZ, A.Reg, L1);
            Code.I12x(OP_ARRAY_LENGTH, 0, Scratch(A.Reg, A.Typ, 1));
            Move(Result.Reg, 0, C.TInt);
            Code.Mark(L1);
          end
          else
            Error(Arg(0), 'Incompatible types');
        end;
      inSetLength:
        begin
          NeedArgs(2, 2);
          A := Expr(Arg(0), nil);
          if A.Kind <> ikLoc then Error(Arg(0), 'Variable required');
          B := Convert(Expr(Arg(1), C.TInt), C.TInt, Arg(1), False);
          if not Emit then Exit;
          B := Load(B, Arg(1));
          V := Load(A, Arg(0));
          R := Alloc(A.Typ);
          if A.Typ.Kind = dtString then
            SystemCall('StrSetLength', '(Ljava/lang/String;I)Ljava/lang/String;', [V.Reg, B.Reg], 2, C.TStr, R)
          else if A.Typ.Kind = dtDynArray then
          begin
            L1 := Code.NewLabel;
            L2 := Code.NewLabel;
            Code.I21t(OP_IF_EQZ, V.Reg, L1);
            S := A.Typ.Desc;
            if S[2] in ['L', '['] then
            begin
              Invoke(OP_INVOKE_STATIC, 'Ljava/util/Arrays;->copyOf([Ljava/lang/Object;I)[Ljava/lang/Object;',
                [V.Reg, B.Reg], 2);
              MoveResult(R, A.Typ);
              Code.I21c(OP_CHECK_CAST, R, drType, S);
              { the elements added - records, strings, static arrays - their first values, as Delphi's zeroed ones }
              if NeedsInit(A.Typ.Elem) then InitElems(R, ArrayLen(V.Reg), B.Reg, A.Typ.Elem);
            end
            else
            begin
              if S = '[J' then S := '[J' else if (S = '[I') or (S = '[Z') or (S = '[C') or (S = '[D') or (S = '[F') or
                (S = '[B') or (S = '[S') then ;
              Invoke(OP_INVOKE_STATIC, 'Ljava/util/Arrays;->copyOf(' + S + 'I)' + S, [V.Reg, B.Reg], 2);
              MoveResult(R, A.Typ);
            end;
            Code.Goto_(L2);
            Code.Mark(L1);
            NewElems(R, B.Reg, A.Typ.Desc, A.Typ.Elem);
            Code.Mark(L2);
          end
          else
            Error(Arg(0), 'Incompatible types');
          V := NewItem(ikValue, A.Typ);
          V.Reg := R;
          Store(A, V, Arg(0));
        end;
      inHigh, inLow:
        begin
          NeedArgs(1, 1);
          A := Expr(Arg(0), nil);
          FillChar(Result, SizeOf(Result), 0);
          Result := NewItem(ikValue, C.TInt);
          if (A.Typ.Kind = dtArray) or ((A.Kind = ikType) and A.Typ.IsOrdinal) then
          begin
            Result.IsConst := True;
            Result.Value.Typ := C.TInt;
            if A.Typ.Kind = dtArray then Ty := C.TInt else Ty := A.Typ;
            Result.Typ := Ty;
            Result.Value.Typ := Ty;
            if Sym.Intrinsic = inHigh then Result.Value.I := A.Typ.High else Result.Value.I := A.Typ.Low;
            Exit;
          end;
          if A.Typ.Kind in [dtDynArray, dtOpenArray, dtString] then
          begin
            if Sym.Intrinsic = inLow then
            begin
              Result.IsConst := True;
              Result.Value.Typ := C.TInt;
              if A.Typ.Kind = dtString then Result.Value.I := 1 else Result.Value.I := 0;
              Exit;
            end;
            { High: Length - 1 }
            V := Intrinsic(TDSym(C.FBuiltin.FindHere('Length')), ArgsNode, N, False);
            Result := V;
            if Emit then Code.I22b(OP_ADD_INT_LIT8, V.Reg, V.Reg, -1 + Ord(A.Typ.Kind = dtString));
            Exit;
          end;
          Error(Arg(0), 'Ordinal type required');
        end;
      inAssigned:
        begin
          NeedArgs(1, 1);
          A := Expr(Arg(0), nil);
          if not A.Typ.IsObject then Error(Arg(0), 'Incompatible types');
          Result := NewItem(ikValue, C.TBool);
          if not Emit then Exit;
          A := Load(A, Arg(0));
          Result.Reg := Alloc(C.TBool);
          L1 := Code.NewLabel;
          LoadInt(Result.Reg, 0, False);
          Code.I21t(OP_IF_EQZ, A.Reg, L1);
          LoadInt(Result.Reg, 1, False);
          Code.Mark(L1);
        end;
      inWriteln, inWrite:
        begin
          if not Emit then
          begin
            for I := 0 to Args.Count - 1 do ExprType(Arg(I));
            Exit;
          end;
          { Write(F, ...): to the file }
          if (Args.Count > 0) and (ExprType(Arg(0)).Kind = dtFile) then
          begin
            FileWrite(Load(Expr(Arg(0), nil), Arg(0)), Args, Sym.Intrinsic = inWriteln);
            Exit;
          end;
          V := ArgsText(Args, 0);
          if Sym.Intrinsic = inWriteln then SystemCall('Writeln', '(Ljava/lang/String;)V', [V.Reg], 1, nil)
          else SystemCall('Write', '(Ljava/lang/String;)V', [V.Reg], 1, nil);
        end;
      inRead, inReadln:
        begin
          { Read(F, ...) from the file; from Input (no console on Android: at its end) nothing }
          Result := NewItem(ikVoid, nil);
          if (Args.Count > 0) and (ExprType(Arg(0)).Kind = dtFile) then
            FileRead(Load(Expr(Arg(0), nil), Arg(0)), Args, Sym.Intrinsic = inReadln);
        end;
      inBlockRead, inBlockWrite:
        begin
          NeedArgs(3, 4);
          Result := NewItem(ikVoid, nil);
          BlockIO(Args, Sym.Intrinsic = inBlockRead);
        end;
      inGetMem, inReallocMem:
        begin
          { the pointer's block: an array of its pointee }
          NeedArgs(2, 2);
          A := Expr(Arg(0), nil);
          if (A.Kind <> ikLoc) or not (A.Typ.Kind in [dtPointer, dtNil]) then Error(Arg(0), 'Variable required');
          B := Convert(Expr(Arg(1), C.TInt), C.TInt, Arg(1), False);
          if Emit then
          begin
            V := NewItem(ikValue, A.Typ);
            if Sym.Intrinsic = inReallocMem then R := Load(A, Arg(0)).Reg else R := -1;
            V.Reg := MemBlock(A.Typ, Load(B, Arg(1)).Reg, R);
            Store(A, V, Arg(0));
          end;
        end;
      inAllocMem:
        begin
          { a block for the pointer it is assigned to (an untyped Pointer: bytes); Java's arrays start zeroed }
          if (Ty <> nil) and (Ty.Kind = dtPointer) then Result := NewItem(ikValue, Ty) else Result := NewItem(ikValue, C.TNil);
          NeedArgs(1, 1);
          B := Convert(Expr(Arg(0), C.TInt), C.TInt, Arg(0), False);
          if Emit then Result.Reg := MemBlock(Result.Typ, Load(B, Arg(0)).Reg, -1);
          Result.Typ := C.TNil;
        end;
      inFreeMem:
        begin
          { the garbage collector frees it }
          NeedArgs(1, 2);
          A := Expr(Arg(0), nil);
          if Args.Count = 2 then Convert(Expr(Arg(1), C.TInt), C.TInt, Arg(1), False);
        end;
      inFillChar:
        begin
          NeedArgs(3, 3);
          A := Expr(Arg(0), nil);
          if A.Kind <> ikLoc then Error(Arg(0), 'Variable required');
          B := Convert(Expr(Arg(1), C.TInt), C.TInt, Arg(1), False);
          V := Convert(Expr(Arg(2), nil), C.TInt, Arg(2), True);
          if Emit then FillMem(A, Load(B, Arg(1)).Reg, Load(V, Arg(2)).Reg, Arg(0));
        end;
      inMove:
        begin
          NeedArgs(3, 3);
          A := Expr(Arg(0), nil);
          V := Expr(Arg(1), nil);
          if V.Kind <> ikLoc then Error(Arg(1), 'Variable required');
          B := Convert(Expr(Arg(2), C.TInt), C.TInt, Arg(2), False);
          if Emit then MoveMem(A, V, Load(B, Arg(2)).Reg, Arg(1));
        end;
      inTrunc, inRound:
        begin
          NeedArgs(1, 1);
          A := Convert(Expr(Arg(0), C.TDouble), C.TDouble, Arg(0), False);
          Result := NewItem(ikValue, C.TInt64);
          if not Emit then Exit;
          A := Load(A, Arg(0));
          Result.Reg := Alloc(C.TInt64);
          if Sym.Intrinsic = inTrunc then
          begin
            Code.I12x(OP_DOUBLE_TO_LONG, 0, Scratch(A.Reg, C.TDouble, 1));
            Move(Result.Reg, 0, C.TInt64);
          end
          else
          begin
            Invoke(OP_INVOKE_STATIC, 'Ljava/lang/Math;->rint(D)D', [A.Reg, A.Reg + 1], 2);
            MoveResult(Result.Reg, C.TDouble);
            Code.I12x(OP_DOUBLE_TO_LONG, 0, Scratch(Result.Reg, C.TDouble, 1));
            Move(Result.Reg, 0, C.TInt64);
          end;
        end;
      inAbs:
        begin
          NeedArgs(1, 1);
          A := Expr(Arg(0), nil);
          if not (A.Typ.Kind in [dtInt, dtInt64, dtFloat]) then Error(Arg(0), 'Incompatible types');
          Ty := A.Typ;
          if Ty.Kind = dtInt then Ty := C.TInt;
          if Ty.Kind = dtFloat then Ty := C.TDouble;
          A := Convert(A, Ty, Arg(0), False);
          Result := NewItem(ikValue, Ty);
          if not Emit then Exit;
          A := Load(A, Arg(0));
          Result.Reg := Alloc(Ty);
          if Ty.IsWide then Invoke(OP_INVOKE_STATIC, 'Ljava/lang/Math;->abs(' + Ty.Desc + ')' + Ty.Desc, [A.Reg, A.Reg + 1], 2)
          else Invoke(OP_INVOKE_STATIC, 'Ljava/lang/Math;->abs(I)I', [A.Reg], 1);
          MoveResult(Result.Reg, Ty);
        end;
      inOdd:
        begin
          NeedArgs(1, 1);
          A := Convert(Expr(Arg(0), C.TInt), C.TInt, Arg(0), False);
          Result := NewItem(ikValue, C.TBool);
          if not Emit then Exit;
          A := Load(A, Arg(0));
          Result.Reg := Alloc(C.TBool);
          Code.I22b(OP_AND_INT_LIT8, Result.Reg, A.Reg, 1);
        end;
      inSucc, inPred:
        begin
          NeedArgs(1, 1);
          A := Expr(Arg(0), nil);
          if not A.Typ.IsOrdinal or (A.Typ.Kind = dtInt64) then Error(Arg(0), 'Ordinal type required');
          if A.IsConst then
          begin
            Result := A;
            if Sym.Intrinsic = inSucc then Inc(Result.Value.I) else Dec(Result.Value.I);
            Exit;
          end;
          Result := NewItem(ikValue, A.Typ);
          if not Emit then Exit;
          A := Load(A, Arg(0));
          Result.Reg := Alloc(A.Typ);
          if Sym.Intrinsic = inSucc then Code.I22b(OP_ADD_INT_LIT8, Result.Reg, A.Reg, 1)
          else Code.I22b(OP_ADD_INT_LIT8, Result.Reg, A.Reg, -1);
        end;
      inHalt:
        if Emit then SystemCall('Halt', '()V', [], 0, nil);
      inInclude, inExclude:
        begin
          NeedArgs(2, 2);
          A := Expr(Arg(0), nil);
          if (A.Kind <> ikLoc) or (A.Typ.Kind <> dtSet) then Error(Arg(0), 'Variable required');
          B := Convert(Expr(Arg(1), A.Typ.Elem), A.Typ.Elem, Arg(1), False);
          if not Emit then Exit;
          V := Load(A, Arg(0));
          B := Load(Convert(B, C.TInt, Arg(1), True), Arg(1));
          { a large set changes in place: the variable holds its own BitSet }
          if A.Typ.IsBigSet then
          begin
            if Sym.Intrinsic = inInclude then
              SystemCall('SetAdd', '(Ljava/util/BitSet;II)V', [V.Reg, B.Reg, B.Reg], 3, nil)
            else
              SystemCall('SetExclude', '(Ljava/util/BitSet;I)V', [V.Reg, B.Reg], 2, nil);
            Exit;
          end;
          R := Alloc(A.Typ);
          LoadInt(R, 1, True);
          Code.I23x(OP_SHL_LONG, R, R, B.Reg);
          if Sym.Intrinsic = inExclude then
          begin
            Z := Alloc(A.Typ);
            LoadInt(Z, -1, True);
            Code.I23x(OP_XOR_LONG, R, R, Z);
            Code.I23x(OP_AND_LONG, R, V.Reg, R);
          end
          else
            Code.I23x(OP_OR_LONG, R, V.Reg, R);
          V := NewItem(ikValue, A.Typ);
          V.Reg := R;
          Store(A, V, Arg(0));
        end;
      inNew:
        begin
          { New(P): an array of one element, its pointee's initial value, and a TPtr to it - New(P, Init(...)) then the
            object's constructor; New(PFoo, Init(...)) the pointer as the result; Dispose(P): the memory is the
            garbage collector's, Dispose(P, Done) the object's destructor first }
          NeedArgs(1, 2);
          A := Expr(Arg(0), nil);
          if A.Kind = ikType then
          begin
            if A.Typ.Kind <> dtPointer then Error(Arg(0), 'Pointer type required');
            Result := NewItem(ikValue, A.Typ);
            if not Emit then Exit;
            Result.Reg := Alloc(A.Typ);
            A := Result;
            A.Kind := ikLoc;
            A.Loc := lkReg;
          end
          else
          begin
            if (A.Kind <> ikLoc) or (A.Typ.Kind <> dtPointer) then Error(Arg(0), 'Pointer variable expected');
            Result := NewItem(ikVoid, nil);
          end;
          Ty := Pointee(A.Typ, Arg(0));
          if not Emit then Exit;
          R := Alloc(C.TInt);
          LoadInt(R, 1, False);
          Z := Alloc(C.TNil);
          Code.I22c(OP_NEW_ARRAY, Dest4(Z, 1), Scratch(R, C.TInt, 0), drType, '[' + ElemDesc(Ty));
          if Z > 15 then Move(Z, 2, C.TNil);
          LoadInt(R, 0, False);
          if NeedsInit(Ty) then
          begin
            V := NewItem(ikValue, Ty);
            V.Reg := Alloc(Ty);
            InitValue(V.Reg, Ty);
            Code.I23x(OP_APUT_OBJECT, V.Reg, Z, R);
          end;
          V := NewItem(ikValue, A.Typ);
          V.Reg := SizedPtr(Z, R, Ty, A.Typ);
          Store(A, V, Arg(0));
          if Args.Count = 2 then CallOnPointee(V, Arg(1));
        end;
      inDispose:
        begin
          NeedArgs(1, 2);
          A := Expr(Arg(0), nil);
          if A.Typ.Kind <> dtPointer then Error(Arg(0), 'Pointer type required');
          Result := NewItem(ikVoid, nil);
          if (Args.Count = 2) and Emit then CallOnPointee(A, Arg(1));
        end;
      inTypeOf:
        begin
          { an object type's or class's identity: Java's class of the object, or of the type named }
          NeedArgs(1, 1);
          A := Expr(Arg(0), nil);
          if (A.Typ = nil) or not (A.Typ.ObjectType or (A.Typ.Kind = dtClass)) then
            Error(Arg(0), 'Object type required');
          Result := NewItem(ikValue, C.TNil);
          if not Emit then Exit;
          Result.Reg := Alloc(C.TNil);
          if A.Kind = ikType then
            Code.I21c(OP_CONST_CLASS, Result.Reg, drType, A.Typ.Desc)
          else
          begin
            Invoke(OP_INVOKE_VIRTUAL, 'Ljava/lang/Object;->getClass()Ljava/lang/Class;', [Load(A, Arg(0)).Reg], 1);
            MoveResult(Result.Reg, C.TNil);
          end;
        end;
      inSizeOf:
        begin
          { Delphi 7's size of the type or of the expression's type - a constant, the expression never evaluated;
            Extended, WideChar and the like share the compiler's Double and Char, so a type named gives its own }
          NeedArgs(1, 1);
          BeginDry(Dry);
          try
            A := Expr(Arg(0), nil);
          finally
            EndDry(Dry);
          end;
          Result := NewItem(ikValue, C.TInt);
          Result.IsConst := True;
          Result.Value.Typ := C.TInt;
          Result.Value.I := DelphiSize(A.Typ);
          if (A.Kind = ikType) and (NodeKind(Arg(0)) in [pnExpr, pnDesig]) then
          begin
            S := TokStr(T.Nodes[Arg(0)].First);
            if SameText(S, 'Extended') then Result.Value.I := 10
            else if SameText(S, 'WideChar') or SameText(S, 'WordBool') then Result.Value.I := 2
            else if SameText(S, 'LongBool') then Result.Value.I := 4
            else if SameText(S, 'Variant') or SameText(S, 'OleVariant') then Result.Value.I := 16;
          end;
        end;
    end;
  finally
    Args.Free;
  end;
end;

{ ---- values ----------------------------------------------------------------------------------------------------- }

function TGen.Load(const It: TItem; N: Integer): TItem;
var
  R, Z, Words: Integer;
  Getter, Tmp: TItem;
  S: TDSym;
  Regs: TIntArray;
begin
  Result := It;
  Result.Kind := ikValue;
  if It.Kind = ikRoutine then
  begin
    Tmp := It;
    Result := CallItem(Tmp, -1, False);
    if Result.Kind = ikVoid then Error(N, 'Expression expected');
    Exit;
  end;
  if It.Kind = ikType then
  begin
    { a class as a value: its java.lang.Class }
    if not (It.Typ.Kind in [dtClass, dtInterface]) then Error(N, 'Expression expected');
    Result.Typ := C.NewType(dtClassRef, '', 'Ljava/lang/Class;');
    Result.Typ.Elem := It.Typ;
    if not Emit then Exit;
    Result.Reg := Alloc(Result.Typ);
    Code.I21c(OP_CONST_CLASS, Result.Reg, drType, It.Typ.Desc);
    Exit;
  end;
  if It.Kind in [ikVoid, ikUnit] then Error(N, 'Expression expected');
  if not Emit then Exit;
  if It.IsConst then
  begin
    Result.Reg := Alloc(It.Typ);
    LoadConst(Result.Reg, It.Typ, It.Value);
    Result.IsConst := False;
    Exit;
  end;
  if It.Kind = ikValue then Exit;
  case It.Loc of
    lkReg:
      Result.Reg := It.Reg;
    lkStatic:
      begin
        Result.Reg := Alloc(It.Typ);
        Code.I21c(ElemOp(It.Typ.Desc, OP_SGET), Result.Reg, drField, It.FieldRef);
      end;
    lkField:
      begin
        R := Alloc(It.Typ);
        Code.I22c(ElemOp(It.Typ.Desc, OP_IGET), Dest4(R, 1), Scratch(It.ObjReg, nil, 0), drField,
          It.FieldRef);
        if R > 15 then Move(R, 2, It.Typ);
        Result.Reg := R;
      end;
    lkArray:
      begin
        Result.Reg := Alloc(It.Typ);
        Code.I23x(ElemOp(ElemDesc(It.Typ), OP_AGET), Result.Reg, It.ObjReg, It.IdxReg);
        { a Byte from Java's signed byte }
        if (ElemDesc(It.Typ) = 'B') and It.Typ.Unsigned then
        begin
          Code.I22s(OP_AND_INT_LIT16, Dest4(Result.Reg, 1), Scratch(Result.Reg, C.TInt, 0), 255);
          if Result.Reg > 15 then Move(Result.Reg, 2, C.TInt);
        end;
      end;
    lkBox:
      begin
        { a box is an array of one element: its element 0 }
        Z := Alloc(C.TInt);
        LoadInt(Z, 0, False);
        Tmp := It;
        Tmp.Loc := lkArray;
        Tmp.ObjReg := It.Reg;
        Tmp.IdxReg := Z;
        Result := Load(Tmp, N);
      end;
    lkProp:
      begin
        S := It.Sym.ReadSym;
        if S = nil then Error(N, 'Cannot read a write-only property');
        if S.Kind = dsField then
          Result := Load(FieldItem(S, It.ObjReg), N)
        else
        begin
          Regs := PropCallRegs(It, Words);
          Invoke(PropInvoke(S), MethodRef(S), Regs, Words);
          Result.Reg := Alloc(It.Typ);
          MoveResult(Result.Reg, It.Typ);
        end;
      end;
    lkStrChar:
      begin
        Getter := Load(It.StrLoc^, N);
        Result.Reg := SystemCall('StrChar', '(Ljava/lang/String;I)C', [Getter.Reg, It.IdxReg], 2, C.TChar);
      end;
    lkBytes:
      begin
        { read out of the record's bytes; a record or an array into an object of its own }
        Tmp := NewItem(ikLoc, It.Typ);
        Tmp.Loc := lkReg;
        Tmp.Reg := Alloc(It.Typ);
        if It.Typ.Kind in [dtRecord, dtArray] then InitValue(Tmp.Reg, It.Typ);
        GetValue(It.ObjReg, It.IdxReg, Tmp, It.Typ, N);
        Result.Reg := Tmp.Reg;
      end;
  end;
  if It.Recast then Code.I21c(OP_CHECK_CAST, Result.Reg, drType, It.Typ.Desc);
end;

procedure TGen.Store(const Dst: TItem; const Val: TItem; N: Integer);
var
  V, Str: TItem;
  Z, K, Words: Integer;
  S: TDSym;
  Tmp: TItem;
  Regs: TIntArray;
begin
  if Dst.Kind <> ikLoc then Error(N, 'Left side cannot be assigned to');
  V := Convert(Val, Dst.Typ, N, False);
  if not Emit then Exit;
  V := Load(V, N);
  if Dst.Typ.Kind = dtRecord then
  begin
    { a record is a value: the copy is stored }
    Z := Alloc(Dst.Typ);
    Move(Z, V.Reg, Dst.Typ);
    CopyRecord(Z, Dst.Typ);
    V.Reg := Z;
  end
  else if Dst.Typ.IsBigSet then
    V.Reg := SystemCall('SetCopy', '(Ljava/util/BitSet;)Ljava/util/BitSet;', [Load(BigSet(V, Dst.Typ, N), N).Reg], 1, Dst.Typ)
  else if Dst.Typ.Kind = dtVariant then
    { a variant array is a value: copied }
    V.Reg := SystemCall('VarCopy', '(Ljava/lang/Object;)Ljava/lang/Object;', [V.Reg], 1, Dst.Typ)
  else if Dst.Typ.Kind = dtArray then
  begin
    Z := Alloc(Dst.Typ);
    Invoke(OP_INVOKE_VIRTUAL, Dst.Typ.Desc + '->clone()Ljava/lang/Object;', [V.Reg], 1);
    MoveResult(Z, Dst.Typ);
    Code.I21c(OP_CHECK_CAST, Z, drType, Dst.Typ.Desc);
    V.Reg := Z;
  end;
  case Dst.Loc of
    lkReg: Move(Dst.Reg, V.Reg, Dst.Typ);
    lkStatic: Code.I21c(ElemOp(Dst.Typ.Desc, OP_SPUT), V.Reg, drField, Dst.FieldRef);
    lkField:
      Code.I22c(ElemOp(Dst.Typ.Desc, OP_IPUT), Scratch(V.Reg, Dst.Typ, 1), Scratch(Dst.ObjReg, nil, 0), drField,
        Dst.FieldRef);
    lkArray: Code.I23x(ElemOp(ElemDesc(Dst.Typ), OP_APUT), V.Reg, Dst.ObjReg, Dst.IdxReg);
    lkBytes: PutValue(Dst.ObjReg, Dst.IdxReg, V, Dst.Typ, N);
    lkBox:
      begin
        Z := Alloc(C.TInt);
        LoadInt(Z, 0, False);
        Code.I23x(ElemOp(ElemDesc(Dst.Typ), OP_APUT), V.Reg, Dst.Reg, Z);
      end;
    lkProp:
      begin
        S := Dst.Sym.WriteSym;
        if S = nil then Error(N, 'Cannot assign to a read-only property');
        if S.Kind = dsField then
          Store(FieldItem(S, Dst.ObjReg), V, N)
        else
        begin
          Regs := PropCallRegs(Dst, Words);
          K := Length(Regs);
          if Dst.Typ.IsWide then
          begin
            SetLength(Regs, K + 2);
            Regs[K] := V.Reg;
            Regs[K + 1] := V.Reg + 1;
          end
          else
          begin
            SetLength(Regs, K + 1);
            Regs[K] := V.Reg;
          end;
          Invoke(PropInvoke(S), MethodRef(S), Regs, Length(Regs));
        end;
      end;
    lkStrChar:
      begin
        Str := Load(Dst.StrLoc^, N);
        Tmp := NewItem(ikValue, C.TStr);
        Tmp.Reg := SystemCall('StrSetChar', '(Ljava/lang/String;IC)Ljava/lang/String;', [Str.Reg, Dst.IdxReg, V.Reg], 3,
          C.TStr);
        Store(Dst.StrLoc^, Tmp, N);
      end;
  end;
  { a place in a view's element: the element given back to the memory under it }
  ViewSync(Dst.PtrReg, Dst.PtrIdx, True);
end;

function TGen.Convert(const It: TItem; Typ: TDType; N: Integer; Explicit: Boolean): TItem;
var
  F: TDType;
  V: TItem;
  Op, Mask, Z: Integer;

  procedure Fail;
  begin
    Error(N, Format('Incompatible types: ''%s'' and ''%s''', [Typ.DisplayName, F.DisplayName]));
  end;

  procedure Unary(Opcode: Integer);
  begin
    Result := NewItem(ikValue, Typ);
    if not Emit then Exit;
    V := It;
    V := Load(V, N);
    Result.Reg := Alloc(Typ);
    Code.I12x(Opcode, 0, Scratch(V.Reg, F, 1));
    Move(Result.Reg, 0, Typ);
  end;

begin
  Result := It;
  F := It.Typ;
  if (Typ = nil) or (F = nil) or (F = Typ) then Exit;
  { Variant: a simple value boxed into it, taken out by Delphi 7's conversions; a java.lang.Object as it is (System's
    and Variants' code) }
  if (Typ.Kind = dtVariant) or (F.Kind = dtVariant) then
  begin
    if (Typ.Kind = dtVariant) and VariantScalar(F) then Result := VarBox(It, N)
    else if (F.Kind = dtVariant) and VariantScalar(Typ) then Result := VarUnbox(It, Typ, N)
    else if (Typ.Desc = 'Ljava/lang/Object;') and (F.Desc = 'Ljava/lang/Object;') and (F.Kind <> dtNil) then
      Result.Typ := Typ
    else
      Fail;
    Exit;
  end;
  { an untyped parameter as type Typ: the place it points at (T(Buffer)) }
  if (F = C.TUntyped) and (Typ <> C.TUntyped) and (Typ.Kind <> dtNil) then
  begin
    V := It;
    V.Typ := C.NewType(dtPointer, '', 'Lsystem/TPtr;');
    V.Typ.Elem := Typ;
    { what the caller passed read as Typ's bytes when it holds others (Integer(Buf) of a Byte array's element) }
    if Marshallable(Typ) then V := PtrView(V, V.Typ, N);
    Result := Deref(V, N);
    Exit;
  end;
  { an array of System's from a java.lang.Object (TBytes(P.A)): checked }
  if Explicit and (Typ.Kind = dtDynArray) and (F.Kind = dtClass) and (F.Desc = 'Ljava/lang/Object;') then
  begin
    Result := NewItem(ikValue, Typ);
    if not Emit then Exit;
    V := Load(It, N);
    Result.Reg := Alloc(Typ);
    Move(Result.Reg, V.Reg, Typ);
    Code.I21c(OP_CHECK_CAST, Result.Reg, drType, Typ.Desc);
    Exit;
  end;
  { a distinct type ('type Double') and its base: one representation }
  if (F.Kind = Typ.Kind) and (F.Desc = Typ.Desc) and (F.Bits = Typ.Bits) and
    (F.Kind in [dtInt64, dtFloat, dtBool, dtChar, dtString]) then
  begin
    Result.Typ := Typ;
    if It.IsConst then Result.Value.Typ := Typ;
    Exit;
  end;
  if (It.Kind = ikType) and (Typ.Kind = dtClassRef) and (F.Kind in [dtClass, dtInterface]) then
  begin
    Result := Load(It, N);
    Result.Typ := Typ;
    Exit;
  end;
  { an interface type for a TGUID: its identification, and its Java interface named by it for Supports }
  if (It.Kind = ikType) and (F.Kind = dtInterface) and (C.TGuid <> nil) and (Typ.Desc = C.TGuid.Desc) then
  begin
    if F.Guid = '' then Error(N, Format('Interface ''%s'' has no interface identification', [F.DisplayName]));
    Result := NewItem(ikValue, Typ);
    if not Emit then Exit;
    V := Load(It, N);
    Z := Alloc(C.TStr);
    Code.I21c(OP_CONST_STRING, Z, drString, F.Guid);
    Result.Reg := SystemCall('IntfGuid', '(Ljava/lang/Class;Ljava/lang/String;)' + Typ.Desc, [V.Reg, Z], 2, Typ);
    Exit;
  end;
  if It.Kind in [ikVoid, ikUnit] then Error(N, 'Expression expected');
  { constants change their type }
  if It.IsConst then
  begin
    case Typ.Kind of
      dtInt, dtInt64, dtChar, dtEnum, dtBool:
        if F.IsOrdinal and (Explicit or (F.Kind in [dtInt, dtInt64]) and (Typ.Kind in [dtInt, dtInt64]) or
          (F.Kind = Typ.Kind)) then
        begin
          Result.Typ := Typ;
          Result.Value.Typ := Typ;
          Exit;
        end;
      dtFloat:
        if F.Kind in [dtInt, dtInt64, dtFloat] then
        begin
          if F.Kind <> dtFloat then Result.Value.F := It.Value.I;
          Result.Typ := Typ;
          Result.Value.Typ := C.TDouble;
          Exit;
        end;
      dtString:
        if F.Kind in [dtChar, dtString] then
        begin
          if F.Kind = dtChar then Result.Value.S := WideCharUtf8(It.Value.I);
          Result.Typ := Typ;
          Result.Value.Typ := C.TStr;
          Exit;
        end
        else if F.Kind = dtNil then
        begin
          Result.Typ := Typ;
          Exit;
        end;
      dtClass, dtInterface, dtDynArray, dtOpenArray, dtClassRef, dtArray:
        if F.Kind = dtNil then
        begin
          Result.Typ := Typ;
          Exit;
        end;
    end;
  end;
  { an object or a pointer as an integer and back - Integer(Obj), TObject(I), Pointer(I): System's handle table
    (Integer(nil) is 0) }
  if Explicit and (Typ.Kind = dtInt) and (F.Kind in [dtClass, dtInterface, dtNil, dtPointer, dtClassRef]) then
  begin
    if It.IsConst then
    begin
      FillChar(Result.Value, SizeOf(Result.Value), 0);
      Result := ConstItem(Result.Value);
      Result.Typ := Typ;
      Result.Value.Typ := Typ;
      Exit;
    end;
    Result := NewItem(ikValue, Typ);
    if not Emit then Exit;
    V := Load(It, N);
    Result.Reg := SystemCall('ToHandle', '(Ljava/lang/Object;)I', [V.Reg], 1, C.TInt);
    Exit;
  end;
  if Explicit and (F.Kind = dtInt) and (Typ.Kind in [dtClass, dtInterface, dtNil, dtPointer, dtClassRef]) then
  begin
    Result := NewItem(ikValue, Typ);
    if not Emit then Exit;
    V := Load(It, N);
    Result.Reg := SystemCall('FromHandle', '(I)Ljava/lang/Object;', [V.Reg], 1, C.TNil);
    if Typ.Desc <> 'Ljava/lang/Object;' then Code.I21c(OP_CHECK_CAST, Result.Reg, drType, Typ.Desc);
    Exit;
  end;
  case Typ.Kind of
    dtInt, dtEnum, dtBool, dtChar:
      begin
        if (F.Kind in [dtInt, dtEnum, dtBool, dtChar]) and ((F.Kind = Typ.Kind) or Explicit or (F.Kind = dtInt) and
          (Typ.Kind = dtInt)) then
        begin
          { a place of another element kind (a Byte of a byte[] as an Integer) is read as its own type first }
          if (It.Kind = ikLoc) and (ElemDesc(F) <> ElemDesc(Typ)) then
            if Emit then Result := Load(It, N) else Result := NewItem(ikValue, F);
          Result.Typ := Typ;
          if (Typ.Kind = dtChar) and (F.Kind <> dtChar) and Emit then
          begin
            Unary(OP_INT_TO_CHAR);
            Exit;
          end;
          Exit;
        end;
        if (F.Kind = dtInt64) and ((Typ.Kind = dtInt) or Explicit) then
        begin
          Unary(OP_LONG_TO_INT);
          Exit;
        end;
        if (F.Kind = dtChar) and (Typ.Kind = dtInt) then Fail;
        Fail;
      end;
    dtInt64:
      if F.Kind in [dtInt, dtChar, dtEnum, dtBool] then
      begin
        if (F.Kind <> dtInt) and not Explicit then Fail;
        Unary(OP_INT_TO_LONG);
        { a Cardinal without its sign }
        if (F.Kind = dtInt) and F.Unsigned and (F.Bits = 32) and Emit then
        begin
          Mask := Alloc(C.TInt64);
          LoadInt(Mask, $FFFFFFFF, True);
          Code.I23x(OP_AND_LONG, Result.Reg, Result.Reg, Mask);
        end;
      end
      else
        Fail;
    dtFloat:
      begin
        if Typ.Bits = 64 then
          case F.Kind of
            dtInt: Op := OP_INT_TO_DOUBLE;
            dtInt64: Op := OP_LONG_TO_DOUBLE;
            dtFloat: Op := OP_FLOAT_TO_DOUBLE;
          else
            Op := -1;
          end
        else
          case F.Kind of
            dtInt: Op := OP_INT_TO_FLOAT;
            dtInt64: Op := OP_LONG_TO_FLOAT;
            dtFloat: Op := OP_DOUBLE_TO_FLOAT;
          else
            Op := -1;
          end;
        if Op < 0 then Fail;
        Unary(Op);
      end;
    dtString:
      begin
        if F.Kind = dtChar then
        begin
          Result := ToStr(It, N);
          Result.Typ := Typ;
        end
        else if IsCharBuffer(F) then
          { a zero-based array of Char: as the PChar of its first character }
          Result := Convert(Convert(It, C.TPChar, N, False), Typ, N, False)
        else if IsPChar(F) then
        begin
          { a PChar's characters up to its #0 }
          Result := NewItem(ikValue, Typ);
          if Emit then
            Result.Reg := SystemCall('PCharToStr', '(Lsystem/TPtr;)Ljava/lang/String;', [Load(It, N).Reg], 1, Typ);
        end
        else if Explicit and (F.Kind in [dtClass, dtInterface]) and (F.Desc <> Typ.Desc) then
        begin
          { string(Obj): the object checked to be a java.lang.String }
          Result := NewItem(ikValue, Typ);
          if Emit then
          begin
            V := Load(It, N);
            Result.Reg := Alloc(Typ);
            Move(Result.Reg, V.Reg, Typ);
            Code.I21c(OP_CHECK_CAST, Result.Reg, drType, Typ.Desc);
          end;
        end
        else if (F.Kind in [dtNil, dtString]) or (F.Desc = Typ.Desc) then
          Result.Typ := Typ
        else
          Fail;
      end;
    dtClass, dtInterface:
      begin
        if (F.Kind = dtNil) and It.IsConst or (F.Kind in [dtClass, dtInterface]) and F.InheritsFrom(Typ) or
          (Typ.Desc = 'Ljava/lang/Object;') and F.IsObject or (F.Desc = Typ.Desc) or
          (F.Kind = dtString) and (Typ.Desc = 'Ljava/lang/CharSequence;') then
        begin
          { a string constant loaded as the string it is: retyped, it would load as a nil object }
          if It.IsConst and (F.Kind = dtString) then
            if Emit then Result := Load(It, N) else Result := NewItem(ikValue, F);
          Result.Typ := Typ;
          Exit;
        end;
        { a class's object as one of a class below it, an untyped Pointer's object: checked }
        if Explicit and (F.Kind in [dtClass, dtInterface, dtString]) or (F.Kind = dtNil) then
        begin
          Result := NewItem(ikValue, Typ);
          if not Emit then Exit;
          V := It;
          V := Load(V, N);
          Result.Reg := Alloc(Typ);
          Move(Result.Reg, V.Reg, Typ);
          Code.I21c(OP_CHECK_CAST, Result.Reg, drType, Typ.Desc);
          Exit;
        end;
        Fail;
      end;
    dtDynArray, dtOpenArray, dtArray:
      if (F.Kind = dtNil) or (F.Kind in [dtDynArray, dtOpenArray, dtArray]) and (F.Elem <> nil) and (Typ.Elem <> nil)
        and (F.Elem.Desc = Typ.Elem.Desc) then
        Result.Typ := Typ
      else
        Fail;
    dtClassRef:
      if F.Kind in [dtNil, dtClassRef] then Result.Typ := Typ else Fail;
    dtSet:
      if (F.Kind = dtSet) and ((F.Elem = nil) or (Typ.Elem = nil) or (F.Elem.Desc = Typ.Elem.Desc)) then
      begin
        { a set of up to 64 elements into a large one: made a BitSet; a large one never fits a long }
        if Typ.IsBigSet and not F.IsBigSet then Result := BigSet(It, Typ, N)
        else if F.IsBigSet and not Typ.IsBigSet then Fail
        else Result.Typ := Typ;
      end
      else Fail;
    dtProc:
      if F.Kind in [dtNil, dtProc] then Result.Typ := Typ else Fail;
    dtRecord:
      { an object of a descendant: its ancestor's part (the store copies it as the ancestor) }
      if (F <> Typ) and not (F.ObjectType and F.InheritsFrom(Typ)) then Fail;
    { Pointer: any object, a typed pointer too }
    dtNil:
      if F.IsObject then Result.Typ := Typ else Fail;
    { a file into a file parameter (System's routines take any file) }
    dtFile:
      if F.Kind = dtFile then Result.Typ := Typ else Fail;
    { a typed pointer: one of the same pointee (any, when one is untyped or the cast says so) - a view of its bytes when
      the pointee's are another type's -, an untyped Pointer's object checked to be one }
    dtPointer:
      if (F.Kind = dtPointer) and (Explicit or (F.Elem = Typ.Elem) or (F.Elem = nil) or (Typ.Elem = nil)) then
      begin
        if NeedsView(F, Typ, N) then Result := PtrView(It, Typ, N) else Result.Typ := Typ;
      end
      else if IsPChar(Typ) and (F.Kind in [dtString, dtChar]) and (Explicit or It.IsConst) then
      begin
        { PChar(S), a string constant as a PChar: its characters in an array of their own, #0 after them }
        V := ToStr(It, N);
        Result := NewItem(ikValue, Typ);
        if Emit then Result.Reg := SystemCall('StrToPChar', '(Ljava/lang/String;)Lsystem/TPtr;', [V.Reg], 1, Typ);
      end
      else if IsPChar(Typ) and IsCharBuffer(F) then
      begin
        { a zero-based array of Char as a PChar (Delphi 7's extended syntax): its first character }
        Result := NewItem(ikValue, Typ);
        if Emit then
        begin
          V := Load(It, N);
          Z := Alloc(C.TInt);
          LoadInt(Z, 0, False);
          Result.Reg := SystemCall('PtrAt', '(Ljava/lang/Object;I)Lsystem/TPtr;', [V.Reg, Z], 2, Typ);
        end;
      end
      else if F.Kind = dtNil then
      begin
        Result := NewItem(ikValue, Typ);
        if It.IsConst then
        begin
          Result := It;
          Result.Typ := Typ;
          Exit;
        end;
        if not Emit then Exit;
        V := Load(It, N);
        Result.Reg := Alloc(Typ);
        Move(Result.Reg, V.Reg, Typ);
        Code.I21c(OP_CHECK_CAST, Result.Reg, drType, Typ.Desc);
        if NeedsView(F, Typ, N) then Result := PtrView(Result, Typ, N);
      end
      else
        Fail;
  else
    if F.Desc <> Typ.Desc then Fail;
  end;
end;

function TGen.ToStr(const It: TItem; N: Integer): TItem;
var
  V: TItem;
  Desc: string;
begin
  Result := NewItem(ikValue, C.TStr);
  if It.IsConst and (It.Typ.Kind in [dtString, dtChar]) then
  begin
    Result := Convert(It, C.TStr, N, False);
    if Emit then
    begin
      V := Result;
      Result := Load(V, N);
    end;
    Exit;
  end;
  if not Emit then Exit;
  V := It;
  V := Load(V, N);
  if IsPChar(V.Typ) or (V.Typ.Kind = dtVariant) then
  begin
    Result := Convert(V, C.TStr, N, False);
    Exit;
  end;
  case V.Typ.Kind of
    dtString:
      begin
        Result.Reg := V.Reg;
        Exit;
      end;
    dtBool:
      begin
        Result.Reg := SystemCall('BoolStr', '(Z)Ljava/lang/String;', [V.Reg], 1, C.TStr);
        Exit;
      end;
    dtInt, dtEnum:
      if (V.Typ.Kind = dtInt) and V.Typ.Unsigned and (V.Typ.Bits = 32) then
      begin
        { a Cardinal: as the Int64 of its value }
        V := Load(Convert(V, C.TInt64, N, False), N);
        Desc := 'J';
      end
      else
        Desc := 'I';
    dtChar: Desc := 'C';
    dtInt64: Desc := 'J';
    dtFloat: if V.Typ.Bits = 64 then Desc := 'D' else Desc := 'F';
    dtClass, dtInterface, dtNil: Desc := 'Ljava/lang/Object;';
  else
    Error(N, 'Incompatible types');
  end;
  if V.Typ.IsWide then Invoke(OP_INVOKE_STATIC, 'Ljava/lang/String;->valueOf(' + Desc + ')Ljava/lang/String;',
    [V.Reg, V.Reg + 1], 2)
  else Invoke(OP_INVOKE_STATIC, 'Ljava/lang/String;->valueOf(' + Desc + ')Ljava/lang/String;', [V.Reg], 1);
  Result.Reg := Alloc(C.TStr);
  MoveResult(Result.Reg, C.TStr);
end;

{ ---- conditions ------------------------------------------------------------------------------------------------- }

procedure TGen.Branch(N: Integer; Target: TDexLabel; JumpIf: Boolean);
var
  Opnds, Ops: TIntArray;
  Cnt: Integer;
  It: TItem;
begin
  case NodeKind(N) of
    pnExpr:
      begin
        Cnt := SplitChain(N, Ops, Opnds);
        BranchRange(N, Ops, Opnds, 0, Cnt - 1, Target, JumpIf);
        Exit;
      end;
    pnParen:
      if T.Nodes[Child(N, 0)].Next < 0 then
      begin
        Branch(Child(N, 0), Target, JumpIf);
        Exit;
      end;
    pnNot:
      if ExprType(Child(N, 0)) = C.TBool then
      begin
        Branch(Child(N, 0), Target, not JumpIf);
        Exit;
      end;
  end;
  It := Expr(N, C.TBool);
  { a Variant as a condition: its Boolean, as Delphi 7 converts it }
  if It.Typ.Kind = dtVariant then It := Convert(It, C.TBool, N, False);
  if It.Typ.Kind <> dtBool then Error(N, 'Type of expression must be BOOLEAN');
  if It.IsConst then
  begin
    if (It.Value.I <> 0) = JumpIf then Code.Goto_(Target);
    Exit;
  end;
  It := Load(It, N);
  if JumpIf then Code.I21t(OP_IF_NEZ, It.Reg, Target) else Code.I21t(OP_IF_EQZ, It.Reg, Target);
end;

procedure TGen.BranchRange(N: Integer; const Ops, Opnds: array of Integer; Lo, Hi: Integer; Target: TDexLabel;
  JumpIf: Boolean);
var
  I, Split, Best, P, Mark: Integer;
  Op: PToken;
  L: TDexLabel;
  A, B, V: TItem;
begin
  if Lo = Hi then
  begin
    Branch(Opnds[Lo], Target, JumpIf);
    Exit;
  end;
  Split := -1;
  Best := 99;
  for I := Lo to Hi - 1 do
  begin
    P := OpPrec(Tok(Ops[I]));
    if P <= Best then
    begin
      Best := P;
      Split := I;
    end;
  end;
  Op := Tok(Ops[Split]);
  if (Op.Kind = tkKeyword) and (Op.Keyword = kwIn) then
  begin
    A := Binary(N, Ops, Opnds, Lo, Split, nil);
    if Split + 1 <> Hi then Error(Opnds[Split + 1], 'Put the set in parentheses');
    InBranch(A, Opnds[Hi], Target, JumpIf);
    Exit;
  end;
  if (Op.Kind = tkKeyword) and (Op.Keyword in [kwAnd, kwOr]) and (RangeType(Ops, Opnds, Lo, Split) = C.TBool) then
  begin
    if (Op.Keyword = kwAnd) = JumpIf then
    begin
      { (a and b) jumps if true: both; (a or b) jumps if false: both false }
      L := Code.NewLabel;
      BranchRange(N, Ops, Opnds, Lo, Split, L, not JumpIf);
      BranchRange(N, Ops, Opnds, Split + 1, Hi, Target, JumpIf);
      Code.Mark(L);
    end
    else
    begin
      BranchRange(N, Ops, Opnds, Lo, Split, Target, JumpIf);
      BranchRange(N, Ops, Opnds, Split + 1, Hi, Target, JumpIf);
    end;
    Exit;
  end;
  if (Best = 1) and not ((Op.Kind = tkKeyword) and (Op.Keyword in [kwIn, kwIs])) then
  begin
    Mark := NextReg;
    A := Binary(N, Ops, Opnds, Lo, Split, nil);
    B := Binary(N, Ops, Opnds, Split + 1, Hi, nil);
    if CompareOp(Ops[Split], A, B, Opnds[Lo], Target, JumpIf) then
    begin
      Release(Mark);
      Exit;
    end;
  end;
  V := Binary(N, Ops, Opnds, Lo, Hi, C.TBool);
  if V.Typ.Kind = dtVariant then V := Convert(V, C.TBool, Opnds[Lo], False);
  if V.Typ.Kind <> dtBool then Error(Opnds[Lo], 'Type of expression must be BOOLEAN');
  V := Load(V, Opnds[Lo]);
  if JumpIf then Code.I21t(OP_IF_NEZ, V.Reg, Target) else Code.I21t(OP_IF_EQZ, V.Reg, Target);
end;

{ a comparison as a branch; False: not one this handles }
function TGen.CompareOp(Op: Integer; const A, B: TItem; N: Integer; Target: TDexLabel; JumpIf: Boolean): Boolean;
const
  Inverse: array[OP_IF_EQ..OP_IF_LE] of Byte = (OP_IF_NE, OP_IF_EQ, OP_IF_GE, OP_IF_LT, OP_IF_LE, OP_IF_GT);
var
  Cond: Byte;
  X, Y, V: TItem;
  RT: TDType;
  R, Z: Integer;
begin
  Result := True;
  case Tok(Op).Symbol of
    syEqual: Cond := OP_IF_EQ;
    syNotEqual: Cond := OP_IF_NE;
    syLess: Cond := OP_IF_LT;
    syLessEq: Cond := OP_IF_LE;
    syGreater: Cond := OP_IF_GT;
    syGreaterEq: Cond := OP_IF_GE;
  else
    Result := False;
    Exit;
  end;
  if not JumpIf then Cond := Inverse[Cond];
  X := A;
  Y := B;
  { a Variant: System._VarCmp's order }
  if (X.Typ.Kind = dtVariant) or (Y.Typ.Kind = dtVariant) then
  begin
    X := Load(Convert(X, C.TVariant, N, False), N);
    Y := Load(Convert(Y, C.TVariant, N, False), N);
    R := SystemCall('VarCmp', '(Ljava/lang/Object;Ljava/lang/Object;)I', [X.Reg, Y.Reg], 2, C.TInt);
    Code.I21t(Cond + (OP_IF_EQZ - OP_IF_EQ), Scratch(R, C.TInt, 0), Target);
    Exit;
  end;
  { nil against a reference: the reference }
  if (X.Typ.Kind = dtNil) and X.IsConst or (Y.Typ.Kind = dtNil) and Y.IsConst then
  begin
    if (X.Typ.Kind = dtNil) and X.IsConst then
    begin
      X := B;
      Y := A;
    end;
    if not X.Typ.IsObject then Error(N, 'Incompatible types');
    if not (Cond in [OP_IF_EQ, OP_IF_NE]) then Error(N, 'Operator not applicable to this operand type');
    X := Load(X, N);
    Code.I21t(Cond + (OP_IF_EQZ - OP_IF_EQ), X.Reg, Target);
    Exit;
  end;
  if (X.Typ.Kind in [dtString, dtChar]) and (Y.Typ.Kind in [dtString, dtChar]) and
    ((X.Typ.Kind = dtString) or (Y.Typ.Kind = dtString)) then
  begin
    X := ToStr(X, N);
    Y := ToStr(Y, N);
    R := Alloc(C.TInt);
    if Cond in [OP_IF_EQ, OP_IF_NE] then
    begin
      SystemCall('StrEq', '(Ljava/lang/String;Ljava/lang/String;)Z', [X.Reg, Y.Reg], 2, C.TBool, R);
      if Cond = OP_IF_EQ then Code.I21t(OP_IF_NEZ, R, Target) else Code.I21t(OP_IF_EQZ, R, Target);
    end
    else
    begin
      SystemCall('StrCmp', '(Ljava/lang/String;Ljava/lang/String;)I', [X.Reg, Y.Reg], 2, C.TInt, R);
      Code.I21t(Cond + (OP_IF_EQZ - OP_IF_EQ), R, Target);
    end;
    Exit;
  end;
  { references - not a large set, a BitSet compared by its elements below }
  { pointers: the same element of the same array (an untyped Pointer may hold one) }
  if (X.Typ.Kind in [dtPointer, dtNil]) or (Y.Typ.Kind in [dtPointer, dtNil]) then
  begin
    X := Load(X, N);
    Y := Load(Y, N);
    if not (Cond in [OP_IF_EQ, OP_IF_NE]) then
    begin
      { <, >: their places in one array }
      R := SystemCall('PtrCmp', '(Ljava/lang/Object;Ljava/lang/Object;)I', [X.Reg, Y.Reg], 2, C.TInt);
      Code.I21t(Cond + (OP_IF_EQZ - OP_IF_EQ), Scratch(R, C.TInt, 0), Target);
      Exit;
    end;
    R := SystemCall('PtrEq', '(Ljava/lang/Object;Ljava/lang/Object;)Z', [X.Reg, Y.Reg], 2, C.TBool);
    if Cond = OP_IF_EQ then Code.I21t(OP_IF_NEZ, Scratch(R, C.TBool, 0), Target)
    else Code.I21t(OP_IF_EQZ, Scratch(R, C.TBool, 0), Target);
    Exit;
  end;
  if (X.Typ.IsObject or Y.Typ.IsObject) and not (X.Typ.IsBigSet or Y.Typ.IsBigSet) then
  begin
    if not (Cond in [OP_IF_EQ, OP_IF_NE]) then Error(N, 'Operator not applicable to this operand type');
    X := Load(X, N);
    Y := Load(Y, N);
    Code.I22t(Cond, Scratch(X.Reg, X.Typ, 0), Scratch(Y.Reg, Y.Typ, 1), Target);
    Exit;
  end;
  if X.Typ.IsBigSet or Y.Typ.IsBigSet then
  begin
    if X.Typ.IsBigSet then RT := X.Typ else RT := Y.Typ;
    X := Load(BigSet(X, RT, N), N);
    Y := Load(BigSet(Y, RT, N), N);
    { <= and >= (and their opposites, > and <, a jump when they fail): a subset of the other }
    case Cond of
      OP_IF_LE, OP_IF_GT: R := SystemCall('SetSub', '(Ljava/util/BitSet;Ljava/util/BitSet;)Z', [X.Reg, Y.Reg], 2, C.TBool);
      OP_IF_GE, OP_IF_LT: R := SystemCall('SetSub', '(Ljava/util/BitSet;Ljava/util/BitSet;)Z', [Y.Reg, X.Reg], 2, C.TBool);
    else
      R := SystemCall('SetEq', '(Ljava/util/BitSet;Ljava/util/BitSet;)Z', [X.Reg, Y.Reg], 2, C.TBool);
    end;
    if Cond in [OP_IF_EQ, OP_IF_LE, OP_IF_GE] then Code.I21t(OP_IF_NEZ, Scratch(R, C.TBool, 0), Target)
    else Code.I21t(OP_IF_EQZ, Scratch(R, C.TBool, 0), Target);
    Exit;
  end;
  if (X.Typ.Kind = dtFloat) or (Y.Typ.Kind = dtFloat) then RT := C.TDouble
  else if (X.Typ.Kind in [dtInt64, dtSet]) or (Y.Typ.Kind in [dtInt64, dtSet]) then
  begin
    if (X.Typ.Kind = dtSet) and not (Cond in [OP_IF_EQ, OP_IF_NE]) then
    begin
      { a subset (<=, and > when it fails), a superset (>=, and <): no element of the one outside the other }
      X := Load(Convert(X, X.Typ, N, False), N);
      Y := Load(Convert(Y, X.Typ, N, False), N);
      if Cond in [OP_IF_GE, OP_IF_LT] then
      begin
        V := X;
        X := Y;
        Y := V;
      end;
      R := Alloc(C.TInt64);
      LoadInt(R, -1, True);
      Code.I23x(OP_XOR_LONG, R, R, Y.Reg);
      Code.I23x(OP_AND_LONG, R, R, X.Reg);
      Z := Alloc(C.TInt64);
      LoadInt(Z, 0, True);
      Code.I23x(OP_CMP_LONG, R, R, Z);
      if Cond in [OP_IF_LE, OP_IF_GE] then Code.I21t(OP_IF_EQZ, R, Target) else Code.I21t(OP_IF_NEZ, R, Target);
      Exit;
    end;
    RT := C.TInt64;
    if X.Typ.Kind = dtSet then RT := X.Typ;
  end
  else RT := nil;
  if RT <> nil then
  begin
    X := Load(Convert(X, RT, N, False), N);
    Y := Load(Convert(Y, RT, N, False), N);
    R := Alloc(C.TInt);
    { Int64 and a set of up to 64 elements are longs }
    if RT.Kind <> dtFloat then Code.I23x(OP_CMP_LONG, R, X.Reg, Y.Reg)
    else if Cond in [OP_IF_LT, OP_IF_LE] then Code.I23x(OP_CMPG_DOUBLE, R, X.Reg, Y.Reg)
    else Code.I23x(OP_CMPL_DOUBLE, R, X.Reg, Y.Reg);
    Code.I21t(Cond + (OP_IF_EQZ - OP_IF_EQ), R, Target);
    Exit;
  end;
  if not (X.Typ.IsOrdinal and Y.Typ.IsOrdinal) then Error(N, 'Incompatible types');
  if Y.IsConst and (Y.Value.I = 0) then
  begin
    X := Load(X, N);
    Code.I21t(Cond + (OP_IF_EQZ - OP_IF_EQ), X.Reg, Target);
    Exit;
  end;
  X := Load(X, N);
  Y := Load(Y, N);
  Code.I22t(Cond, Scratch(X.Reg, C.TInt, 0), Scratch(Y.Reg, C.TInt, 1), Target);
end;

{ ---- statements ------------------------------------------------------------------------------------------------- }

procedure TGen.Stmt(N: Integer);
var
  Mark: Integer;
  Dry: TDryState;
  Tk: PToken;
begin
  Tk := Tok(T.Nodes[N].First);
  if Emit and (Tk.Len > 0) then Code.Line(Tk.Line);
  CurStmt := N;
  Mark := NextReg;
  if (Routine <> nil) and (Routine.Name = '_DfmLoad') and (NodeKind(N) = pnSimple) and Emit then
  begin
    BeginDry(Dry);
    try
      SimpleStmt(N);
    except
      on EDroid do
      begin
        EndDry(Dry);
        Exit;
      end;
    end;
    EndDry(Dry);
  end;
  case NodeKind(N) of
    pnCompound: StmtList(N);
    pnSimple: SimpleStmt(N);
    pnIf: IfStmt(N);
    pnCase: CaseStmt(N);
    pnFor: ForStmt(N);
    pnWhile: WhileStmt(N);
    pnRepeat: RepeatStmt(N);
    pnTry: TryStmt(N);
    pnRaise: RaiseStmt(N);
    pnEmpty: ;
    pnWith: WithStmt(N);
    pnGoto: GotoStmt(N);
    pnLabeled:
      begin
        Code.Mark(LabelOf(TokStr(T.Nodes[N].First)));
        if T.Nodes[N].Child >= 0 then Stmt(T.Nodes[N].Child);
      end;
    pnAsm: Error(N, DroidRefusalMsgs[arAsm]);
  else
    Error(N, 'Statement expected');
  end;
  Release(Mark);
end;

function TGen.LabelOf(const Name: string): TDexLabel;
var
  I: Integer;
begin
  if GotoLabels = nil then
  begin
    GotoLabels := TStringList.Create;
    GotoLabels.Sorted := True;
    GotoLabels.CaseSensitive := False;
  end;
  if not GotoLabels.Find(Name, I) then I := GotoLabels.AddObject(Name, TObject(Code.NewLabel));
  Result := TDexLabel(GotoLabels.Objects[I]);
end;

{ goto: to its label's place in the same routine - out of the try statements the label is not in, their finally parts
  run on the way as for Break and Exit; into a try statement it is not in, never (dcc32 refuses it too) }
procedure TGen.GotoStmt(N: Integer);
var
  Name: string;
  L, K, P, Home, Depth: Integer;

  { the routine node around node X (-1: the program's main block) }
  function RoutineOf(X: Integer): Integer;
  begin
    Result := T.Nodes[X].Parent;
    while (Result >= 0) and (T.Nodes[Result].Kind <> pnRoutine) do Result := T.Nodes[Result].Parent;
  end;

  function Inside(X, Outer: Integer): Boolean;
  begin
    while (X >= 0) and (X <> Outer) do X := T.Nodes[X].Parent;
    Result := X = Outer;
  end;

begin
  Name := TokStr(T.Nodes[N].First + 1);
  Home := RoutineOf(N);
  L := -1;
  for K := 0 to T.NodeCount - 1 do
    if (T.Nodes[K].Kind = pnLabeled) and SameText(TokStr(T.Nodes[K].First), Name) and (RoutineOf(K) = Home) then
    begin
      L := K;
      Break;
    end;
  if L < 0 then Error(N, Format('Label ''%s'' is not set in this routine', [Name]));
  { the try statements around the goto that hold the label in their protected part stay; the others are left }
  Depth := 0;
  while (Depth <= High(Tries)) and Inside(L, T.Nodes[Tries[Depth].Node].Parent) and
    not Inside(L, Tries[Depth].Node) do
    Inc(Depth);
  { a try statement around the label, in its protected part, that the goto is not in }
  P := T.Nodes[L].Parent;
  while (P >= 0) and (P <> Home) do
  begin
    if (T.Nodes[P].Kind = pnTry) and not Inside(L, T.Nodes[P].LastChild) and not Inside(N, P) then
      Error(N, Format('Cannot jump into a try statement: label ''%s''', [Name]));
    P := T.Nodes[P].Parent;
  end;
  JumpOut(LabelOf(Name), Depth);
end;

procedure TGen.StmtList(N: Integer);
var
  K: Integer;
begin
  K := T.Nodes[N].Child;
  while K >= 0 do
  begin
    Stmt(K);
    K := T.Nodes[K].Next;
  end;
end;

procedure TGen.SimpleStmt(N: Integer);
var
  Dst, Val: TItem;
  L, R: Integer;
begin
  L := Child(N, 0);
  R := T.Nodes[L].Next;
  if R >= 0 then
  begin
    if NodeKind(L) = pnDesig then Dst := Desig(L, nil, True) else Dst := Operand(L, nil);
    if Dst.Kind = ikValue then Error(L, 'Left side cannot be assigned to');
    Val := Expr(R, Dst.Typ);
    Store(Dst, Val, R);
    Exit;
  end;
  if NodeKind(L) = pnDesig then
  begin
    Dst := Desig(L, nil, True);
    { a procedural variable named alone (Hook;): a call, as Delphi's }
    if (Dst.Kind in [ikLoc, ikValue]) and (Dst.Typ <> nil) and (Dst.Typ.Kind = dtProc) then CallProc(Dst, -1)
    { a property read alone (Doc.DocumentElement;): its reader called, as Delphi's, its value dropped }
    else if (Dst.Kind = ikLoc) and (Dst.Loc = lkProp) and Emit then Load(Dst, L);
  end
  else
    Error(L, 'Statement expected');
end;

procedure TGen.IfStmt(N: Integer);
var
  K: Integer;
  F, Done: TDexLabel;
begin
  Done := Code.NewLabel;
  K := T.Nodes[N].Child;
  while K >= 0 do
  begin
    if NodeKind(K) = pnExpr then
    begin
      F := Code.NewLabel;
      Branch(K, F, False);
      K := T.Nodes[K].Next;
      Stmt(K);
      if T.Nodes[K].Next >= 0 then Code.Goto_(Done);
      Code.Mark(F);
    end
    else
      Stmt(K);
    K := T.Nodes[K].Next;
  end;
  Code.Mark(Done);
end;

procedure PushLoop(G: TGen; BreakL, ContinueL: TDexLabel);
begin
  SetLength(G.Loops, Length(G.Loops) + 1);
  G.Loops[High(G.Loops)].BreakL := BreakL;
  G.Loops[High(G.Loops)].ContinueL := ContinueL;
  G.Loops[High(G.Loops)].TryDepth := Length(G.Tries);
end;

procedure PopLoop(G: TGen);
begin
  SetLength(G.Loops, Length(G.Loops) - 1);
end;

procedure TGen.WhileStmt(N: Integer);
var
  Top, Done: TDexLabel;
begin
  Top := Code.NewLabel;
  Done := Code.NewLabel;
  Code.Mark(Top);
  Branch(Child(N, 0), Done, False);
  PushLoop(Self, Done, Top);
  Stmt(Child(N, 1));
  PopLoop(Self);
  Code.Goto_(Top);
  Code.Mark(Done);
end;

procedure TGen.RepeatStmt(N: Integer);
var
  Top, Cont, Done: TDexLabel;
  K: Integer;
begin
  Top := Code.NewLabel;
  Cont := Code.NewLabel;
  Done := Code.NewLabel;
  Code.Mark(Top);
  PushLoop(Self, Done, Cont);
  K := T.Nodes[N].Child;
  while T.Nodes[K].Next >= 0 do
  begin
    Stmt(K);
    K := T.Nodes[K].Next;
  end;
  PopLoop(Self);
  Code.Mark(Cont);
  Branch(K, Top, False);
  Code.Mark(Done);
end;

procedure TGen.ForStmt(N: Integer);
var
  V, F, L, B, Cur: TItem;
  Counter, Limit: Integer;
  Down: Boolean;
  Body, Cont, Done: TDexLabel;
begin
  V := Desig(Child(N, 0), nil, True);
  if (V.Kind <> ikLoc) or not (V.Loc in [lkReg, lkStatic]) or not V.Typ.IsOrdinal or (V.Typ.Kind = dtInt64) then
    Error(Child(N, 0), 'For loop control variable must be simple local variable');
  Down := IsKwOp(T.Nodes[Child(N, 1)].Last + 1, kwDownto);
  F := Load(Convert(Expr(Child(N, 1), V.Typ), V.Typ, Child(N, 1), False), Child(N, 1));
  L := Convert(Expr(Child(N, 2), V.Typ), V.Typ, Child(N, 2), False);
  { the counter: the variable's register, or one of its own written into a program's variable }
  if V.Loc = lkReg then Counter := V.Reg else Counter := Alloc(C.TInt);
  Limit := Alloc(C.TInt);
  B := Load(L, Child(N, 2));
  Move(Limit, B.Reg, C.TInt);
  Move(Counter, F.Reg, C.TInt);
  Body := Code.NewLabel;
  Cont := Code.NewLabel;
  Done := Code.NewLabel;
  if Down then Code.I22t(OP_IF_LT, Scratch(Counter, C.TInt, 0), Scratch(Limit, C.TInt, 1), Done)
  else Code.I22t(OP_IF_GT, Scratch(Counter, C.TInt, 0), Scratch(Limit, C.TInt, 1), Done);
  Code.Mark(Body);
  if V.Loc <> lkReg then
  begin
    Cur := NewItem(ikValue, V.Typ);
    Cur.Reg := Counter;
    Store(V, Cur, Child(N, 0));
  end;
  PushLoop(Self, Done, Cont);
  Stmt(Child(N, 3));
  PopLoop(Self);
  Code.Mark(Cont);
  Code.I22t(OP_IF_EQ, Scratch(Counter, C.TInt, 0), Scratch(Limit, C.TInt, 1), Done);
  if Down then Code.I22b(OP_ADD_INT_LIT8, Counter, Counter, -1) else Code.I22b(OP_ADD_INT_LIT8, Counter, Counter, 1);
  Code.Goto_(Body);
  Code.Mark(Done);
end;

procedure TGen.CaseStmt(N: Integer);
var
  Sel: TItem;
  SelReg, K, R, Lab, ItemsStart: Integer;
  Done, Skip: TDexLabel;
  Matches: array of TDexLabel;
  Items: array of Integer;
  Lo, Hi: TDConstValue;
  Cnt, I: Integer;
  ElseNode: Integer;
begin
  Sel := Expr(Child(N, 0), nil);
  if not Sel.Typ.IsOrdinal or (Sel.Typ.Kind = dtInt64) then Error(Child(N, 0), 'Ordinal type required');
  Sel := Load(Sel, Child(N, 0));
  SelReg := Alloc(C.TInt);
  Move(SelReg, Sel.Reg, C.TInt);
  Done := Code.NewLabel;
  ElseNode := -1;
  Cnt := 0;
  K := T.Nodes[Child(N, 0)].Next;
  while K >= 0 do
  begin
    if NodeKind(K) = pnCaseItem then
    begin
      SetLength(Items, Cnt + 1);
      SetLength(Matches, Cnt + 1);
      Items[Cnt] := K;
      Matches[Cnt] := Code.NewLabel;
      Inc(Cnt);
    end
    else if NodeKind(K) = pnElse then
      ElseNode := K;
    K := T.Nodes[K].Next;
  end;
  R := Alloc(C.TInt);
  for I := 0 to Cnt - 1 do
  begin
    Lab := T.Nodes[Items[I]].Child;
    while (Lab >= 0) and (NodeKind(Lab) = pnRange) do
    begin
      Lo := Convert(Expr(Child(Lab, 0), Sel.Typ), Sel.Typ, Lab, False).Value;
      if not Expr(Child(Lab, 0), Sel.Typ).IsConst then Error(Lab, 'Constant expression expected');
      if Child(Lab, 1) >= 0 then
      begin
        Hi := Expr(Child(Lab, 1), Sel.Typ).Value;
        Skip := Code.NewLabel;
        LoadInt(R, Lo.I, False);
        Code.I22t(OP_IF_LT, Scratch(SelReg, C.TInt, 0), Scratch(R, C.TInt, 1), Skip);
        LoadInt(R, Hi.I, False);
        Code.I22t(OP_IF_LE, Scratch(SelReg, C.TInt, 0), Scratch(R, C.TInt, 1), Matches[I]);
        Code.Mark(Skip);
      end
      else
      begin
        LoadInt(R, Lo.I, False);
        Code.I22t(OP_IF_EQ, Scratch(SelReg, C.TInt, 0), Scratch(R, C.TInt, 1), Matches[I]);
      end;
      Lab := T.Nodes[Lab].Next;
    end;
  end;
  if ElseNode >= 0 then StmtList(ElseNode);
  Code.Goto_(Done);
  for I := 0 to Cnt - 1 do
  begin
    Code.Mark(Matches[I]);
    { the item's statement: its last child }
    K := T.Nodes[Items[I]].LastChild;
    Stmt(K);
    Code.Goto_(Done);
  end;
  Code.Mark(Done);
  ItemsStart := 0;
  if ItemsStart <> 0 then ;
end;

procedure TGen.OpenSegment(var R: TTryRec);
begin
  R.SegStart := Code.NewLabel;
  Code.Mark(R.SegStart);
end;

procedure TGen.CloseSegment(var R: TTryRec);
var
  E: TDexLabel;
begin
  E := Code.NewLabel;
  Code.Mark(E);
  SetLength(R.Segments, Length(R.Segments) + 2);
  R.Segments[High(R.Segments) - 1] := R.SegStart;
  R.Segments[High(R.Segments)] := E;
end;

{ a jump out of try blocks: the finally blocks on the way run first, outside their own try ranges }
procedure TGen.JumpOut(Target: TDexLabel; TryDepth: Integer);
var
  I, Saved: Integer;
  Copy: array of TTryRec;
begin
  for I := High(Tries) downto TryDepth do
    if Tries[I].IsFinally then
    begin
      CloseSegment(Tries[I]);
      { the finally block, generated with the tries above it out of the way }
      SetLength(Copy, Length(Tries));
      for Saved := 0 to High(Tries) do Copy[Saved] := Tries[Saved];
      SetLength(Tries, I);
      StmtList(Copy[I].Node);
      SetLength(Tries, Length(Copy));
      for Saved := 0 to High(Copy) do Tries[Saved] := Copy[Saved];
    end;
  Code.Goto_(Target);
  for I := TryDepth to High(Tries) do
    if Tries[I].IsFinally then OpenSegment(Tries[I]);
end;

procedure TGen.TryStmt(N: Integer);
var
  K, Last, Exc, Obj, Tst, I, OnK, VarTok: Integer;
  R: TTryRec;
  Done, Next_: TDexLabel;
  IsFinally: Boolean;
  Cls: TDType;
  HScope, SaveLocals: TDScope;
  EV: TDSym;
  HasOn, JavaExc: Boolean;
begin
  Last := T.Nodes[N].LastChild;
  IsFinally := NodeKind(Last) = pnFinally;
  Done := Code.NewLabel;
  FillChar(R, SizeOf(R), 0);
  R.IsFinally := IsFinally;
  R.Node := Last;
  R.Handler := Code.NewLabel;
  SetLength(Tries, Length(Tries) + 1);
  OpenSegment(R);
  Tries[High(Tries)] := R;
  K := T.Nodes[N].Child;
  while K <> Last do
  begin
    Stmt(K);
    K := T.Nodes[K].Next;
  end;
  CloseSegment(Tries[High(Tries)]);
  R := Tries[High(Tries)];
  SetLength(Tries, Length(Tries) - 1);
  if IsFinally then
  begin
    StmtList(Last);
    Code.Goto_(Done);
    Code.Mark(R.Handler);
    Exc := Alloc(C.TJThrowable);
    Code.I11x(OP_MOVE_EXCEPTION, Exc);
    StmtList(Last);
    Code.I11x(OP_THROW, Exc);
  end
  else
  begin
    Code.Goto_(Done);
    Code.Mark(R.Handler);
    Exc := Alloc(C.TJThrowable);
    Code.I11x(OP_MOVE_EXCEPTION, Exc);
    SetLength(ExcRegs, Length(ExcRegs) + 1);
    ExcRegs[High(ExcRegs)] := Exc;
    HasOn := (Child(Last, 0) >= 0) and (NodeKind(Child(Last, 0)) = pnOn);
    if HasOn then
    begin
      Obj := SystemCall('ExceptObject', '(Ljava/lang/Throwable;)Lsystem/TObject;', [Exc], 1, C.TObj);
      Tst := Alloc(C.TBool);
      OnK := T.Nodes[Last].Child;
      while OnK >= 0 do
      begin
        if NodeKind(OnK) = pnOn then
        begin
          Next_ := Code.NewLabel;
          Cls := TypeOfName(Child(OnK, 0));
          if Cls.Kind <> dtClass then Error(Child(OnK, 0), 'Class type required');
          { a Java throwable - a Java class's or a Pascal class's derived from one, as raise throws it - is the exception
            itself; a Pascal exception is the object its throwable carries }
          JavaExc := Cls.IsJava or Cls.InheritsFrom(C.TJThrowable);
          if JavaExc then Code.I22c(OP_INSTANCE_OF, Dest4(Tst, 1), Scratch(Exc, C.TJThrowable, 0), drType, Cls.Desc)
          else Code.I22c(OP_INSTANCE_OF, Dest4(Tst, 1), Scratch(Obj, C.TObj, 0), drType, Cls.Desc);
          if Tst > 15 then Move(Tst, 2, C.TBool);
          Code.I21t(OP_IF_EQZ, Tst, Next_);
          SaveLocals := Locals;
          HScope := nil;
          VarTok := T.Nodes[OnK].First + 1;
          if (Tok(VarTok).Kind = tkIdent) and IsOp(VarTok + 1, syColon) then
          begin
            HScope := TDScope.Create(Locals);
            EV := TDSym.Create(dsVar, TokStr(VarTok));
            EV.Typ := Cls;
            EV.Place := vpLocal;
            EV.Reg := Alloc(Cls);
            if JavaExc then Move(EV.Reg, Exc, Cls) else Move(EV.Reg, Obj, Cls);
            Code.I21c(OP_CHECK_CAST, EV.Reg, drType, Cls.Desc);
            HScope.Add(EV);
            Locals := HScope;
          end;
          try
            Stmt(Child(OnK, 1));
          finally
            Locals := SaveLocals;
            HScope.Free;
          end;
          Code.Goto_(Done);
          Code.Mark(Next_);
        end
        else if NodeKind(OnK) = pnElse then
        begin
          StmtList(OnK);
          Code.Goto_(Done);
        end;
        OnK := T.Nodes[OnK].Next;
      end;
      { no handler took it: it goes on }
      Code.I11x(OP_THROW, Exc);
    end
    else
      StmtList(Last);
    SetLength(ExcRegs, Length(ExcRegs) - 1);
    Code.Goto_(Done);
  end;
  I := 0;
  while I < High(R.Segments) do
  begin
    Code.AddTry(R.Segments[I], R.Segments[I + 1], '', R.Handler);
    Inc(I, 2);
  end;
  Code.Mark(Done);
end;

procedure TGen.RaiseStmt(N: Integer);
var
  It: TItem;
  R: Integer;
begin
  if Child(N, 0) < 0 then
  begin
    if Length(ExcRegs) = 0 then Error(N, 'Re-raising an exception only allowed in exception handler');
    Code.I11x(OP_THROW, ExcRegs[High(ExcRegs)]);
    Exit;
  end;
  It := Expr(Child(N, 0), nil);
  if not (It.Typ.Kind in [dtClass, dtInterface]) then Error(Child(N, 0), 'Class type required');
  if not Emit then Exit;
  It := Load(It, Child(N, 0));
  R := SystemCall('Raise', '(Ljava/lang/Object;)Ljava/lang/Throwable;', [It.Reg], 1, C.TJThrowable);
  { a Pascal object's stack trace taken here: its throwable was made inside _Raise, and the runtime reports an exception
    to a debugger only in the method its trace begins with; a Java throwable keeps the trace it has (a cause raised
    again: where it was thrown) }
  if not ((It.Typ.Kind = dtClass) and It.Typ.InheritsFrom(C.TJThrowable)) then
    Invoke(OP_INVOKE_VIRTUAL, 'Ljava/lang/Throwable;->fillInStackTrace()Ljava/lang/Throwable;', [R], 1);
  Code.I11x(OP_THROW, R);
end;

function TGen.Dest4(Reg, Slot: Integer): Integer;
begin
  if Reg < 16 then Result := Reg else Result := Slot * 2;
end;

function TGen.TypeOfName(N: Integer): TDType;
var
  I: Integer;
  S: TDSym;
  Name: string;
begin
  I := T.Nodes[N].First;
  if IsKwOp(I, kwString) then
  begin
    Result := C.TStr;
    Exit;
  end;
  Name := TokStr(I);
  S := Lookup(Name);
  while (S <> nil) and (S.Kind = dsUnit) and (I + 2 <= T.Nodes[N].Last) do
  begin
    Inc(I, 2);
    Name := TokStr(I);
    S := TDroidUnit(S.Owner).Intf.FindHere(Name);
  end;
  if S = nil then Error(N, Format('Undeclared identifier: ''%s''', [Name]));
  if S.Kind <> dsType then Error(N, 'Type identifier expected');
  Result := S.Typ;
end;

{ a static array made, its elements arrays or strings made too }
procedure TGen.AllocArray(Reg: Integer; Typ: TDType);
var
  Len: Integer;
begin
  Len := Alloc(C.TInt);
  LoadInt(Len, Typ.High - Typ.Low + 1, False);
  NewElems(Reg, Len, Typ.Desc, Typ.Elem);
end;

procedure TGen.NewElems(Reg, Len: Integer; const Desc: string; Elem: TDType);
var
  Idx: Integer;
begin
  Code.I22c(OP_NEW_ARRAY, Dest4(Reg, 1), Scratch(Len, C.TInt, 0), drType, Desc);
  if Reg > 15 then Move(Reg, 2, TDType(nil));
  if not NeedsInit(Elem) then Exit;
  Idx := Alloc(C.TInt);
  LoadInt(Idx, 0, False);
  InitElems(Reg, Idx, Len, Elem);
end;

procedure TGen.InitElems(Reg, From, Len: Integer; Elem: TDType);
var
  Sub: Integer;
  Top, Done: TDexLabel;
begin
  if not NeedsInit(Elem) then Exit;
  Sub := Alloc(Elem);
  Top := Code.NewLabel;
  Done := Code.NewLabel;
  Code.Mark(Top);
  Code.I22t(OP_IF_GE, Scratch(From, C.TInt, 0), Scratch(Len, C.TInt, 1), Done);
  InitValue(Sub, Elem);
  Code.I23x(OP_APUT_OBJECT, Sub, Reg, From);
  Code.I22b(OP_ADD_INT_LIT8, From, From, 1);
  Code.Goto_(Top);
  Code.Mark(Done);
end;

function TGen.ArrayLen(Arr: Integer): Integer;
begin
  Result := Alloc(C.TInt);
  Code.I12x(OP_ARRAY_LENGTH, 0, Scratch(Arr, C.TNil, 1));
  Move(Result, 0, C.TInt);
end;

function TGen.MemBlock(PT: TDType; Size, Old: Integer): Integer;
const
  PtrA = 'Lsystem/TPtr;->A:Ljava/lang/Object;';
  PtrI = 'Lsystem/TPtr;->I:I';
var
  El, Item: TDType;
  Boxed: Boolean;
  Count, Arr, Box, Z, Src, SrcIdx, Avail, Len: Integer;
  Skip, Fits: TDexLabel;
begin
  if PT.Kind = dtPointer then El := Pointee(PT, -1) else El := C.TByte;
  Boxed := El.Kind = dtArray;
  if Boxed then Item := El.Elem else Item := El;
  { the elements Size bytes hold, rounded up, at least one }
  Count := Alloc(C.TInt);
  LoadInt(Count, DelphiSize(Item), False);
  Z := Alloc(C.TInt);
  Code.I23x(OP_ADD_INT, Z, Size, Count);
  Code.I22b(OP_ADD_INT_LIT8, Z, Z, -1);
  Code.I23x(OP_DIV_INT, Count, Z, Count);
  Fits := Code.NewLabel;
  Code.I21t(OP_IF_GTZ, Scratch(Count, C.TInt, 0), Fits);
  LoadInt(Count, 1, False);
  Code.Mark(Fits);
  Arr := Alloc(nil);
  NewElems(Arr, Count, '[' + ElemDesc(Item), Item);
  if Old >= 0 then
  begin
    { ReallocMem: the old block's elements, as many as both hold }
    Skip := Code.NewLabel;
    Code.I21t(OP_IF_EQZ, Scratch(Old, C.TNil, 0), Skip);
    Src := Alloc(nil);
    Code.I22c(OP_IGET_OBJECT, Dest4(Src, 1), Scratch(Old, C.TNil, 0), drField, PtrA);
    if Src > 15 then Move(Src, 2, TDType(nil));
    SrcIdx := Alloc(C.TInt);
    if Boxed then
    begin
      Code.I21c(OP_CHECK_CAST, Src, drType, '[' + El.Desc);
      LoadInt(SrcIdx, 0, False);
      Code.I23x(OP_AGET_OBJECT, Src, Src, SrcIdx);
    end
    else
    begin
      Code.I22c(OP_IGET, Dest4(SrcIdx, 1), Scratch(Old, C.TNil, 0), drField, PtrI);
      if SrcIdx > 15 then Move(SrcIdx, 2, C.TInt);
    end;
    Avail := ArrayLen(Src);
    Code.I23x(OP_SUB_INT, Avail, Avail, SrcIdx);
    Len := ArrayLen(Arr);
    Fits := Code.NewLabel;
    Code.I22t(OP_IF_LE, Scratch(Avail, C.TInt, 0), Scratch(Len, C.TInt, 1), Fits);
    Move(Avail, Len, C.TInt);
    Code.Mark(Fits);
    LoadInt(Z, 0, False);
    Invoke(OP_INVOKE_STATIC, 'Ljava/lang/System;->arraycopy(Ljava/lang/Object;ILjava/lang/Object;II)V',
      [Src, SrcIdx, Arr, Z, Avail], 5);
    Code.Mark(Skip);
  end;
  if Boxed then
  begin
    { a pointer to a static array: the array in a box, P^ is it }
    Box := Alloc(nil);
    LoadInt(Z, 1, False);
    Code.I22c(OP_NEW_ARRAY, Dest4(Box, 1), Scratch(Z, C.TInt, 0), drType, '[' + El.Desc);
    if Box > 15 then Move(Box, 2, TDType(nil));
    LoadInt(Z, 0, False);
    Code.I23x(OP_APUT_OBJECT, Arr, Box, Z);
    Arr := Box;
  end;
  LoadInt(Z, 0, False);
  Result := SizedPtr(Arr, Z, El, C.TNil);
end;

function TGen.ElemPlace(const It: TItem; N: Integer): TItem;
var
  V: TItem;
begin
  Result := It;
  if (It.Kind = ikLoc) and (It.Loc = lkArray) then Exit;
  { a whole static array: its first element }
  if It.Typ.Kind <> dtArray then Error(N, 'Variable required');
  V := Load(It, N);
  Result := NewItem(ikLoc, It.Typ.Elem);
  Result.Loc := lkArray;
  Result.ObjReg := V.Reg;
  Result.IdxReg := Alloc(C.TInt);
  LoadInt(Result.IdxReg, 0, False);
end;

procedure TGen.CallOnPointee(const P: TItem; D: Integer);
var
  Obj, It: TItem;
  S: TDSym;
  K: Integer;
  Name: string;
begin
  { the argument as written, Init(1, 2): its designator }
  while (NodeKind(D) = pnExpr) and (Child(D, 0) >= 0) and (T.Nodes[Child(D, 0)].Next < 0) do D := Child(D, 0);
  if NodeKind(D) <> pnDesig then Error(D, 'Constructor or destructor expected');
  Obj := Load(Deref(P, D), D);
  if not Obj.Typ.ObjectType then Error(D, 'Object type required');
  Name := TokStr(T.Nodes[D].First);
  S := FindMember(Obj.Typ, Name);
  if (S = nil) or (S.Kind <> dsRoutine) then Error(D, Format('Undeclared identifier: ''%s''', [Name]));
  It := MemberItem(S, Obj.Reg);
  K := T.Nodes[D].Child;
  while K >= 0 do
  begin
    ApplyPart(It, K, T.Nodes[K].Next < 0, True);
    K := T.Nodes[K].Next;
  end;
  if It.Kind = ikRoutine then CallItem(It, -1, True);
end;

procedure TGen.FillMem(const Dst: TItem; Count, Value: Integer; N: Integer);
var
  P, W, Loc: TItem;
  El: TDType;
  Size, Idx, Upto, V, R, Box: Integer;
  D: string;
  Top, Done: TDexLabel;
begin
  if (Dst.Typ = C.TUntyped) or (Dst.Typ.Kind <> dtArray) and not ((Dst.Kind = ikLoc) and (Dst.Loc = lkArray)) and
    Marshallable(Dst.Typ) and (Dst.Typ.Kind <> dtSet) then
  begin
    { an untyped parameter, a whole variable that has Delphi 7's bytes: Value in each of Count bytes }
    R := RefOf(Dst, N, True, Box, Loc);
    SystemCall('UFill', '(Lsystem/TPtr;II)V', [R, Count, Value], 3, nil);
    WriteBoxBack(Box, Loc, N);
    Exit;
  end;
  if (Dst.Typ.Kind <> dtArray) and not ((Dst.Kind = ikLoc) and (Dst.Loc = lkArray)) then
  begin
    { a whole variable: its first value - Delphi 7's FillChar(R, SizeOf(R), 0) }
    W := NewItem(ikValue, Dst.Typ);
    W.Reg := Alloc(Dst.Typ);
    InitValue(W.Reg, Dst.Typ);
    Store(Dst, W, N);
    Exit;
  end;
  P := ElemPlace(Dst, N);
  El := P.Typ;
  Size := DelphiSize(El);
  if Size < 1 then Size := 1;
  { from the place's index (a register of its own) to Upto, the elements Count bytes hold }
  Idx := Alloc(C.TInt);
  Move(Idx, P.IdxReg, C.TInt);
  Upto := Alloc(C.TInt);
  LoadInt(Upto, Size, False);
  Code.I23x(OP_DIV_INT, Upto, Count, Upto);
  Code.I23x(OP_ADD_INT, Upto, Upto, Idx);
  D := ElemDesc(El);
  if Length(D) = 1 then
  begin
    { Value's byte in each byte of an element, as Delphi 7's memory holds it: Arrays.fill }
    R := Alloc(C.TInt);
    LoadInt(R, 255, False);
    Code.I23x(OP_AND_INT, R, Value, R);
    W := NewItem(ikValue, C.TInt);
    W.Reg := R;
    V := Load(Convert(W, C.TInt64, N, True), N).Reg;
    R := Alloc(C.TInt64);
    case Size of
      2: LoadInt(R, $0101, True);
      4: LoadInt(R, $01010101, True);
      8: LoadInt(R, $0101010101010101, True);
    else
      LoadInt(R, 1, True);
    end;
    Code.I23x(OP_MUL_LONG, V, V, R);
    case D[1] of
      'J': Invoke(OP_INVOKE_STATIC, 'Ljava/util/Arrays;->fill([JIIJ)V', [P.ObjReg, Idx, Upto, V, V + 1], 5);
      'D':
        begin
          Invoke(OP_INVOKE_STATIC, 'Ljava/lang/Double;->longBitsToDouble(J)D', [V, V + 1], 2);
          MoveResult(V, C.TDouble);
          Invoke(OP_INVOKE_STATIC, 'Ljava/util/Arrays;->fill([DIID)V', [P.ObjReg, Idx, Upto, V, V + 1], 5);
        end;
    else
      W := NewItem(ikValue, C.TInt64);
      W.Reg := V;
      R := Load(Convert(W, C.TInt, N, True), N).Reg;
      case D[1] of
        'F':
          begin
            Invoke(OP_INVOKE_STATIC, 'Ljava/lang/Float;->intBitsToFloat(I)F', [R], 1);
            MoveResult(R, C.TSingle);
          end;
        'Z':
          begin
            Done := Code.NewLabel;
            Code.I21t(OP_IF_EQZ, Scratch(R, C.TInt, 0), Done);
            LoadInt(R, 1, False);
            Code.Mark(Done);
          end;
        'B': R := Narrowed(R, OP_INT_TO_BYTE);
        'C': R := Narrowed(R, OP_INT_TO_CHAR);
      end;
      Invoke(OP_INVOKE_STATIC, 'Ljava/util/Arrays;->fill([' + D + 'II' + D + ')V', [P.ObjReg, Idx, Upto, R], 4);
    end;
    Exit;
  end;
  { strings, records, arrays, large sets: each element its first value }
  Top := Code.NewLabel;
  Done := Code.NewLabel;
  V := Alloc(El);
  Code.Mark(Top);
  Code.I22t(OP_IF_GE, Scratch(Idx, C.TInt, 0), Scratch(Upto, C.TInt, 1), Done);
  InitValue(V, El);
  Code.I23x(OP_APUT_OBJECT, V, P.ObjReg, Idx);
  Code.I22b(OP_ADD_INT_LIT8, Idx, Idx, 1);
  Code.Goto_(Top);
  Code.Mark(Done);
end;

procedure TGen.MoveMem(const Src, Dst: TItem; Count: Integer; N: Integer);
var
  S, D, W, Loc: TItem;
  Size, Num, Tmp, Idx, Top, Box: Integer;
  Loop, Done: TDexLabel;

  { the two of different types, an untyped parameter: through Delphi 7's bytes }
  function ByBytes: Boolean;
  var
    SA, DA: TDType;
  begin
    SA := Src.Typ;
    DA := Dst.Typ;
    if SA.Kind = dtArray then SA := SA.Elem;
    if DA.Kind = dtArray then DA := DA.Elem;
    Result := (Src.Typ = C.TUntyped) or (Dst.Typ = C.TUntyped) or (ElemDesc(SA) <> ElemDesc(DA)) or
      (DelphiSize(SA) <> DelphiSize(DA));
  end;

begin
  if ByBytes then
  begin
    Tmp := RefOf(Src, N, False, Box, Loc);
    Top := RefOf(Dst, N, True, Box, Loc);
    SystemCall('UMove', '(Lsystem/TPtr;Lsystem/TPtr;I)V', [Tmp, Top, Count], 3, nil);
    WriteBoxBack(Box, Loc, N);
    Exit;
  end;
  if (Src.Typ.Kind <> dtArray) and (Dst.Typ.Kind <> dtArray) and not ((Src.Kind = ikLoc) and (Src.Loc = lkArray)) and
    not ((Dst.Kind = ikLoc) and (Dst.Loc = lkArray)) then
  begin
    { whole variables of one type: Delphi 7's Move(A, B, SizeOf(A)) is a copy }
    if Compatible(Src.Typ, Dst.Typ) < 2 then Error(N, 'Move between these is not supported on Android');
    Store(Dst, Load(Src, N), N);
    Exit;
  end;
  S := ElemPlace(Src, N);
  D := ElemPlace(Dst, N);
  if ElemDesc(S.Typ) <> ElemDesc(D.Typ) then Error(N, 'Move between arrays of two types is not supported on Android');
  Size := DelphiSize(S.Typ);
  if Size < 1 then Size := 1;
  Num := Alloc(C.TInt);
  LoadInt(Num, Size, False);
  Code.I23x(OP_DIV_INT, Num, Count, Num);
  if S.Typ.Kind <> dtRecord then
  begin
    { System.arraycopy: overlapping ranges too }
    Invoke(OP_INVOKE_STATIC, 'Ljava/lang/System;->arraycopy(Ljava/lang/Object;ILjava/lang/Object;II)V',
      [S.ObjReg, S.IdxReg, D.ObjReg, D.IdxReg, Num], 5);
    Exit;
  end;
  { records are values: copies, through a copy of the range (the ranges may overlap) }
  Tmp := Alloc(nil);
  Top := Alloc(C.TInt);
  Code.I23x(OP_ADD_INT, Top, S.IdxReg, Num);
  Invoke(OP_INVOKE_STATIC, 'Ljava/util/Arrays;->copyOfRange([Ljava/lang/Object;II)[Ljava/lang/Object;',
    [S.ObjReg, S.IdxReg, Top], 3);
  MoveResult(Tmp, TDType(nil));
  Code.I21c(OP_CHECK_CAST, Tmp, drType, '[' + ElemDesc(S.Typ));
  Idx := Alloc(C.TInt);
  LoadInt(Idx, 0, False);
  Loop := Code.NewLabel;
  Done := Code.NewLabel;
  Code.Mark(Loop);
  Code.I22t(OP_IF_GE, Scratch(Idx, C.TInt, 0), Scratch(Num, C.TInt, 1), Done);
  W := NewItem(ikLoc, S.Typ);
  W.Loc := lkArray;
  W.ObjReg := Tmp;
  W.IdxReg := Idx;
  W := Load(W, N);
  Code.I23x(OP_ADD_INT, Top, D.IdxReg, Idx);
  S := D;
  S.IdxReg := Top;
  Store(S, W, N);
  Code.I22b(OP_ADD_INT_LIT8, Idx, Idx, 1);
  Code.Goto_(Loop);
  Code.Mark(Done);
end;

{ a register's first value: '' for strings, a static array made, zero or nil else }
procedure TGen.InitValue(Reg: Integer; Typ: TDType);
var
  R, B: Integer;
begin
  if not Emit then Exit;
  if Typ.IsBigSet then
  begin
    Move(Reg, SystemCall('SetNew', '()Ljava/util/BitSet;', [], 0, Typ), Typ);
    Exit;
  end;
  case Typ.Kind of
    dtString: Code.I21c(OP_CONST_STRING, Reg, drString, '');
    dtArray: AllocArray(Reg, Typ);
    dtRecord:
      begin
        Code.I21c(OP_NEW_INSTANCE, Reg, drType, Typ.Desc);
        Invoke(OP_INVOKE_DIRECT, Typ.Desc + '-><init>()V', [Reg], 1);
      end;
    { a file variable: its TFileVar - a typed file's record size Delphi 7's, an untyped file's block 128 bytes }
    dtFile:
      begin
        R := Alloc(C.TInt);
        if Typ.IsText then LoadInt(R, 0, False)
        else if Typ.Elem <> nil then LoadInt(R, DelphiSize(Typ.Elem), False)
        else LoadInt(R, 128, False);
        B := Alloc(C.TBool);
        LoadInt(B, Ord(Typ.IsText), False);
        Move(Reg, SystemCall('FileNew', '(IZ)Lsystem/TFileVar;', [R, B], 2, Typ), Typ);
      end;
  else
    if Typ.IsWide then LoadInt(Reg, 0, True) else LoadInt(Reg, 0, False);
  end;
end;

procedure TGen.InitGlobal(S: TDSym);
var
  It, V: TItem;
  R: Integer;
begin
  if (S.AliasOf <> nil) or S.IsThreadVar then Exit;
  if S.Boxed and Emit then
  begin
    { the box first, its value the type's initial one: what follows reaches the variable through it }
    R := Alloc(S.Typ);
    InitValue(R, S.Typ);
    Code.I21c(OP_SPUT_OBJECT, BoxOf(R, S.Typ, True), drField, UnitDescOf(C, S.UnitName) + '->' + S.JavaName + ':' +
      VarDesc(S));
  end;
  It := SymItem(S, -1);
  if (S.Default >= 0) and (NodeKind(S.Default) in [pnRecordValue, pnArrayValue]) then
  begin
    { a structured constant: the array or record made, then its elements and fields }
    if Emit and not S.Boxed then
    begin
      R := Alloc(S.Typ);
      InitValue(R, S.Typ);
      Code.I21c(OP_SPUT_OBJECT, R, drField, It.FieldRef);
    end;
    StructValue(It, S.Typ, S.Default);
    Exit;
  end;
  if S.Default >= 0 then
  begin
    V := Expr(S.Default, S.Typ);
    Store(It, V, S.Default);
    Exit;
  end;
  if NeedsInit(S.Typ) and not S.Boxed then
  begin
    R := Alloc(S.Typ);
    InitValue(R, S.Typ);
    Code.I21c(OP_SPUT_OBJECT, R, drField, It.FieldRef);
  end;
end;

procedure TGen.StructValue(const Dst: TItem; Typ: TDType; N: Integer);
var
  K, Pos: Integer;
  Obj, Slot: TItem;
  F: TDSym;
  Name: string;
begin
  if (Dst.Kind = ikLoc) and (Dst.Loc = lkBytes) then
  begin
    { a value in a record's bytes: made in an object of its own, then written there }
    Slot := NewItem(ikLoc, Typ);
    Slot.Loc := lkReg;
    if Emit then
    begin
      Slot.Reg := Alloc(Typ);
      InitValue(Slot.Reg, Typ);
    end;
    StructValue(Slot, Typ, N);
    Slot.Kind := ikValue;
    Store(Dst, Slot, N);
    Exit;
  end;
  if NodeKind(N) = pnArrayValue then
  begin
    if Typ.Kind <> dtArray then Error(N, 'Array type required');
    if Emit then Obj := Load(Dst, N);
    Pos := 0;
    K := T.Nodes[N].Child;
    while K >= 0 do
    begin
      if Pos > Typ.High - Typ.Low then Error(K, 'Number of elements differs from declaration');
      Slot := NewItem(ikLoc, Typ.Elem);
      Slot.Loc := lkArray;
      if Emit then
      begin
        Slot.ObjReg := Obj.Reg;
        Slot.IdxReg := Alloc(C.TInt);
        LoadInt(Slot.IdxReg, Pos, False);
      end;
      if NodeKind(K) in [pnArrayValue, pnRecordValue] then StructValue(Slot, Typ.Elem, K)
      else Store(Slot, Expr(K, Typ.Elem), K);
      Inc(Pos);
      K := T.Nodes[K].Next;
    end;
    if Pos <> Typ.High - Typ.Low + 1 then Error(N, 'Number of elements differs from declaration');
  end
  else
  begin
    if Typ.Kind <> dtRecord then Error(N, 'Record type required');
    if Emit then Obj := Load(Dst, N) else Obj := NewItem(ikValue, Typ);
    K := T.Nodes[N].Child;
    while K >= 0 do
    begin
      Name := TokStr(T.Nodes[K].First);
      F := Typ.Members.FindHere(Name);
      if (F = nil) or not (F.Kind in [dsField, dsVarField]) then
        Error(K, Format('Undeclared identifier: ''%s''', [Name]));
      Slot := MemberItem(F, Obj.Reg);
      if NodeKind(Child(K, 0)) in [pnArrayValue, pnRecordValue] then StructValue(Slot, F.Typ, Child(K, 0))
      else Store(Slot, Expr(Child(K, 0), F.Typ), Child(K, 0));
      K := T.Nodes[K].Next;
    end;
  end;
end;

{ a constructor of a class whose root is a Java class - a Java constructor (<init>): the class's fields set first (a
  constructor may set its own class's fields before its ancestor's runs), then, when its body has no inherited, the
  ancestor's constructor without parameters; with inherited, its call is the ancestor's <init>, and nothing may use the
  object before it, as in Java }
procedure TGen.JavaConstructorStart(S: TDSym);
var
  K: Integer;
  A: TDType;
  Y: TDSym;
  Found: Boolean;
begin
  InitFields(SelfType, SelfReg);
  for K := T.Nodes[S.Body].First to T.Nodes[S.Body].Last do
    if (Tok(K).Kind = tkKeyword) and (Tok(K).Keyword = kwInherited) then Exit;
  { the ancestor's constructor without parameters: its own or one it forwards }
  Found := False;
  A := SelfType.Parent;
  while (A <> nil) and not Found do
  begin
    Y := FindMember(A, 'Create');
    while (Y <> nil) and not Found do
    begin
      Found := (Y.Kind = dsRoutine) and (rfConstructor in Y.Flags) and (Y.Proto = '()V');
      Y := Y.Overloads;
    end;
    if not A.IsJava then A := A.Parent else Break;
  end;
  if not Found then
    Error(S.Body, Format('''%s'' has no constructor without parameters: call inherited Create(...) first',
      [SelfType.Parent.Name]));
  Invoke(OP_INVOKE_DIRECT, SelfType.Parent.Desc + '-><init>()V', [SelfReg], 1);
end;

procedure TGen.InitFields(T: TDType; ObjReg: Integer);
var
  I: Integer;
  S: TDSym;
begin
  for I := 0 to T.Members.Count - 1 do
  begin
    S := T.Members.Item(I);
    if S.Kind = dsField then InitField(S, ObjReg);
  end;
end;

procedure TGen.InitField(F: TDSym; ObjReg: Integer);
var
  R: Integer;
begin
  if not NeedsInit(F.Typ) and not F.Boxed then Exit;
  R := Alloc(F.Typ);
  InitValue(R, F.Typ);
  { a field whose address is taken holds a box, made with the object }
  if F.Boxed then R := BoxOf(R, F.Typ, True);
  Code.I22c(OP_IPUT_OBJECT, Scratch(R, nil, 1), Scratch(ObjReg, nil, 0), drField,
    F.Owner.Desc + '->' + F.JavaName + ':' + VarDesc(F));
end;

procedure TGen.DeclareLocals(N: Integer);
var
  D: TDecl;
  K, I: Integer;
  L: TList;
  S: TDSym;
begin
  D := TDecl.Create;
  L := TList.Create;
  try
    D.C := C;
    D.U := U;
    D.T := T;
    D.Scope := Locals;
    D.InImpl := True;
    K := T.Nodes[N].Child;
    while K >= 0 do
    begin
      { its constants and types are declared already: U.LocalScopes, before the code }
      case NodeKind(K) of
        pnVar: D.DeclVar(K, L, vpLocal);
        pnRoutine: D.DeclRoutine(K);
      end;
      K := T.Nodes[K].Next;
    end;
    for I := 0 to Locals.Count - 1 do
    begin
      S := Locals.Item(I);
      if (S.Kind = dsRoutine) and (S.Body >= 0) then
      begin
        if Routine <> nil then S.JavaName := Routine.JavaName + '$' + S.Name else S.JavaName := 'main$' + S.Name;
        if (SelfType <> nil) and (SelfReg >= 0) then S.Owner := SelfType;
        S.Outer := Routine;
        S.FrameParam := Routine <> nil;
        if Nested = nil then Nested := TList.Create;
        Nested.Add(S);
      end;
    end;
    { a variable declared absolute whose address is taken, or over another type's bytes: the variable it names in a box }
    for I := 0 to L.Count - 1 do
      if (TDSym(L[I]).AliasOf <> nil) and (NeedsBox(TDSym(L[I]).Name) or Overlays(TDSym(L[I]))) then
        AddrNames.Add(TDSym(L[I]).AliasOf.Name);
    for I := 0 to L.Count - 1 do
    begin
      S := L[I];
      if S.AliasOf <> nil then
      begin
        if NeedsBox(S.Name) and not S.AliasOf.Boxed then
          Error(S.Node, 'The address of this absolute variable is not supported on Android yet');
        Continue;
      end;
      if T.Nodes[S.Node].Child >= 0 then
        if (S.Default >= 0) then Error(S.Default, 'Cannot initialize local variables');
      S.Reg := Alloc(S.Typ);
      InitValue(S.Reg, S.Typ);
      S.Home := Routine;
      if NeedsBox(S.Name) then
      begin
        S.Reg := BoxOf(S.Reg, S.Typ, True);
        S.Boxed := True;
        { the debugger shows the box's value under the variable's name }
        if Emit then Code.StartLocal(S.Reg, S.Name + '$box', '[' + ElemDesc(S.Typ));
      end
      else if Emit then Code.StartLocal(S.Reg, S.Name, S.Typ.Desc);
    end;
  finally
    L.Free;
    D.Free;
  end;
end;

procedure TGen.Body(N: Integer);
var
  K, B: Integer;
begin
  B := -1;
  K := T.Nodes[N].Child;
  while K >= 0 do
  begin
    if NodeKind(K) = pnCompound then B := K;
    K := T.Nodes[K].Next;
  end;
  if B >= 0 then
  begin
    StmtList(B);
    EndLine := Tok(T.Nodes[B].Last).Line;
  end;
end;

procedure TGen.Finish(ResultType: TDType);
begin
  Code.Mark(ExitL);
  if EndLine > 0 then Code.Line(EndLine);
  if ResultType = nil then
    Code.I10x(OP_RETURN_VOID)
  else
    case MoveKind(ResultType) of
      0: Code.I11x(OP_RETURN, ResultReg);
      1: Code.I11x(OP_RETURN_WIDE, ResultReg);
    else
      Code.I11x(OP_RETURN_OBJECT, ResultReg);
    end;
  Code.Registers := MaxReg + ArgWords;
  Code.RemapRegisters(ArgBase, MaxReg - ArgBase);
end;

{ ---- members, with, method pointers, sets, records ----------------------------------------------------------------- }

function TGen.MemberItem(S: TDSym; ObjReg: Integer): TItem;
begin
  if S.Kind = dsVarField then
    Result := BytesItem(S, ObjReg)
  else if S.Kind in [dsField, dsProperty] then
  begin
    Result := EmptyItem;
    Result.Sym := S;
    Result.Typ := S.Typ;
    Result.Kind := ikLoc;
    Result.ObjReg := ObjReg;
    if S.Kind = dsField then
      Result := FieldItem(S, ObjReg)
    else
      Result.Loc := lkProp;
  end
  else
  begin
    Result := SymItem(S, -1);
    if S.Kind = dsRoutine then
      if rfStatic in S.Flags then Result.SelfReg := -1 else Result.SelfReg := ObjReg;
  end;
end;
function TGen.FieldItem(S: TDSym; ObjReg: Integer): TItem;
begin
  Result := EmptyItem;
  Result.Sym := S;
  Result.Typ := S.Typ;
  Result.Kind := ikLoc;
  Result.ObjReg := ObjReg;
  Result.FieldRef := S.Owner.Desc + '->' + S.JavaName + ':' + VarDesc(S);
  if not S.Boxed then
  begin
    Result.Loc := lkField;
    Exit;
  end;
  { a field whose address is taken: its box, an array of one }
  Result.Loc := lkBox;
  Result.Reg := Alloc(nil);
  if Emit then
  begin
    Code.I22c(OP_IGET_OBJECT, Dest4(Result.Reg, 1), Scratch(ObjReg, nil, 0), drField, Result.FieldRef);
    if Result.Reg > 15 then Move(Result.Reg, 2, TDType(nil));
  end;
end;

function TGen.BytesItem(S: TDSym; ObjReg: Integer): TItem;
var
  St: TDSym;
  Arr: TItem;
begin
  Result := EmptyItem;
  Result.Sym := S;
  Result.Typ := S.Typ;
  Result.Kind := ikLoc;
  Result.Loc := lkBytes;
  if not Emit then Exit;
  St := S.Owner.VarStore;
  Arr := Load(MemberItem(St, ObjReg), -1);
  Result.ObjReg := SystemCall('BytesOf', '([B)' + BBuf, [Arr.Reg], 1, C.TNil);
  Result.IdxReg := Alloc(C.TInt);
  LoadInt(Result.IdxReg, S.Offset - St.Offset, False);
end;

function TGen.BytesAt(const It: TItem; Delta, Idx: Integer; Typ: TDType): TItem;
var
  R: Integer;
begin
  Result := It;
  Result.Typ := Typ;
  Result.Sym := nil;
  if not Emit then Exit;
  R := Alloc(C.TInt);
  if Idx >= 0 then
  begin
    LoadInt(R, DelphiSize(Typ), False);
    Code.I23x(OP_MUL_INT, R, R, Idx);
    Code.I23x(OP_ADD_INT, R, R, It.IdxReg);
  end
  else
    Move(R, It.IdxReg, C.TInt);
  if Delta <> 0 then R := AddConst(R, Delta);
  Result.IdxReg := R;
end;

function TGen.SmallSetGet(BB, Off: Integer; Typ: TDType): Integer;
var
  Size, Hi, Sh: Integer;
  P: TItem;

  { Bytes (1, 2 or 4) at At, without a sign, as a long }
  function Part(At, Bytes: Integer): Integer;
  var
    V: TItem;
    PT: TDType;
    M: Integer;
  begin
    case Bytes of
      1: PT := C.TByte;
      2: PT := C.TWord;
    else
      PT := C.TInt;
    end;
    V := NewItem(ikLoc, PT);
    V.Loc := lkReg;
    V.Reg := Alloc(PT);
    GetValue(BB, At, V, PT, -1);
    V.Kind := ikValue;
    Result := Load(Convert(V, C.TInt64, -1, True), -1).Reg;
    if Bytes = 4 then
    begin
      M := Alloc(C.TInt64);
      LoadInt(M, $FFFFFFFF, True);
      Code.I23x(OP_AND_LONG, Result, Result, M);
    end;
  end;

begin
  Size := DelphiSize(Typ);
  case Size of
    1, 2, 4: Result := Part(Off, Size);
    8:
      begin
        P := NewItem(ikLoc, C.TInt64);
        P.Loc := lkReg;
        P.Reg := Alloc(C.TInt64);
        GetValue(BB, Off, P, C.TInt64, -1);
        Result := P.Reg;
      end;
  else
    { 5 to 7 bytes: the first four and the last four, which overlap }
    Result := Part(Off, 4);
    Hi := Part(AddConst(Off, Size - 4), 4);
    Sh := Alloc(C.TInt);
    LoadInt(Sh, 8 * (Size - 4), False);
    Code.I23x(OP_SHL_LONG, Hi, Hi, Sh);
    Code.I23x(OP_OR_LONG, Result, Result, Hi);
  end;
  { Delphi 7's first byte holds the elements from the element type's lowest, rounded down to a multiple of 8 }
  if Typ.Elem.Low >= 8 then
  begin
    Sh := Alloc(C.TInt);
    LoadInt(Sh, Typ.Elem.Low div 8 * 8, False);
    Code.I23x(OP_SHL_LONG, Result, Result, Sh);
  end;
end;

procedure TGen.SmallSetPut(BB, Off, Reg: Integer; Typ: TDType);
var
  Size, R, Hi, Sh: Integer;
  V: TItem;

  procedure Part(At, Bytes, Src: Integer);
  var
    W: TItem;
    PT: TDType;
  begin
    case Bytes of
      1: PT := C.TByte;
      2: PT := C.TWord;
    else
      PT := C.TInt;
    end;
    W := NewItem(ikValue, C.TInt64);
    W.Reg := Src;
    PutValue(BB, At, Convert(W, C.TInt, -1, True), PT, -1);
  end;

begin
  Size := DelphiSize(Typ);
  R := Alloc(C.TInt64);
  Move(R, Reg, C.TInt64);
  if Typ.Elem.Low >= 8 then
  begin
    Sh := Alloc(C.TInt);
    LoadInt(Sh, Typ.Elem.Low div 8 * 8, False);
    Code.I23x(OP_USHR_LONG, R, R, Sh);
  end;
  case Size of
    1, 2, 4: Part(Off, Size, R);
    8:
      begin
        V := NewItem(ikValue, C.TInt64);
        V.Reg := R;
        PutValue(BB, Off, V, C.TInt64, -1);
      end;
  else
    Part(Off, 4, R);
    Sh := Alloc(C.TInt);
    LoadInt(Sh, 8 * (Size - 4), False);
    Hi := Alloc(C.TInt64);
    Code.I23x(OP_USHR_LONG, Hi, R, Sh);
    Part(AddConst(Off, Size - 4), 4, Hi);
  end;
end;

procedure TGen.WithStmt(N: Integer);
var
  K, Cnt, Last: Integer;
  It: TItem;
begin
  Cnt := 0;
  Last := T.Nodes[N].LastChild;
  K := T.Nodes[N].Child;
  try
    while K <> Last do
    begin
      It := Expr(K, nil);
      if not (It.Typ.Kind in [dtClass, dtRecord, dtInterface]) then Error(K, 'Record, object or class type required');
      It := Load(It, K);
      if not Emit then It.Reg := 0;
      SetLength(Withs, Length(Withs) + 1);
      Withs[High(Withs)] := It;
      Inc(Cnt);
      K := T.Nodes[K].Next;
    end;
    Stmt(Last);
  finally
    SetLength(Withs, Length(Withs) - Cnt);
  end;
end;

{ a method pointer: a TMethod of the object, the class, the method's name and number of arguments }
function TGen.MethodPtr(const It: TItem; Want: TDType; N: Integer): TItem;
const
  M = 'Lsystem/TMethod;->';
var
  S: TDSym;
  R, V: Integer;
  Cls: string;
begin
  S := It.Sym;
  if rfIntrinsic in S.Flags then Error(N, 'Cannot take the address of a standard routine');
  if Want.ProcRoutine <> nil then
    while (S <> nil) and (S.ParamCount <> Want.ProcRoutine.ParamCount) do S := S.Overloads;
  if S = nil then Error(N, 'Incompatible types: the method''s parameters differ');
  Result := NewItem(ikValue, Want);
  if not Emit then Exit;
  R := Alloc(Want);
  Code.I21c(OP_NEW_INSTANCE, R, drType, 'Lsystem/TMethod;');
  Invoke(OP_INVOKE_DIRECT, 'Lsystem/TMethod;-><init>()V', [R], 1);
  V := Alloc(C.TNil);
  if (S.Owner <> nil) and not (rfStatic in S.Flags) then
  begin
    if It.SelfReg < 0 then Error(N, 'Method needs an object');
    Code.I22c(OP_IPUT_OBJECT, Scratch(It.SelfReg, C.TNil, 1), Scratch(R, C.TNil, 0), drField, M + 'Data:Ljava/lang/Object;');
  end;
  if S.Owner <> nil then Cls := S.Owner.Desc else Cls := UnitDescOf(C, S.UnitName);
  Code.I21c(OP_CONST_CLASS, V, drType, Cls);
  Code.I22c(OP_IPUT_OBJECT, Scratch(V, C.TNil, 1), Scratch(R, C.TNil, 0), drField, M + 'Cls:Ljava/lang/Class;');
  Code.I21c(OP_CONST_STRING, V, drString, S.JavaName);
  Code.I22c(OP_IPUT_OBJECT, Scratch(V, C.TNil, 1), Scratch(R, C.TNil, 0), drField, M + 'Name:Ljava/lang/String;');
  LoadInt(V, S.ParamCount, False);
  Code.I22c(OP_IPUT, Scratch(V, C.TInt, 1), Scratch(R, C.TNil, 0), drField, M + 'Count:I');
  Result.Reg := R;
end;

{ a primitive in its Java box }
function TGen.Box(const V: TItem): Integer;
var
  D, Cls: string;
begin
  D := V.Typ.Desc;
  if D[1] in ['L', '['] then
  begin
    Result := V.Reg;
    Exit;
  end;
  case D[1] of
    'Z': Cls := 'Ljava/lang/Boolean;';
    'C': Cls := 'Ljava/lang/Character;';
    'J': Cls := 'Ljava/lang/Long;';
    'D': Cls := 'Ljava/lang/Double;';
    'F': Cls := 'Ljava/lang/Float;';
  else
    Cls := 'Ljava/lang/Integer;';
  end;
  if V.Typ.IsWide then Invoke(OP_INVOKE_STATIC, Cls + '->valueOf(' + D + ')' + Cls, [V.Reg, V.Reg + 1], 2)
  else Invoke(OP_INVOKE_STATIC, Cls + '->valueOf(' + D + ')' + Cls, [V.Reg], 1);
  Result := Alloc(C.TNil);
  MoveResult(Result, C.TNil);
end;

function TGen.Unbox(Reg: Integer; Typ: TDType): Integer;
var
  D, Cls, Meth: string;
begin
  D := Typ.Desc;
  if D[1] in ['L', '['] then
  begin
    Code.I21c(OP_CHECK_CAST, Reg, drType, D);
    Result := Reg;
    Exit;
  end;
  case D[1] of
    'Z': begin Cls := 'Ljava/lang/Boolean;'; Meth := 'booleanValue'; end;
    'C': begin Cls := 'Ljava/lang/Character;'; Meth := 'charValue'; end;
    'J': begin Cls := 'Ljava/lang/Long;'; Meth := 'longValue'; end;
    'D': begin Cls := 'Ljava/lang/Double;'; Meth := 'doubleValue'; end;
    'F': begin Cls := 'Ljava/lang/Float;'; Meth := 'floatValue'; end;
  else
    Cls := 'Ljava/lang/Integer;';
    Meth := 'intValue';
  end;
  Code.I21c(OP_CHECK_CAST, Reg, drType, Cls);
  Invoke(OP_INVOKE_VIRTUAL, Cls + '->' + Meth + '()' + D, [Reg], 1);
  Result := Alloc(Typ);
  MoveResult(Result, Typ);
end;

function TGen.Pointee(Typ: TDType; N: Integer): TDType;
begin
  Result := Typ.Elem;
  if Result <> nil then Exit;
  if Typ.PointeeName <> '' then Error(N, Format('Undeclared identifier: ''%s''', [Typ.PointeeName]));
  Error(N, 'Pointer type required');
end;

{ P^ as an element of the array its TPtr holds (its A, of the pointee's element type), at its index (its I): read and
  written as any array's element - a record's fields through it, an assignment into the array }
{ P^ - or P[Delta], the element Delta (a register) after P's: an element of P's array; a view's taken from the memory
  under it first, the place remembering P to give it back after a store (Store) }
function TGen.Deref(const It: TItem; N: Integer; Delta: Integer): TItem;
const
  PtrA = 'Lsystem/TPtr;->A:Ljava/lang/Object;';
  PtrI = 'Lsystem/TPtr;->I:I';
var
  V: TItem;
  El: TDType;
  J: Integer;
begin
  if (It.Typ = nil) or (It.Typ.Kind <> dtPointer) then Error(N, 'Pointer type required');
  El := Pointee(It.Typ, N);
  V := Load(It, N);
  Result := NewItem(ikLoc, El);
  Result.Loc := lkArray;
  if not Emit then Exit;
  Result.ObjReg := Alloc(C.TNil);
  Code.I22c(OP_IGET_OBJECT, Dest4(Result.ObjReg, 1), Scratch(V.Reg, C.TNil, 0), drField, PtrA);
  if Result.ObjReg > 15 then Move(Result.ObjReg, 2, C.TNil);
  Code.I21c(OP_CHECK_CAST, Result.ObjReg, drType, '[' + ElemDesc(El));
  Result.IdxReg := Alloc(C.TInt);
  Code.I22c(OP_IGET, Dest4(Result.IdxReg, 1), Scratch(V.Reg, C.TNil, 0), drField, PtrI);
  if Result.IdxReg > 15 then Move(Result.IdxReg, 2, C.TInt);
  if Delta >= 0 then
  begin
    J := Alloc(C.TInt);
    Code.I23x(OP_ADD_INT, J, Result.IdxReg, Delta);
    Result.IdxReg := J;
  end;
  if Marshallable(El) then
  begin
    Result.PtrReg := V.Reg;
    Result.PtrIdx := Result.IdxReg;
    ViewSync(V.Reg, Result.IdxReg, False);
  end;
end;

{ a view's element Idx of the pointer in PtrReg taken from the memory under it (Push: given back to it) - nothing for a
  pointer that is no view (its Src nil) }
procedure TGen.ViewSync(PtrReg, IdxReg: Integer; Push: Boolean);
var
  R: Integer;
  L: TDexLabel;
begin
  if not Emit or (PtrReg < 0) then Exit;
  R := Alloc(C.TNil);
  Code.I22c(OP_IGET_OBJECT, Dest4(R, 1), Scratch(PtrReg, C.TNil, 0), drField, 'Lsystem/TPtr;->Src:Lsystem/TPtr;');
  if R > 15 then Move(R, 2, C.TNil);
  L := Code.NewLabel;
  Code.I21t(OP_IF_EQZ, R, L);
  if Push then SystemCall('PtrPush', '(Lsystem/TPtr;I)V', [PtrReg, IdxReg], 2, nil)
  else SystemCall('PtrPull', '(Lsystem/TPtr;I)V', [PtrReg, IdxReg], 2, nil);
  Code.Mark(L);
end;

{ a pointer of type F taken as one of type Typ needs a view of its bytes: Typ's pointee has Delphi 7's bytes, and F's is
  another type's - or not known (an untyped pointer: decided when it runs, by what it points at) }
function TGen.NeedsView(F, Typ: TDType; N: Integer): Boolean;
var
  A, B: TDType;
begin
  Result := False;
  if Typ.Elem = nil then Exit;
  B := Pointee(Typ, N);
  if not Marshallable(B) then Exit;
  if (F.Kind <> dtPointer) or (F.Elem = nil) then
  begin
    Result := True;
    Exit;
  end;
  A := Pointee(F, N);
  { an object type's descendant: the same object, its virtual methods its own }
  if A.ObjectType and B.ObjectType then
    while A <> nil do
    begin
      if A = B then Exit;
      A := A.Parent;
    end;
  A := Pointee(F, N);
  Result := (A <> B) and ((ElemDesc(A) <> ElemDesc(B)) or (DelphiSize(A) <> DelphiSize(B)));
end;

{ the pointer It as one of type Typ (PInteger(@Bytes), PRec(P) of an untyped P): itself when it points at elements of
  Typ's pointee, else a view of its bytes - a new array of the pointee's type, filled from them (System's _PtrView) }
function TGen.PtrView(const It: TItem; Typ: TDType; N: Integer): TItem;
var
  V: TItem;
  El: TDType;
  D, Sz, Len, A, R: Integer;
  Done: TDexLabel;
begin
  Result := NewItem(ikValue, Typ);
  if not Emit then Exit;
  El := Pointee(Typ, N);
  V := Load(It, N);
  Result.Reg := Alloc(Typ);
  Move(Result.Reg, V.Reg, Typ);
  D := Alloc(C.TStr);
  Code.I21c(OP_CONST_STRING, D, drString, '[' + ElemDesc(El));
  Sz := Alloc(C.TInt);
  LoadInt(Sz, DelphiSize(El), False);
  Len := SystemCall('PtrViewLen', '(Lsystem/TPtr;Ljava/lang/String;I)I', [Result.Reg, D, Sz], 3, C.TInt);
  Done := Code.NewLabel;
  Code.I21t(OP_IF_LTZ, Scratch(Len, C.TInt, 0), Done);
  A := Alloc(nil);
  NewElems(A, Len, '[' + ElemDesc(El), El);
  R := SystemCall('PtrView', '(Lsystem/TPtr;Ljava/lang/Object;I)Lsystem/TPtr;', [Result.Reg, A, Sz], 3, Typ);
  Move(Result.Reg, R, Typ);
  Code.Mark(Done);
end;

{ Base, a variable in its box, read as type Typ (absolute over another type's bytes): P^ of a view of the box }
function TGen.Overlay(const Base: TItem; Typ: TDType; N: Integer): TItem;
var
  P: TItem;
  PT: TDType;
  Z: Integer;
begin
  if (Base.Kind <> ikLoc) or (Base.Loc <> lkBox) then
    Error(N, 'absolute over a parameter of another type is not supported on Android');
  PT := C.NewType(dtPointer, '', 'Lsystem/TPtr;');
  PT.Elem := Typ;
  P := NewItem(ikValue, PT);
  if Emit then
  begin
    Z := Alloc(C.TInt);
    LoadInt(Z, 0, False);
    P.Reg := SizedPtr(Base.Reg, Z, Base.Typ, PT);
  end;
  Result := Deref(PtrView(P, PT, N), N);
end;

{ a pointer (of type PT) to element Idx of the array Arr, whose elements are Typ's, in Delphi 7's size for Move, FillChar,
  CompareMem and views - a reference's (a string, a dynamic array, an object) its 4 bytes, the handle Integer(Obj) gives }
function TGen.SizedPtr(Arr, Idx: Integer; Typ, PT: TDType): Integer;
var
  R: Integer;
begin
  if IsReference(Typ) then
    Result := SystemCall('PtrRef', '(Ljava/lang/Object;I)Lsystem/TPtr;', [Arr, Idx], 2, PT)
  else
  begin
    R := Alloc(C.TInt);
    LoadInt(R, DelphiSize(Typ), False);
    Result := SystemCall('PtrSized', '(Ljava/lang/Object;II)Lsystem/TPtr;', [Arr, Idx, R], 3, PT);
  end;
end;

{ ---- files: Delphi 7's layout in a ByteBuffer, Read / Write, BlockRead / BlockWrite, the I/O checks ---------------- }


{ a type that has Delphi 7's bytes - in a typed file, in a record's variant part: ordinals, numbers, sets, records and
  static arrays of them (a string, an object, a pointer never) }
function Marshallable(T: TDType): Boolean;
var
  I: Integer;
  S: TDSym;
begin
  Result := False;
  if T = nil then Exit;
  case T.Kind of
    dtInt, dtInt64, dtBool, dtChar, dtEnum, dtFloat, dtSet: Result := True;
    dtArray: Result := Marshallable(T.Elem);
    dtRecord:
      begin
        { an object's ancestors' fields too }
        Result := (T.Members <> nil) and ((T.Parent = nil) or Marshallable(T.Parent));
        if Result then
          for I := 0 to T.Members.Count - 1 do
          begin
            S := T.Members.Item(I);
            if (S.Kind = dsField) and not Marshallable(S.Typ) then Result := False;
          end;
      end;
  end;
end;

{ S, a variable declared absolute, reads the bytes of the variable it names as another type's (B: array[0..3] of Byte
  absolute I): through a view of that variable's box - not an object over an object, nor a type of the same bytes }
function Overlays(S: TDSym): Boolean;
var
  A, B: TDType;
begin
  Result := False;
  if S.AliasOf = nil then Exit;
  A := S.Typ;
  B := S.AliasOf.Typ;
  if (A = B) or not (Marshallable(A) and Marshallable(B)) then Exit;
  Result := (ElemDesc(A) <> ElemDesc(B)) or (DelphiSize(A) <> DelphiSize(B));
end;

{ a value whose bytes in Delphi 7 are a pointer: a string, a dynamic array, an object, a class, a pointer }
function IsReference(T: TDType): Boolean;
begin
  Result := (T <> nil) and (T.Kind in [dtDynArray, dtString, dtClass, dtInterface, dtClassRef, dtPointer, dtNil]);
end;

{ a variant part's field's kind for the debugger, which reads it from the part's bytes: S / U a signed / unsigned integer,
  Z a Boolean, C a Char, E an enumeration's ordinal, F / D a floating-point number, X other bytes - and its size }
function VarFieldKind(T: TDType): string;
var
  K: Char;
begin
  case T.Kind of
    dtInt: if T.Low < 0 then K := 'S' else K := 'U';
    dtInt64: K := 'S';
    dtBool: K := 'Z';
    dtChar: K := 'C';
    dtEnum: K := 'E';
    dtFloat: if DelphiSize(T) = 4 then K := 'F' else K := 'D';
  else
    K := 'X';
  end;
  Result := K + IntToStr(DelphiSize(T));
end;

function TGen.AddConst(Reg, Delta: Integer): Integer;
begin
  Result := Alloc(C.TInt);
  LoadInt(Result, Delta, False);
  Code.I23x(OP_ADD_INT, Result, Reg, Result);
end;

function TGen.Narrowed(Reg: Integer; Op: Byte): Integer;
begin
  Result := Alloc(C.TInt);
  Code.I12x(Op, 0, Scratch(Reg, C.TInt, 1));
  Move(Result, 0, C.TInt);
end;

procedure TGen.PutValue(BB, Off: Integer; const V: TItem; Typ: TDType; N: Integer);
var
  R: TItem;
  Size, Base: Integer;
begin
  if not Marshallable(Typ) then Error(N, Format('Type ''%s'' cannot be in a file on Android', [Typ.DisplayName]));
  if not Emit then Exit;
  case Typ.Kind of
    dtRecord:
      begin
        R := Load(V, N);
        Invoke(OP_INVOKE_VIRTUAL, Typ.Desc + '->$put(' + BBuf + 'I)V', [R.Reg, BB, Off], 3);
      end;
    dtArray:
      begin
        R := Load(V, N);
        ElemLoop(BB, Off, R.Reg, Typ, True, N);
      end;
    dtInt64:
      begin
        R := Load(V, N);
        Invoke(OP_INVOKE_VIRTUAL, BBuf + '->putLong(IJ)' + BBuf, [BB, Off, R.Reg, R.Reg + 1], 4);
      end;
    dtFloat:
      begin
        R := Load(V, N);
        if Typ.Bits = 32 then Invoke(OP_INVOKE_VIRTUAL, BBuf + '->putFloat(IF)' + BBuf, [BB, Off, R.Reg], 3)
        else Invoke(OP_INVOKE_VIRTUAL, BBuf + '->putDouble(ID)' + BBuf, [BB, Off, R.Reg, R.Reg + 1], 4);
      end;
    dtSet:
      begin
        R := Load(V, N);
        if Typ.IsBigSet then
        begin
          Size := Alloc(C.TInt);
          LoadInt(Size, DelphiSize(Typ), False);
          Base := Alloc(C.TInt);
          LoadInt(Base, Typ.Elem.Low div 8 * 8, False);
          SystemCall('SetPut', '(' + BBuf + 'ILjava/util/BitSet;II)V', [BB, Off, R.Reg, Size, Base], 5, nil);
        end
        else
          SmallSetPut(BB, Off, R.Reg, Typ);
      end;
  else
    R := Load(V, N);
    case DelphiSize(Typ) of
      1: Invoke(OP_INVOKE_VIRTUAL, BBuf + '->put(IB)' + BBuf, [BB, Off, Narrowed(R.Reg, OP_INT_TO_BYTE)], 3);
      2: Invoke(OP_INVOKE_VIRTUAL, BBuf + '->putShort(IS)' + BBuf, [BB, Off, Narrowed(R.Reg, OP_INT_TO_SHORT)], 3);
    else
      Invoke(OP_INVOKE_VIRTUAL, BBuf + '->putInt(II)' + BBuf, [BB, Off, R.Reg], 3);
    end;
  end;
end;

procedure TGen.GetValue(BB, Off: Integer; const Dst: TItem; Typ: TDType; N: Integer);
var
  V, R: TItem;
  Mask, Size, Base: Integer;
begin
  if not Marshallable(Typ) then Error(N, Format('Type ''%s'' cannot be in a file on Android', [Typ.DisplayName]));
  if not Emit then Exit;
  V := NewItem(ikValue, Typ);
  case Typ.Kind of
    dtRecord:
      begin
        { the record read into its own object }
        R := Load(Dst, N);
        Invoke(OP_INVOKE_VIRTUAL, Typ.Desc + '->$get(' + BBuf + 'I)V', [R.Reg, BB, Off], 3);
        Exit;
      end;
    dtArray:
      begin
        R := Load(Dst, N);
        ElemLoop(BB, Off, R.Reg, Typ, False, N);
        Exit;
      end;
    dtInt64:
      begin
        Invoke(OP_INVOKE_VIRTUAL, BBuf + '->getLong(I)J', [BB, Off], 2);
        V.Reg := Alloc(Typ);
        MoveResult(V.Reg, Typ);
      end;
    dtFloat:
      begin
        if Typ.Bits = 32 then Invoke(OP_INVOKE_VIRTUAL, BBuf + '->getFloat(I)F', [BB, Off], 2)
        else Invoke(OP_INVOKE_VIRTUAL, BBuf + '->getDouble(I)D', [BB, Off], 2);
        V.Reg := Alloc(Typ);
        MoveResult(V.Reg, Typ);
      end;
    dtSet:
      if Typ.IsBigSet then
      begin
        Size := Alloc(C.TInt);
        LoadInt(Size, DelphiSize(Typ), False);
        Base := Alloc(C.TInt);
        LoadInt(Base, Typ.Elem.Low div 8 * 8, False);
        V.Reg := SystemCall('SetGet', '(' + BBuf + 'III)Ljava/util/BitSet;', [BB, Off, Size, Base], 4, Typ);
      end
      else
        V.Reg := SmallSetGet(BB, Off, Typ);
  else
    V.Reg := Alloc(C.TInt);
    case DelphiSize(Typ) of
      1: Invoke(OP_INVOKE_VIRTUAL, BBuf + '->get(I)B', [BB, Off], 2);
      2: Invoke(OP_INVOKE_VIRTUAL, BBuf + '->getShort(I)S', [BB, Off], 2);
    else
      Invoke(OP_INVOKE_VIRTUAL, BBuf + '->getInt(I)I', [BB, Off], 2);
    end;
    MoveResult(V.Reg, C.TInt);
    { a byte or word without its sign: Byte, Word, Char, an enumeration, Boolean }
    if (DelphiSize(Typ) < 4) and (Typ.Unsigned or (Typ.Kind in [dtChar, dtEnum, dtBool])) then
    begin
      Mask := Alloc(C.TInt);
      if DelphiSize(Typ) = 1 then LoadInt(Mask, $FF, False) else LoadInt(Mask, $FFFF, False);
      if Typ.Kind = dtBool then LoadInt(Mask, 1, False);
      Code.I23x(OP_AND_INT, V.Reg, V.Reg, Mask);
    end;
    if Typ.Kind = dtChar then V.Reg := Narrowed(V.Reg, OP_INT_TO_CHAR);
  end;
  Store(Dst, V, N);
end;

{ a static array's elements one after another from Off: a loop over its Java array Arr }
procedure TGen.ElemLoop(BB, Off, Arr: Integer; Typ: TDType; Put: Boolean; N: Integer);
var
  Idx, Count, One, ElemOff, Size, Mark: Integer;
  Top, Done: TDexLabel;
  E: TItem;
begin
  Size := DelphiSize(Typ.Elem);
  Idx := Alloc(C.TInt);
  LoadInt(Idx, 0, False);
  Count := Alloc(C.TInt);
  LoadInt(Count, Typ.High - Typ.Low + 1, False);
  One := Alloc(C.TInt);
  LoadInt(One, 1, False);
  Top := Code.NewLabel;
  Done := Code.NewLabel;
  Code.Mark(Top);
  Code.I22t(OP_IF_GE, Scratch(Idx, C.TInt, 0), Scratch(Count, C.TInt, 1), Done);
  Mark := NextReg;
  ElemOff := Alloc(C.TInt);
  LoadInt(ElemOff, Size, False);
  Code.I23x(OP_MUL_INT, ElemOff, ElemOff, Idx);
  Code.I23x(OP_ADD_INT, ElemOff, ElemOff, Off);
  E := NewItem(ikLoc, Typ.Elem);
  E.Loc := lkArray;
  E.ObjReg := Arr;
  E.IdxReg := Idx;
  if Put then PutValue(BB, ElemOff, E, Typ.Elem, N) else GetValue(BB, ElemOff, E, Typ.Elem, N);
  Release(Mark);
  Code.I23x(OP_ADD_INT, Idx, Idx, One);
  Code.Goto_(Top);
  Code.Mark(Done);
end;

function TGen.ArgsText(Args: TList; From: Integer): TItem;
var
  I, Mark: Integer;
  A: TItem;
begin
  Result := NewItem(ikValue, C.TStr);
  Result.Reg := Alloc(C.TStr);
  Code.I21c(OP_CONST_STRING, Result.Reg, drString, '');
  for I := From to Args.Count - 1 do
  begin
    Mark := NextReg;
    A := ToStr(Expr(Integer(Args[I]), nil), Integer(Args[I]));
    Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_StrCat(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;',
      [Result.Reg, A.Reg], 2);
    MoveResult(Result.Reg, C.TStr);
    Release(Mark);
  end;
end;

procedure TGen.IOCheck;
var
  I, Tk: Integer;
  On: Boolean;
  D: string;
begin
  if not Emit then Exit;
  { the switch where the statement begins: the last $I+ / $I- or $IOCHECKS ON / OFF before it }
  if CurStmt >= 0 then Tk := T.Nodes[CurStmt].First else Tk := MaxInt;
  On := True;
  for I := 0 to T.DirectiveCount - 1 do
    if T.Directives[I].Token <= Tk then
    begin
      D := UpperCase(T.Directives[I].Name);
      if D = 'I' then On := Trim(T.Directives[I].Arg) <> '-'
      else if D = 'IOCHECKS' then On := not SameText(Trim(T.Directives[I].Arg), 'OFF');
    end;
  if On then SystemCall('IOCheck', '()V', [], 0, nil);
end;

procedure TGen.FileWrite(const F: TItem; Args: TList; Line: Boolean);
var
  I, Size, Off, BB: Integer;
  V, A: TItem;
  Elem: TDType;
begin
  if F.Typ.IsText then
  begin
    V := ArgsText(Args, 1);
    if Line then SystemCall('FileWriteln', '(Lsystem/TFileVar;Ljava/lang/String;)V', [F.Reg, V.Reg], 2, nil)
    else SystemCall('FileWrite', '(Lsystem/TFileVar;Ljava/lang/String;)V', [F.Reg, V.Reg], 2, nil);
  end
  else
  begin
    { a typed file: each value a record of its type in Delphi 7's layout }
    Elem := F.Typ.Elem;
    if (Elem = nil) or Line then Error(Integer(Args[0]), 'Write and Writeln of an untyped file: BlockWrite');
    for I := 1 to Args.Count - 1 do
    begin
      A := Convert(Expr(Integer(Args[I]), Elem), Elem, Integer(Args[I]), False);
      Size := Alloc(C.TInt);
      LoadInt(Size, DelphiSize(Elem), False);
      BB := SystemCall('Bytes', '(I)' + BBuf, [Size], 1, C.TNil);
      Off := Alloc(C.TInt);
      LoadInt(Off, 0, False);
      PutValue(BB, Off, A, Elem, Integer(Args[I]));
      SystemCall('FileWriteRec', '(Lsystem/TFileVar;' + BBuf + ')V', [F.Reg, BB], 2, nil);
    end;
  end;
  IOCheck;
end;

procedure TGen.FileRead(const F: TItem; Args: TList; Line: Boolean);
var
  I, Size, Off, BB, Strict: Integer;
  A, V: TItem;
  Elem: TDType;
begin
  for I := 1 to Args.Count - 1 do
  begin
    A := Expr(Integer(Args[I]), nil);
    if A.Kind <> ikLoc then Error(Integer(Args[I]), 'Variable required');
    if F.Typ.IsText then
    begin
      { a text file: a number, a word up to the line's end, a character - by the variable's type }
      case A.Typ.Kind of
        dtInt, dtInt64:
          begin
            V := NewItem(ikValue, C.TInt64);
            V.Reg := SystemCall('ReadInt', '(Lsystem/TFileVar;)J', [F.Reg], 1, C.TInt64);
          end;
        dtFloat:
          begin
            V := NewItem(ikValue, C.TDouble);
            V.Reg := SystemCall('ReadFloat', '(Lsystem/TFileVar;)D', [F.Reg], 1, C.TDouble);
          end;
        dtString:
          begin
            V := NewItem(ikValue, C.TStr);
            V.Reg := SystemCall('ReadStr', '(Lsystem/TFileVar;)Ljava/lang/String;', [F.Reg], 1, C.TStr);
          end;
        dtChar:
          begin
            V := NewItem(ikValue, C.TChar);
            V.Reg := SystemCall('ReadChar', '(Lsystem/TFileVar;)C', [F.Reg], 1, C.TChar);
          end;
      else
        Error(Integer(Args[I]), Format('Cannot read a value of type ''%s'' from a text file', [A.Typ.DisplayName]));
      end;
      Store(A, Convert(V, A.Typ, Integer(Args[I]), True), Integer(Args[I]));
    end
    else
    begin
      Elem := F.Typ.Elem;
      if Elem = nil then Error(Integer(Args[0]), 'Read and Readln of an untyped file: BlockRead');
      Size := Alloc(C.TInt);
      LoadInt(Size, DelphiSize(Elem), False);
      Strict := Alloc(C.TBool);
      LoadInt(Strict, 1, False);
      BB := SystemCall('FileReadRec', '(Lsystem/TFileVar;IZ)' + BBuf, [F.Reg, Size, Strict], 3, C.TNil);
      Off := Alloc(C.TInt);
      LoadInt(Off, 0, False);
      GetValue(BB, Off, A, Elem, Integer(Args[I]));
    end;
  end;
  if Line then
    if F.Typ.IsText then SystemCall('Readln', '(Lsystem/TFileVar;)V', [F.Reg], 1, nil)
    else Error(Integer(Args[0]), 'Readln of a typed file');
  IOCheck;
end;

{ BlockRead / BlockWrite(F, Buf, Count[, Done]): Count records of the file's size (Reset(F, 1): bytes) - into or out of
  Buf: an array of Byte as its bytes, any other variable in Delphi 7's layout; Done the records moved (a short read is no
  error then) }
procedure TGen.BlockIO(Args: TList; IsRead: Boolean);
var
  F, Buf, Cnt, V: TItem;
  RecSize, Size, Zero, BB, Strict, Arr: Integer;
begin
  F := Expr(Integer(Args[0]), nil);
  if F.Typ.Kind <> dtFile then Error(Integer(Args[0]), 'File type required');
  Buf := Expr(Integer(Args[1]), nil);
  if Buf.Kind <> ikLoc then Error(Integer(Args[1]), 'Variable required');
  Cnt := Convert(Expr(Integer(Args[2]), C.TInt), C.TInt, Integer(Args[2]), False);
  if not Emit then Exit;
  F := Load(F, Integer(Args[0]));
  Cnt := Load(Cnt, Integer(Args[2]));
  RecSize := Alloc(C.TInt);
  Code.I22c(OP_IGET, Dest4(RecSize, 1), Scratch(F.Reg, C.TNil, 0), drField, 'Lsystem/TFileVar;->RecSize:I');
  if RecSize > 15 then Move(RecSize, 2, C.TInt);
  Size := Alloc(C.TInt);
  Code.I23x(OP_MUL_INT, Size, Cnt.Reg, RecSize);
  Zero := Alloc(C.TInt);
  LoadInt(Zero, 0, False);
  Arr := -1;
  if (Buf.Typ.Kind in [dtArray, dtDynArray]) and (Buf.Typ.Elem <> nil) and (ElemDesc(Buf.Typ.Elem) = 'B') then
    Arr := Load(Buf, Integer(Args[1])).Reg;
  if IsRead then
  begin
    Strict := Alloc(C.TBool);
    LoadInt(Strict, Ord(Args.Count = 3), False);
    BB := SystemCall('FileReadRec', '(Lsystem/TFileVar;IZ)' + BBuf, [F.Reg, Size, Strict], 3, C.TNil);
    if Arr >= 0 then Invoke(OP_INVOKE_VIRTUAL, BBuf + '->get([BII)' + BBuf, [BB, Arr, Zero, Size], 4)
    else GetValue(BB, Zero, Buf, Buf.Typ, Integer(Args[1]));
  end
  else
  begin
    BB := SystemCall('Bytes', '(I)' + BBuf, [Size], 1, C.TNil);
    if Arr >= 0 then Invoke(OP_INVOKE_VIRTUAL, BBuf + '->put([BII)' + BBuf, [BB, Arr, Zero, Size], 4)
    else PutValue(BB, Zero, Buf, Buf.Typ, Integer(Args[1]));
    SystemCall('FileWriteRec', '(Lsystem/TFileVar;' + BBuf + ')V', [F.Reg, BB], 2, nil);
  end;
  if Args.Count = 4 then
  begin
    V := NewItem(ikValue, C.TInt);
    V.Reg := SystemCall('BlockCount', '()I', [], 0, C.TInt);
    Store(Expr(Integer(Args[3]), nil), V, Integer(Args[3]));
  end;
  IOCheck;
end;

function TGen.DefaultArg(P: TDSym): TItem;
var
  I: Integer;
  SaveU: TDroidUnit;
  SaveT: TPasCheck;
begin
  SaveU := U;
  SaveT := T;
  if not SameText(P.UnitName, U.Name) and C.FUnits.Find(P.UnitName, I) then
  begin
    U := TDroidUnit(C.FUnits.Objects[I]);
    T := U.Tree;
  end;
  try
    Result := Load(Convert(Expr(P.Default, P.Typ), P.Typ, P.Default, False), P.Default);
  finally
    U := SaveU;
    T := SaveT;
  end;
end;

{ the box of var argument NArg for parameter P: the variable's own when it lives in one (Box -1), else a new array of
  one with its value (none for out) - Box and Loc, which VarArgBack writes back after the call }
function TGen.VarArgBox(NArg: Integer; P: TDSym; var Box: Integer; var Loc: TItem): Integer;
var
  A: TItem;
begin
  Box := -1;
  if P.Untyped then
  begin
    { an untyped parameter: a pointer to the argument }
    A := Expr(NArg, nil);
    Result := RefOf(A, NArg, P.Mode <> pmConst, Box, Loc);
    Exit;
  end;
  A := Expr(NArg, P.Typ);
  if A.Kind <> ikLoc then Error(NArg, 'Constant object cannot be passed as var parameter');
  if A.Loc = lkBox then
  begin
    Result := A.Reg;
    Exit;
  end;
  Loc := A;
  { an out parameter starts empty - but a record or a static array is the variable's own, whose parts the routine
    writes, as in Delphi 7 }
  if (P.Mode <> pmOut) or (P.Typ.Kind in [dtRecord, dtArray]) then Box := BoxOf(Load(A, NArg).Reg, P.Typ, True)
  else Box := BoxOf(-1, P.Typ, False);
  Result := Box;
end;

function TGen.RefOf(const A: TItem; N: Integer; WriteBack: Boolean; var Box: Integer; var Loc: TItem): Integer;
var
  Arr, Idx: Integer;
  ElemT: TDType;
  V: TItem;
begin
  Box := -1;
  Result := -1;
  if A.Typ = C.TUntyped then
  begin
    { an untyped parameter passed on: its pointer }
    if Emit then Result := Load(A, N).Reg;
    Exit;
  end;
  if (A.Kind = ikValue) and A.IsConst and (A.Typ = C.TStr) then
  begin
    { a string constant (S.Write('RIFF', 4)): its characters as Delphi 7's bytes, as Delphi 7 passes it }
    if Emit then
      Result := SystemCall('StrToPChar', '(Ljava/lang/String;)Lsystem/TPtr;', [Load(A, N).Reg], 1, C.TNil);
    Exit;
  end;
  if A.Kind in [ikVoid, ikType, ikUnit, ikRoutine] then Error(N, 'Variable required');
  if not Emit then Exit;
  if (A.Kind = ikLoc) and (A.Loc = lkStrChar) then
  begin
    { S[I]: the string's characters as Delphi 7's bytes from I on, a copy (a string of Android's cannot change), which
      makes the string again after the call (WriteBoxBack) }
    Result := PtrMove(SystemCall('StrToPChar', '(Ljava/lang/String;)Lsystem/TPtr;', [Load(A.StrLoc^, N).Reg], 1,
      C.TNil), AddConst(A.IdxReg, -1), False);
    if WriteBack then
    begin
      Box := Result;
      Loc := A;
    end;
    Exit;
  end;
  ElemT := A.Typ;
  Idx := -1;
  if (A.Kind = ikLoc) and (A.Loc = lkArray) then
  begin
    Arr := A.ObjReg;
    Idx := A.IdxReg;
  end
  else if A.Typ.Kind = dtArray then
  begin
    { a whole static array: its elements from the first (a dynamic array is its variable, the reference, as in Delphi 7) }
    Arr := Load(A, N).Reg;
    ElemT := A.Typ.Elem;
  end
  else if (A.Kind = ikLoc) and (A.Loc = lkBox) then
    Arr := A.Reg
  else
  begin
    { a variable of another kind of place, a value: a box of its own, written back after the call }
    V := Load(A, N);
    Arr := BoxOf(V.Reg, A.Typ, True);
    if WriteBack and (A.Kind = ikLoc) then
    begin
      Box := Arr;
      Loc := A;
    end;
  end;
  if Idx < 0 then
  begin
    Idx := Alloc(C.TInt);
    LoadInt(Idx, 0, False);
  end;
  Result := SizedPtr(Arr, Idx, ElemT, C.TUntyped);
end;

procedure TGen.WriteBoxBack(Box: Integer; const Loc: TItem; N: Integer);
var
  V: TItem;
begin
  if Box < 0 then Exit;
  if (Loc.Kind = ikLoc) and (Loc.Loc = lkStrChar) then
  begin
    V := NewItem(ikValue, C.TStr);
    V.Reg := SystemCall('PtrArrayStr', '(Lsystem/TPtr;)Ljava/lang/String;', [Box], 1, C.TStr);
    Store(Loc.StrLoc^, V, N);
    Exit;
  end;
  V := NewItem(ikLoc, Loc.Typ);
  V.Loc := lkBox;
  V.Reg := Box;
  Store(Loc, Load(V, N), N);
end;

{ a var argument's value back from its box into its variable }
procedure TGen.VarArgBack(Box: Integer; const Loc: TItem; P: TDSym; N: Integer);
var
  V: TItem;
begin
  { an untyped parameter's box is of the variable's type }
  if P.Untyped then
  begin
    WriteBoxBack(Box, Loc, N);
    Exit;
  end;
  V := NewItem(ikLoc, P.Typ);
  V.Loc := lkBox;
  V.Reg := Box;
  V := Load(V, N);
  Store(Loc, V, N);
end;

{ a method pointer called: its arguments boxed in an Object[] - a var one its box -, System._CallMethod, the result
  unboxed, the var arguments written back }
function TGen.CallProc(const It: TItem; ArgsNode: Integer): TItem;
var
  Sig, P: TDSym;
  Args: TList;
  Order: array of Integer;
  I, K, Arr, Idx, M, R: Integer;
  V: TItem;
  Boxes: array of Integer;
  BoxLocs: array of TItem;
begin
  Inc(Calls);
  Sig := It.Typ.ProcRoutine;
  Args := ArgList(ArgsNode);
  try
    if Args.Count <> Sig.ParamCount then Error(ArgsNode, 'Wrong number of arguments');
    if Sig.ResultType <> nil then Result := NewItem(ikValue, Sig.ResultType) else Result := NewItem(ikVoid, nil);
    if not Emit then
    begin
      for I := 0 to Args.Count - 1 do ExprType(Integer(Args[I]));
      Exit;
    end;
    M := Load(It, ArgsNode).Reg;
    Idx := Alloc(C.TInt);
    LoadInt(Idx, Args.Count, False);
    Arr := Alloc(C.TNil);
    Code.I22c(OP_NEW_ARRAY, Dest4(Arr, 1), Scratch(Idx, C.TInt, 0), drType, '[Ljava/lang/Object;');
    if Arr > 15 then Move(Arr, 2, C.TNil);
    SetLength(Boxes, Args.Count);
    SetLength(BoxLocs, Args.Count);
    { Delphi 7's order (ArgOrder); each value boxed into the arguments' array at once }
    SetLength(Order, Args.Count);
    ArgOrder(Args, Sig, Order);
    for K := 0 to Args.Count - 1 do
    begin
      I := Order[K];
      P := Sig.Param(I);
      Boxes[I] := -1;
      { a var parameter: its box, an array of one, is the method's argument as a direct call's }
      if P.Boxed or P.Untyped then
        R := VarArgBox(Integer(Args[I]), P, Boxes[I], BoxLocs[I])
      else
      begin
        V := Load(Convert(Expr(Integer(Args[I]), P.Typ), P.Typ, Integer(Args[I]), False), Integer(Args[I]));
        R := Box(V);
      end;
      LoadInt(Idx, I, False);
      Code.I23x(OP_APUT_OBJECT, R, Arr, Idx);
    end;
    R := SystemCall('CallMethod', '(Lsystem/TMethod;[Ljava/lang/Object;)Ljava/lang/Object;', [M, Arr], 2, C.TNil);
    if Sig.ResultType <> nil then Result.Reg := Unbox(R, Sig.ResultType);
    for I := 0 to Args.Count - 1 do
      if Boxes[I] >= 0 then VarArgBack(Boxes[I], BoxLocs[I], Sig.Param(I), ArgsNode);
  finally
    Args.Free;
  end;
end;

function TGen.IsBracketList(N: Integer): Boolean;
begin
  if (N >= 0) and (NodeKind(N) = pnExpr) and (ChildCount(N) = 1) then N := T.Nodes[N].Child;
  Result := (N >= 0) and (NodeKind(N) = pnSetCons);
end;

function TGen.ArrayCons(N: Integer; Want: TDType): TItem;
var
  K, Count, R, LenR, IdxR, I: Integer;
  V, Slot, F: TItem;
  VarRec: Boolean;
  Kind: Integer;
  Field: string;
  Rec: TDType;

  { the TVarRec field Name of the record in the register RecReg }
  function RecField(RecReg: Integer; const Name: string): TItem;
  begin
    Result := MemberItem(Rec.Members.FindHere(Name), RecReg);
  end;

  function IntItem(Value: Integer): TItem;
  var
    CV: TDConstValue;
  begin
    FillChar(CV, SizeOf(CV), 0);
    CV.Typ := C.TInt;
    CV.I := Value;
    Result := ConstItem(CV);
  end;

begin
  Rec := Want.Elem;
  VarRec := (Rec <> nil) and (Rec.Kind = dtRecord) and SameText(Rec.Name, 'TVarRec');
  Count := 0;
  K := T.Nodes[N].Child;
  while K >= 0 do
  begin
    if Child(K, 1) >= 0 then Error(K, 'Ranges are not allowed in an array constructor');
    Inc(Count);
    K := T.Nodes[K].Next;
  end;
  Result := NewItem(ikValue, Want);
  if not Emit then
  begin
    K := T.Nodes[N].Child;
    while K >= 0 do
    begin
      if VarRec then Expr(Child(K, 0), nil)
      else Convert(Expr(Child(K, 0), Rec), Rec, Child(K, 0), False);
      K := T.Nodes[K].Next;
    end;
    Exit;
  end;
  LenR := Alloc(C.TInt);
  LoadInt(LenR, Count, False);
  R := Alloc(Want);
  Code.I22c(OP_NEW_ARRAY, Dest4(R, 1), Scratch(LenR, C.TInt, 0), drType, Want.Desc);
  if R > 15 then Move(R, 2, Want);
  IdxR := Alloc(C.TInt);
  I := 0;
  K := T.Nodes[N].Child;
  while K >= 0 do
  begin
    LoadInt(IdxR, I, False);
    Slot := NewItem(ikLoc, Rec);
    Slot.Loc := lkArray;
    Slot.ObjReg := R;
    Slot.IdxReg := IdxR;
    if VarRec then
    begin
      { the element's kind and its value in that kind's field }
      V := Expr(Child(K, 0), nil);
      case V.Typ.Kind of
        dtBool: begin Kind := 1; Field := 'VBoolean'; end;
        dtChar: begin Kind := 2; Field := 'VChar'; end;
        dtFloat: begin Kind := 3; Field := 'VExtended'; end;
        dtString: begin Kind := 11; Field := 'VAnsiString'; end;
        dtClass, dtInterface, dtNil: begin Kind := 7; Field := 'VObject'; end;
        dtInt64: begin Kind := 16; Field := 'VInt64'; end;
      else
        if not V.Typ.IsOrdinal then Error(Child(K, 0), 'Incompatible types: an element of an array of const');
        Kind := 0;
        Field := 'VInteger';
      end;
      F := NewItem(ikValue, Rec);
      F.Reg := Alloc(Rec);
      InitValue(F.Reg, Rec);
      Store(RecField(F.Reg, 'VType'), IntItem(Kind), Child(K, 0));
      Store(RecField(F.Reg, Field), V, Child(K, 0));
      Store(Slot, F, Child(K, 0));
    end
    else
      Store(Slot, Expr(Child(K, 0), Rec), Child(K, 0));
    Inc(I);
    K := T.Nodes[K].Next;
  end;
  Result.Reg := R;
end;

{ a set constructor: a constant, or its constant part with the variables' bits added }
function TGen.SetCons(N: Integer; Want: TDType): TItem;
var
  K, I, R, Tmp, Hi: Integer;
  A, B: TItem;
  V: TDConstValue;
  AllConst, Big: Boolean;
  Ty, Elem: TDType;

  { _SetAdd(S, Lo, Hi) }
  procedure SetArgs(S, Lo, Hi: Integer);
  begin
    SystemCall('SetAdd', '(Ljava/util/BitSet;II)V', [S, Lo, Hi], 3, nil);
  end;

begin
  if (Want <> nil) and (Want.Kind = dtSet) then
    Ty := Want
  else
  begin
    Ty := C.NewType(dtSet, '', 'J');
    Ty.Bits := 64;
    K := T.Nodes[N].Child;
    if K >= 0 then Ty.Elem := ExprType(Child(K, 0));
  end;
  FillChar(V, SizeOf(V), 0);
  V.Typ := Ty;
  AllConst := True;
  Big := Ty.IsBigSet;
  K := T.Nodes[N].Child;
  while K >= 0 do
  begin
    A := Expr(Child(K, 0), Ty.Elem);
    if Child(K, 1) >= 0 then B := Expr(Child(K, 1), Ty.Elem) else B := A;
    if not A.Typ.IsOrdinal then Error(K, 'Ordinal type required');
    if A.IsConst and B.IsConst then
    begin
      if (A.Value.I < 0) or (B.Value.I > 65535) then Error(K, 'Sets have ordinal elements between 0 and 65535');
      if B.Value.I > 63 then
        if (Want <> nil) and (Want.Kind = dtSet) and not Want.IsBigSet then Error(K, 'Constant expression violates subrange bounds')
        else Big := True;
      if not Big then
        for I := Integer(A.Value.I) to Integer(B.Value.I) do V.I := V.I or (Int64(1) shl I);
    end
    else
      AllConst := False;
    K := T.Nodes[K].Next;
  end;
  { a set of elements above 63: a BitSet made at run time, element by element and range by range }
  if Big then
  begin
    if not Ty.IsBigSet then
    begin
      Elem := Ty.Elem;
      Ty := C.NewType(dtSet, '', 'Ljava/util/BitSet;');
      Ty.Bits := 0;
      Ty.Elem := Elem;
    end;
    Result := NewItem(ikValue, Ty);
    if not Emit then Exit;
    R := SystemCall('SetNew', '()Ljava/util/BitSet;', [], 0, Ty);
    K := T.Nodes[N].Child;
    while K >= 0 do
    begin
      A := Load(Convert(Expr(Child(K, 0), Ty.Elem), C.TInt, K, True), K);
      if Child(K, 1) >= 0 then B := Load(Convert(Expr(Child(K, 1), Ty.Elem), C.TInt, K, True), K) else B := A;
      Tmp := Alloc(C.TInt);
      Move(Tmp, B.Reg, C.TInt);
      Hi := Alloc(C.TInt);
      Move(Hi, A.Reg, C.TInt);
      SetArgs(R, Hi, Tmp);
      K := T.Nodes[K].Next;
    end;
    Result.Reg := R;
    Exit;
  end;
  if AllConst then
  begin
    Result := ConstItem(V);
    Exit;
  end;
  Result := NewItem(ikValue, Ty);
  if not Emit then Exit;
  R := Alloc(Ty);
  LoadInt(R, V.I, True);
  Tmp := Alloc(Ty);
  K := T.Nodes[N].Child;
  while K >= 0 do
  begin
    A := Expr(Child(K, 0), Ty.Elem);
    if not A.IsConst then
    begin
      if Child(K, 1) >= 0 then Error(K, 'Ranges of variables in sets are not supported yet');
      A := Load(Convert(A, C.TInt, K, True), K);
      LoadInt(Tmp, 1, True);
      Code.I23x(OP_SHL_LONG, Tmp, Tmp, A.Reg);
      Code.I23x(OP_OR_LONG, R, R, Tmp);
    end;
    K := T.Nodes[K].Next;
  end;
  Result.Reg := R;
end;

{ X in a set as a branch: a set constructor tested value by value and range by range (any ordinal, characters too),
  a set's value by its bit }
procedure TGen.InBranch(const X: TItem; SetNode: Integer; Target: TDexLabel; JumpIf: Boolean);
var
  K, XR, R: Integer;
  Lo, Hi, V, S: TItem;
  Hit, Skip: TDexLabel;
begin
  if not X.Typ.IsOrdinal then Error(SetNode, 'Ordinal type required');
  V := Load(Convert(X, C.TInt, SetNode, True), SetNode);
  XR := V.Reg;
  if NodeKind(SetNode) = pnSetCons then
  begin
    if JumpIf then Hit := Target else Hit := Code.NewLabel;
    K := T.Nodes[SetNode].Child;
    while K >= 0 do
    begin
      Lo := Load(Convert(Expr(Child(K, 0), X.Typ), C.TInt, K, True), K);
      if Child(K, 1) >= 0 then
      begin
        Hi := Load(Convert(Expr(Child(K, 1), X.Typ), C.TInt, K, True), K);
        Skip := Code.NewLabel;
        Code.I22t(OP_IF_LT, Scratch(XR, C.TInt, 0), Scratch(Lo.Reg, C.TInt, 1), Skip);
        Code.I22t(OP_IF_LE, Scratch(XR, C.TInt, 0), Scratch(Hi.Reg, C.TInt, 1), Hit);
        Code.Mark(Skip);
      end
      else
        Code.I22t(OP_IF_EQ, Scratch(XR, C.TInt, 0), Scratch(Lo.Reg, C.TInt, 1), Hit);
      K := T.Nodes[K].Next;
    end;
    if not JumpIf then
    begin
      Code.Goto_(Target);
      Code.Mark(Hit);
    end;
    Exit;
  end;
  S := Expr(SetNode, nil);
  if S.Typ.Kind <> dtSet then Error(SetNode, 'Set type required');
  S := Load(S, SetNode);
  if S.Typ.IsBigSet then
  begin
    R := SystemCall('SetIn', '(Ljava/util/BitSet;I)Z', [S.Reg, XR], 2, C.TBool);
    if JumpIf then Code.I21t(OP_IF_NEZ, Scratch(R, C.TBool, 0), Target)
    else Code.I21t(OP_IF_EQZ, Scratch(R, C.TBool, 0), Target);
    Exit;
  end;
  R := Alloc(C.TInt64);
  Code.I23x(OP_USHR_LONG, R, S.Reg, XR);
  Code.I12x(OP_LONG_TO_INT, 0, Scratch(R, C.TInt64, 1));
  Code.I22b(OP_AND_INT_LIT8, 0, 0, 1);
  if JumpIf then Code.I21t(OP_IF_NEZ, 0, Target) else Code.I21t(OP_IF_EQZ, 0, Target);
end;

function TGen.PropCallRegs(const It: TItem; out Words: Integer): TIntArray;
var
  I: Integer;
begin
  SetLength(Result, 1 + Length(It.PropArgs));
  Result[0] := It.ObjReg;
  for I := 0 to High(It.PropArgs) do Result[1 + I] := It.PropArgs[I];
  if It.Sym.PropIndex <> MaxInt then
  begin
    I := Length(Result);
    SetLength(Result, I + 1);
    Result[I] := Alloc(C.TInt);
    LoadInt(Result[I], It.Sym.PropIndex, False);
  end;
  Words := Length(Result);
end;

procedure TGen.BeginDry(out S: TDryState);
begin
  S.Emit := Emit;
  S.Mark := NextReg;
  S.MaxReg := MaxReg;
  Emit := False;
end;

procedure TGen.EndDry(const S: TDryState);
begin
  Emit := S.Emit;
  NextReg := S.Mark;
  MaxReg := S.MaxReg;
end;

function TGen.IndexValue(K: Integer): TItem;
begin
  Result := Expr(K, C.TInt);
  if (Result.Typ = nil) or not Result.Typ.IsOrdinal or Result.Typ.IsWide then
    Result := Convert(Result, C.TInt, K, False);
end;

function TGen.IsArrayProp(const It: TItem): Boolean;
begin
  Result := (It.Kind = ikLoc) and (It.Loc = lkProp) and not It.PropIndexed and (It.Sym.IndexParams <> nil) and
    (It.Sym.IndexParams.Count > 0);
end;

procedure TGen.IndexProperty(var It: TItem; P: Integer);
var
  S, Prm: TDSym;
  Cls: TDType;
  Obj, A: TItem;
  K, J, N: Integer;
begin
  { an object's default property: also of an object a property, or an array property's item, returns }
  if not IsArrayProp(It) then
  begin
    S := nil;
    Cls := It.Typ;
    while (Cls <> nil) and (S = nil) do
    begin
      if Cls.Members <> nil then
        for J := 0 to Cls.Members.Count - 1 do
          if (Cls.Members.Item(J).Kind = dsProperty) and Cls.Members.Item(J).IsDefault then S := Cls.Members.Item(J);
      Cls := Cls.Parent;
    end;
    if S = nil then Error(P, 'Class does not have a default property');
    Obj := Load(It, P);
    if Emit then It := MemberItem(S, Obj.Reg) else It := MemberItem(S, 0);
  end;
  S := It.Sym;
  N := 0;
  K := T.Nodes[P].Child;
  while K >= 0 do
  begin
    if N >= S.IndexParams.Count then Error(K, 'Too many actual parameters');
    Prm := S.IndexParams[N];
    A := Convert(Expr(K, Prm.Typ), Prm.Typ, K, False);
    if Emit then
    begin
      A := Load(A, K);
      J := Length(It.PropArgs);
      SetLength(It.PropArgs, J + 1);
      It.PropArgs[J] := A.Reg;
      if Prm.Typ.IsWide then
      begin
        SetLength(It.PropArgs, J + 2);
        It.PropArgs[J + 1] := A.Reg + 1;
      end;
    end;
    Inc(N);
    K := T.Nodes[K].Next;
  end;
  if N < S.IndexParams.Count then Error(P, 'Not enough actual parameters');
  It.PropIndexed := True;
end;

function TGen.HasNestedRoutines(Body: Integer): Boolean;
var
  K, I: Integer;
begin
  Result := False;
  K := T.Nodes[Body].Child;
  while K >= 0 do
  begin
    if NodeKind(K) = pnRoutine then
    begin
      Result := True;
      if FrameNames = nil then FrameNames := NewNameSet;
      for I := T.Nodes[K].First to T.Nodes[K].Last do
        if Tok(I).Kind = tkIdent then FrameNames.Add(TokStr(I));
    end;
    K := T.Nodes[K].Next;
  end;
end;

function TGen.InFrame(const Name: string): Boolean;
begin
  Result := HasFrame and (FrameNames <> nil) and (FrameNames.IndexOf(Name) >= 0);
end;

function TGen.NeedsBox(const Name: string): Boolean;
begin
  Result := InFrame(Name) or (AddrNames <> nil) and (AddrNames.IndexOf(Name) >= 0);
end;

function TGen.BoxOf(Reg: Integer; Typ: TDType; WithValue: Boolean): Integer;
var
  Idx: Integer;
begin
  Result := Alloc(nil);
  if not Emit then Exit;
  Idx := Alloc(C.TInt);
  LoadInt(Idx, 1, False);
  Code.I22c(OP_NEW_ARRAY, Dest4(Result, 1), Scratch(Idx, C.TInt, 0), drType, '[' + ElemDesc(Typ));
  if Result > 15 then Move(Result, 2, TDType(nil));
  if not WithValue then Exit;
  LoadInt(Idx, 0, False);
  Code.I23x(ElemOp(ElemDesc(Typ), OP_APUT), Reg, Result, Idx);
end;

{ the frame: the routine around this one's frame, then the boxes of the parameters and variables }
procedure TGen.BuildFrame;
var
  I, N, Idx: Integer;
  S: TDSym;
begin
  N := 0;
  for I := 0 to Locals.Count - 1 do
  begin
    S := Locals.Item(I);
    if (S.Kind = dsVar) and S.Boxed and (S.Place in [vpParam, vpLocal]) then
    begin
      Inc(N);
      S.FrameSlot := N;
    end;
  end;
  FrameReg := Alloc(nil);
  if not Emit then Exit;
  Idx := Alloc(C.TInt);
  LoadInt(Idx, N + 1, False);
  Code.I22c(OP_NEW_ARRAY, Dest4(FrameReg, 1), Scratch(Idx, C.TInt, 0), drType, '[Ljava/lang/Object;');
  if FrameReg > 15 then Move(FrameReg, 2, TDType(nil));
  if UpFrameReg >= 0 then
  begin
    LoadInt(Idx, 0, False);
    Code.I23x(OP_APUT_OBJECT, UpFrameReg, FrameReg, Idx);
  end;
  for I := 0 to Locals.Count - 1 do
  begin
    S := Locals.Item(I);
    if S.FrameSlot > 0 then
    begin
      LoadInt(Idx, S.FrameSlot, False);
      Code.I23x(OP_APUT_OBJECT, S.Reg, FrameReg, Idx);
    end;
  end;
end;

function TGen.FrameOf(Owner: TDSym; N: Integer): Integer;
var
  Cur: TDSym;
  Idx, R: Integer;
begin
  if Owner = Routine then
  begin
    Result := FrameReg;
    Exit;
  end;
  if (Routine = nil) or (UpFrameReg < 0) then Error(N, 'Variable of an outer routine not accessible here');
  Result := UpFrameReg;
  Cur := Routine.Outer;
  while Cur <> Owner do
  begin
    if Cur = nil then Error(N, 'Variable of an outer routine not accessible here');
    R := Alloc(nil);
    if Emit then
    begin
      Idx := Alloc(C.TInt);
      LoadInt(Idx, 0, False);
      Code.I23x(OP_AGET_OBJECT, R, Result, Idx);
      Code.I21c(OP_CHECK_CAST, R, drType, '[Ljava/lang/Object;');
    end;
    Result := R;
    Cur := Cur.Outer;
  end;
end;

function TGen.SystemCall(const Name, Sig: string; const Regs: array of Integer; Words: Integer; ResultType: TDType;
  Dest: Integer): Integer;
begin
  Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_' + Name + Sig, Regs, Words);
  Result := Dest;
  if ResultType = nil then Exit;
  if Result < 0 then Result := Alloc(ResultType);
  MoveResult(Result, ResultType);
end;

function TGen.BigSet(const It: TItem; Typ: TDType; N: Integer): TItem;
var
  V: TItem;
begin
  Result := It;
  if It.Typ.IsBigSet then Exit;
  if It.Typ.Kind <> dtSet then Error(N, 'Set type required');
  Result := NewItem(ikValue, Typ);
  if not Emit then Exit;
  V := Load(It, N);
  Result.Reg := SystemCall('SetFromLong', '(J)Ljava/util/BitSet;', [V.Reg], 2, Typ);
end;

{ a record copied: its $copy (nil stays nil) }
procedure TGen.CopyRecord(Reg: Integer; Typ: TDType);
var
  L: TDexLabel;
begin
  L := Code.NewLabel;
  Code.I21t(OP_IF_EQZ, Reg, L);
  Invoke(OP_INVOKE_VIRTUAL, Typ.Desc + '->$copy()' + Typ.Desc, [Reg], 1);
  MoveResult(Reg, Typ);
  Code.Mark(L);
end;

{ ---- units, classes, the program ---------------------------------------------------------------------------------- }

{ a routine's code: this and the arguments copied into locals, the locals, the body }
procedure GenRoutine(C: TDroidCompiler; U: TDroidUnit; S: TDSym; Code: TDexCode; SelfT: TDType; Cls: TDexClass;
  Outer: TDScope);
var
  G: TGen;
  I, W: Integer;
  P, L, NR: TDSym;
  M: TDexMethod;
  Own, Up: TDScope;
begin
  G := TGen.Create(C, U, Code, S, SelfT);
  { the routine's own constants and types, declared before (U.LocalScopes), between its locals and the scope around -
    for its code; given back their scope of the declarations after it }
  Own := U.LocalScope(S.Body);
  if Own <> nil then Up := Own.Parent else Up := nil;
  try
    G.DexClass := Cls;
    G.OuterLocals := Outer;
    if Own <> nil then
    begin
      Own.Parent := Outer;
      G.Locals := TDScope.Create(Own);
    end
    else
      G.Locals := TDScope.Create(Outer);
    G.FrameReg := -1;
    G.UpFrameReg := -1;
    G.HasFrame := G.HasNestedRoutines(S.Body);
    G.AddrNames := NewNameSet;
    AddressedNames(U.Tree, U.Tree.Nodes[S.Body].First, U.Tree.Nodes[S.Body].Last, G.AddrNames);
    W := 0;
    if (SelfT <> nil) and not (rfStatic in S.Flags) then
    begin
      G.SelfReg := G.Alloc(SelfT);
      G.Move(G.SelfReg, ArgBase, SelfT);
      L := TDSym.Create(dsVar, 'Self');
      L.Typ := SelfT;
      L.Place := vpLocal;
      L.Reg := G.SelfReg;
      G.Locals.Add(L);
      W := 1;
    end;
    { a nested routine: the frame of the routine around it }
    if S.FrameParam then
    begin
      G.UpFrameReg := G.Alloc(nil);
      G.Move(G.UpFrameReg, ArgBase + W, TDType(nil));
      Inc(W);
      Code.ParamNames.Add('$frame');
    end;
    for I := 0 to S.ParamCount - 1 do
    begin
      P := S.Param(I);
      L := TDSym.Create(dsVar, P.Name);
      L.Typ := P.Typ;
      L.Place := vpParam;
      L.Home := S;
      L.Boxed := P.Boxed;
      L.Mode := P.Mode;
      if P.Boxed then
      begin
        L.Reg := G.Alloc(C.TNil);
        G.Move(L.Reg, ArgBase + W, C.TNil);
        Inc(W);
      end
      else
      begin
        L.Reg := G.Alloc(P.Typ);
        G.Move(L.Reg, ArgBase + W, P.Typ);
        if P.Typ.IsWide then Inc(W, 2) else Inc(W);
        { a record passed by value is the routine's own }
        if (P.Typ.Kind = dtRecord) and (P.Mode = pmValue) then G.CopyRecord(L.Reg, P.Typ);
        { a large set passed by value is the routine's own }
        if P.Typ.IsBigSet and (P.Mode = pmValue) then
          G.Move(L.Reg, G.SystemCall('SetCopy', '(Ljava/util/BitSet;)Ljava/util/BitSet;', [L.Reg], 1, P.Typ), P.Typ);
        { kept in a box of the frame: the nested routines reach it }
        if G.NeedsBox(P.Name) then
        begin
          L.Reg := G.BoxOf(L.Reg, P.Typ, True);
          L.Boxed := True;
        end;
      end;
      Code.ParamNames.Add(P.Name);
      if not G.Locals.Add(L) then RaiseAt(U, -1, Format('Identifier redeclared: ''%s''', [P.Name]));
    end;
    G.ArgWords := W;
    if S.ResultType <> nil then
    begin
      G.ResultReg := G.Alloc(S.ResultType);
      G.InitValue(G.ResultReg, S.ResultType);
      L := TDSym.Create(dsVar, 'Result');
      L.Typ := S.ResultType;
      L.Place := vpResult;
      L.Reg := G.ResultReg;
      L.Home := S;
      G.Locals.Add(L);
      if G.Emit then Code.StartLocal(G.ResultReg, 'Result', S.ResultType.Desc);
    end;
    G.DeclareLocals(S.Body);
    if (rfConstructor in S.Flags) and (SelfT <> nil) and SelfT.JavaRoot then G.JavaConstructorStart(S);
    if G.HasFrame then G.BuildFrame;
    G.Body(S.Body);
    G.Finish(S.ResultType);
    if G.Nested <> nil then
      for I := 0 to G.Nested.Count - 1 do
      begin
        NR := G.Nested[I];
        if NR.Owner <> nil then
        begin
          M := Cls.AddMethod(NR.JavaName, NR.Proto, ACC_PUBLIC);
          GenRoutine(C, U, NR, M.Code, SelfT, Cls, G.Locals);
        end
        else
        begin
          M := Cls.AddMethod(NR.JavaName, NR.Proto, ACC_PUBLIC or ACC_STATIC);
          GenRoutine(C, U, NR, M.Code, nil, Cls, G.Locals);
        end;
      end;
  finally
    if Own <> nil then Own.Parent := Up;
    G.GotoLabels.Free;
    G.FrameNames.Free;
    G.AddrNames.Free;
    G.Nested.Free;
    G.Locals.Free;
    G.Free;
  end;
end;

procedure TDroidCompiler.MarkAddressed;
var
  Names, Members, Bare: TStringList;
  I, J: Integer;
  U: TDroidUnit;
  R: TDSym;
  Ty: TDType;
begin
  Names := NewNameSet;
  Members := NewNameSet;
  Bare := NewNameSet;
  try
    for I := 0 to FUnits.Count - 1 do
    begin
      U := TDroidUnit(FUnits.Objects[I]);
      AddressedNames(U.Tree, 0, U.Tree.TokenCount - 1, Names, Members);
    end;
    for I := 0 to FUnits.Count - 1 do
    begin
      U := TDroidUnit(FUnits.Objects[I]);
      { the fields of its records, objects and classes named after a dot (not Java's, not System's own, which the
        compiler reaches by their descriptors), and the fields properties of those names read }
      if U <> FSystem then
        for J := 0 to U.Types.Count - 1 do
          if not TDType(U.Types[J]).IsJava and (TDType(U.Types[J]).Members <> nil) then
            MarkMembers(TDType(U.Types[J]).Members, Members);
      { @FCount of a field by its bare name inside a method: the fields of those names in the method's type and its
        ancestors (not System's) }
      if U <> FSystem then
        for J := 0 to U.Routines.Count - 1 do
        begin
          R := U.Routines[J];
          if (R.Owner = nil) or (R.Body < 0) then Continue;
          Bare.Clear;
          AddressedNames(U.Tree, U.Tree.Nodes[R.Body].First, U.Tree.Nodes[R.Body].Last, Bare);
          Ty := R.Owner;
          while (Bare.Count > 0) and (Ty <> nil) and not Ty.IsJava and not SameText(Ty.UnitName, 'System') do
          begin
            if Ty.Members <> nil then MarkMembers(Ty.Members, Bare);
            Ty := Ty.Parent;
          end;
        end;
      for J := 0 to U.Globals.Count - 1 do
      begin
        { absolute over another type's bytes: the variable it names in a box, which it is a view of }
        if Overlays(TDSym(U.Globals[J])) then TDSym(U.Globals[J]).AliasOf.Boxed := True;
        if Names.IndexOf(TDSym(U.Globals[J]).Name) >= 0 then
        begin
          TDSym(U.Globals[J]).Boxed := True;
          { absolute: the variable it names }
          if TDSym(U.Globals[J]).AliasOf <> nil then TDSym(U.Globals[J]).AliasOf.Boxed := True;
        end;
      end;
    end;
  finally
    Names.Free;
    Members.Free;
    Bare.Free;
  end;
end;

procedure TDroidCompiler.MarkMembers(Scope: TDScope; Names: TStringList);
var
  K: Integer;
  S: TDSym;
begin
  for K := 0 to Scope.Count - 1 do
  begin
    S := Scope.Item(K);
    if Names.IndexOf(S.Name) < 0 then Continue;
    if S.Kind = dsField then S.Boxed := True
    else if (S.Kind = dsProperty) and (S.ReadSym <> nil) and (S.ReadSym.Kind = dsField) then S.ReadSym.Boxed := True;
  end;
end;

{ the class of unit U's ThreadLocal: its initial value a thread's boxes of the unit's threadvars }
function ThreadVarsDesc(U: TDroidUnit): string;
begin
  Result := Copy(U.Desc, 1, Length(U.Desc) - 1) + '$TV;';
end;

procedure TDroidCompiler.GenerateUnit(U: TDroidUnit);
var
  Cls: TDexClass;
  M: TDexMethod;
  I, J: Integer;
  S: TDSym;
  G: TGen;
  Used: TList;
begin
  FCur := U;
  Reached(U, False);
  DeclareRoutineLocals(U);
  Cls := FDex.AddClass(U.Desc, 'Ljava/lang/Object;', ACC_PUBLIC);
  Cls.SourceFile := ExtractFileName(U.FileName);
  Cls.AddField('$inited', 'Z', ACC_PUBLIC or ACC_STATIC);
  for I := 0 to U.Globals.Count - 1 do
  begin
    S := U.Globals[I];
    if (S.AliasOf = nil) and not S.IsThreadVar then
    begin
      Cls.AddField(S.JavaName, VarDesc(S), ACC_PUBLIC or ACC_STATIC);
      { for the debugger: the field holds the variable's box (SdDroidDebug.GlobalValue) }
      if S.Boxed then Cls.AddField('$box$' + S.JavaName, 'Z', ACC_PUBLIC or ACC_STATIC);
    end;
  end;
  if U.ThreadVarCount > 0 then GenerateThreadVars(U, Cls);
  { the routines of the interface need their bodies }
  for I := 0 to U.Intf.Count - 1 do
  begin
    S := U.Intf.Item(I);
    while S <> nil do
    begin
      if (S.Kind = dsRoutine) and (S.Body < 0) and not (rfIntrinsic in S.Flags) and not U.IsProgram then
        RaiseAt(U, U.Tree.Nodes[S.Node].First, Format('Unsatisfied forward or external declaration: ''%s''', [S.Name]));
      S := S.Overloads;
    end;
  end;
  for I := 0 to U.Routines.Count - 1 do
  begin
    S := U.Routines[I];
    if S.Owner <> nil then Continue;
    M := Cls.AddMethod(S.JavaName, S.Proto, ACC_PUBLIC or ACC_STATIC);
    GenRoutine(Self, U, S, M.Code, nil, Cls, nil);
  end;
  { $init: once, the units it uses first, then its variables and its initialization }
  M := Cls.AddMethod('$init', '()V', ACC_PUBLIC or ACC_STATIC);
  G := TGen.Create(Self, U, M.Code, nil, nil);
  try
    G.Locals := TDScope.Create(nil);
    J := G.Alloc(TBool);
    M.Code.I21c(OP_SGET_BOOLEAN, J, drField, U.Desc + '->$inited:Z');
    M.Code.I21t(OP_IF_NEZ, J, G.ExitL);
    G.LoadInt(J, 1, False);
    M.Code.I21c(OP_SPUT_BOOLEAN, J, drField, U.Desc + '->$inited:Z');
    if (U <> FSystem) and (FSystem <> nil) then G.Invoke(OP_INVOKE_STATIC, FSystem.Desc + '->$init()V', [], 0);
    if U.ThreadVarCount > 0 then
    begin
      M.Code.I21c(OP_NEW_INSTANCE, J, drType, ThreadVarsDesc(U));
      M.Code.Invoke(OP_INVOKE_DIRECT, ThreadVarsDesc(U) + '-><init>()V', [J]);
      M.Code.I21c(OP_SPUT_OBJECT, J, drField, U.Desc + '->$tv:Ljava/lang/ThreadLocal;');
    end;
    Used := TList.Create;
    try
      Used.Assign(U.IntfUses);
      for I := 0 to U.ImplUses.Count - 1 do Used.Add(U.ImplUses[I]);
      for I := 0 to Used.Count - 1 do
        G.Invoke(OP_INVOKE_STATIC, TDroidUnit(Used[I]).Desc + '->$init()V', [], 0);
    finally
      Used.Free;
    end;
    for I := 0 to U.Globals.Count - 1 do
    begin
      { a routine's typed constant: its value may name the routine's own constants }
      G.Locals.Parent := U.ScopeOf(U.Globals[I]);
      G.InitGlobal(U.Globals[I]);
    end;
    G.Locals.Parent := nil;
    if (U.InitNode >= 0) and not U.IsProgram then G.StmtList(U.InitNode);
    G.Finish(nil);
  finally
    G.Locals.Free;
    G.Free;
  end;
  for I := 0 to U.Types.Count - 1 do GenerateClass(U, U.Types[I]);
end;

{ unit U's threadvars: the field $tv - a ThreadLocal of the class ThreadVarsDesc, whose initialValue is $tvnew -, and
  $tvnew, a new thread's boxes, each with its type's initial value (the threadvar's place: TGen.SymItem) }
procedure TDroidCompiler.GenerateThreadVars(U: TDroidUnit; Cls: TDexClass);
var
  TV: TDexClass;
  Code: TDexCode;
  M: TDexMethod;
  G: TGen;
  I, A, K, R: Integer;
  S: TDSym;
begin
  Cls.AddField('$tv', 'Ljava/lang/ThreadLocal;', ACC_PUBLIC or ACC_STATIC);
  { for the debugger: each threadvar's name, slot and box type (SdDroidDebug's ThreadVarValue) }
  for I := 0 to U.Globals.Count - 1 do
  begin
    S := U.Globals[I];
    if S.IsThreadVar then
      Cls.AddField('$tv$' + S.JavaName + '$' + IntToStr(S.ThreadSlot), '[' + ElemDesc(S.Typ), ACC_PUBLIC or ACC_STATIC);
  end;
  M := Cls.AddMethod('$tvnew', '()[Ljava/lang/Object;', ACC_PUBLIC or ACC_STATIC);
  G := TGen.Create(Self, U, M.Code, nil, nil);
  try
    G.Locals := TDScope.Create(nil);
    A := G.Alloc(nil);
    K := G.Alloc(TInt);
    G.LoadInt(K, U.ThreadVarCount, False);
    M.Code.I22c(OP_NEW_ARRAY, A, K, drType, '[Ljava/lang/Object;');
    for I := 0 to U.Globals.Count - 1 do
    begin
      S := U.Globals[I];
      if not S.IsThreadVar then Continue;
      R := G.Alloc(S.Typ);
      G.InitValue(R, S.Typ);
      R := G.BoxOf(R, S.Typ, True);
      G.LoadInt(K, S.ThreadSlot, False);
      M.Code.I23x(OP_APUT_OBJECT, R, A, K);
    end;
    G.ResultReg := A;
    G.Finish(TJObject);
  finally
    G.Locals.Free;
    G.Free;
  end;
  TV := FDex.AddClass(ThreadVarsDesc(U), 'Ljava/lang/ThreadLocal;', ACC_PUBLIC);
  Code := TV.AddMethod('<init>', '()V', ACC_PUBLIC or ACC_CONSTRUCTOR).Code;
  Code.Registers := 1;
  Code.Invoke(OP_INVOKE_DIRECT, 'Ljava/lang/ThreadLocal;-><init>()V', [0]);
  Code.I10x(OP_RETURN_VOID);
  Code := TV.AddMethod('initialValue', '()Ljava/lang/Object;', ACC_PUBLIC).Code;
  Code.Registers := 2;
  Code.Invoke(OP_INVOKE_STATIC, U.Desc + '->$tvnew()[Ljava/lang/Object;', []);
  Code.I11x(OP_MOVE_RESULT_OBJECT, 0);
  Code.I11x(OP_RETURN_OBJECT, 0);
end;

procedure TDroidCompiler.GenerateClass(U: TDroidUnit; T: TDType);
var
  Cls: TDexClass;
  Flags: Cardinal;
  Super: string;
  I: Integer;
  S: TDSym;
  A: TDType;
  M: TDexMethod;
  G: TGen;
begin
  FCur := U;
  if T.Kind = dtInterface then Flags := ACC_PUBLIC or ACC_INTERFACE or ACC_ABSTRACT
  else
  begin
    Flags := ACC_PUBLIC;
    if T.Abstract then Flags := Flags or ACC_ABSTRACT;
  end;
  Super := 'Ljava/lang/Object;';
  if (T.Parent <> nil) and ((T.Kind = dtClass) or T.ObjectType) then Super := T.Parent.Desc;
  Cls := FDex.AddClass(T.Desc, Super, Flags);
  Cls.SourceFile := ExtractFileName(U.FileName);
  if T.Interfaces <> nil then
    for I := 0 to T.Interfaces.Count - 1 do Cls.Interfaces.Add(TDType(T.Interfaces[I]).Desc);
  if T.Kind in [dtClass, dtRecord] then
  begin
    for I := 0 to T.Members.Count - 1 do
    begin
      S := T.Members.Item(I);
      if S.Kind = dsField then Cls.AddField(S.JavaName, VarDesc(S), ACC_PUBLIC)
      { a field of the variant part, in the bytes of $v: its name, offset there and kind for the debugger, as the name of
        a static field nothing reads ($vf$Name$Offset$Kind) }
      else if (S.Kind = dsVarField) and (T.VarStore <> nil) then
        Cls.AddField('$vf$' + S.Name + '$' + IntToStr(S.Offset - T.VarStore.Offset) + '$' + VarFieldKind(S.Typ), 'I',
          ACC_PRIVATE or ACC_STATIC or ACC_SYNTHETIC);
    end;
    { <init>(): the object, its fields set - a class with a Java ancestor: its own constructors are its <init>s, else
      one for each constructor of its ancestor }
    if T.JavaRoot then JavaInits(U, T, Cls, Super)
    else
    begin
      M := Cls.AddMethod('<init>', '()V', ACC_PUBLIC or ACC_CONSTRUCTOR);
      G := TGen.Create(Self, U, M.Code, nil, T);
      try
        G.SelfReg := G.Alloc(T);
        G.Move(G.SelfReg, ArgBase, T);
        G.ArgWords := 1;
        G.Invoke(OP_INVOKE_DIRECT, Super + '-><init>()V', [G.SelfReg], 1);
        G.InitFields(T, G.SelfReg);
        G.Finish(nil);
      finally
        G.Free;
      end;
    end;
  end;
  if T.Kind = dtRecord then
  begin
    { $copy: a new record with the fields' values, its records and arrays copied too - an object's, its ancestors'
      fields too (an object assigned to an ancestor's variable is copied as the ancestor: the ancestor's $copy) }
    M := Cls.AddMethod('$copy', '()' + T.Desc, ACC_PUBLIC);
    G := TGen.Create(Self, U, M.Code, nil, T);
    try
      G.SelfReg := G.Alloc(T);
      G.Move(G.SelfReg, ArgBase, T);
      G.ArgWords := 1;
      G.ResultReg := G.Alloc(T);
      G.InitValue(G.ResultReg, T);
      A := T;
      while A <> nil do
      begin
        for I := 0 to A.Members.Count - 1 do
        begin
          S := A.Members.Item(I);
          if S.Kind = dsField then
            G.Store(G.MemberItem(S, G.ResultReg), G.Load(G.MemberItem(S, G.SelfReg), -1), -1);
        end;
        A := A.Parent;
      end;
      G.Finish(T);
    finally
      G.Free;
    end;
    { $put / $get(ByteBuffer, Offset): the fields in Delphi 7's layout - typed files, untyped files' blocks }
    if Marshallable(T) then
    begin
      RecordBytes(U, T, Cls, True);
      RecordBytes(U, T, Cls, False);
    end;
    { a record has no methods; an object's follow }
    if not T.ObjectType then Exit;
  end;
  for I := 0 to T.Members.Count - 1 do
  begin
    S := T.Members.Item(I);
    while S <> nil do
    begin
      if S.Kind = dsRoutine then
      begin
        if (rfAbstract in S.Flags) or (T.Kind = dtInterface) then
          Cls.AddMethod(S.JavaName, S.Proto, ACC_PUBLIC or ACC_ABSTRACT)
        else if S.Body >= 0 then
        begin
          if rfStatic in S.Flags then M := Cls.AddMethod(S.JavaName, S.Proto, ACC_PUBLIC or ACC_STATIC)
          else if S.JavaName = '<init>' then M := Cls.AddMethod(S.JavaName, S.Proto, ACC_PUBLIC or ACC_CONSTRUCTOR)
          else M := Cls.AddMethod(S.JavaName, S.Proto, ACC_PUBLIC);
          { a class method has no Self, but its class's class methods by their names (an instance member: an error) }
          GenRoutine(Self, U, S, M.Code, T, Cls, nil);
        end
        else
          RaiseAt(U, U.Tree.Nodes[S.Node].First, Format('Unsatisfied forward or external declaration: ''%s.%s''',
            [T.Name, S.Name]));
      end;
      S := S.Overloads;
    end;
  end;
end;

{ the constructors of T, a class whose root is a Java class, when it declares none: one <init> for each constructor of
  its nearest ancestor that declares some (a Java class's, or a class of the program's own), which calls the
  ancestor's with its arguments and sets T's fields - Java's classes inherit no constructor, Delphi's do }
procedure TDroidCompiler.JavaInits(U: TDroidUnit; T: TDType; Cls: TDexClass; const Super: string);
var
  A: TDType;
  I, J, W: Integer;
  S, P: TDSym;
  M: TDexMethod;
  G: TGen;
  Regs: array of Integer;
  R: Integer;

  function DeclaresConstructor(X: TDType): Boolean;
  var
    K: Integer;
    Y: TDSym;
  begin
    Result := False;
    if X.Members <> nil then
      for K := 0 to X.Members.Count - 1 do
      begin
        Y := X.Members.Item(K);
        while Y <> nil do
        begin
          if (Y.Kind = dsRoutine) and (rfConstructor in Y.Flags) then Result := True;
          Y := Y.Overloads;
        end;
      end;
  end;

begin
  if DeclaresConstructor(T) then Exit;
  A := T.Parent;
  while (A <> nil) and not DeclaresConstructor(A) do A := A.Parent;
  if A = nil then Exit;
  for I := 0 to A.Members.Count - 1 do
  begin
    S := A.Members.Item(I);
    while S <> nil do
    begin
      if (S.Kind = dsRoutine) and (rfConstructor in S.Flags) then
      begin
        M := Cls.AddMethod('<init>', S.Proto, ACC_PUBLIC or ACC_CONSTRUCTOR);
        G := TGen.Create(Self, U, M.Code, nil, T);
        try
          G.SelfReg := G.Alloc(T);
          G.Move(G.SelfReg, ArgBase, T);
          SetLength(Regs, 1);
          Regs[0] := G.SelfReg;
          W := 1;
          for J := 0 to S.ParamCount - 1 do
          begin
            P := S.Param(J);
            if P.Boxed then
            begin
              R := G.Alloc(TNil);
              G.Move(R, ArgBase + W, TNil);
              Inc(W);
            end
            else
            begin
              R := G.Alloc(P.Typ);
              G.Move(R, ArgBase + W, P.Typ);
              if P.Typ.IsWide then Inc(W, 2) else Inc(W);
            end;
            SetLength(Regs, Length(Regs) + 1);
            Regs[High(Regs)] := R;
            if P.Typ.IsWide and not P.Boxed then
            begin
              SetLength(Regs, Length(Regs) + 1);
              Regs[High(Regs)] := R + 1;
            end;
          end;
          G.ArgWords := W;
          G.Invoke(OP_INVOKE_DIRECT, Super + '-><init>' + S.Proto, Regs, Length(Regs));
          G.InitFields(T, G.SelfReg);
          G.Finish(nil);
        finally
          G.Free;
        end;
      end;
      S := S.Overloads;
    end;
  end;
end;

{ record T's $put (Put) or $get: each field at its Delphi 7 offset from the method's Offset in its ByteBuffer }
procedure TDroidCompiler.RecordBytes(U: TDroidUnit; T: TDType; Cls: TDexClass; Put: Boolean);
var
  M: TDexMethod;
  G: TGen;
  Offsets: TList;
  I, K, BB, Off, R: Integer;
  S: TDSym;
  A: TDType;
begin
  if Put then M := Cls.AddMethod('$put', '(Ljava/nio/ByteBuffer;I)V', ACC_PUBLIC)
  else M := Cls.AddMethod('$get', '(Ljava/nio/ByteBuffer;I)V', ACC_PUBLIC);
  Offsets := TList.Create;
  G := TGen.Create(Self, U, M.Code, nil, T);
  try
    G.SelfReg := G.Alloc(T);
    G.Move(G.SelfReg, ArgBase, T);
    BB := G.Alloc(TNil);
    G.Move(BB, ArgBase + 1, TNil);
    Off := G.Alloc(TInt);
    G.Move(Off, ArgBase + 2, TInt);
    G.ArgWords := 3;
    { an object's ancestors' fields too, each type's at its own offsets; the VMT link's bytes stay as they are }
    A := T;
    while A <> nil do
    begin
      Offsets.Clear;
      DelphiRecordLayout(A, Offsets);
      K := 0;
      for I := 0 to A.Members.Count - 1 do
      begin
        S := A.Members.Item(I);
        if S.Kind <> dsField then Continue;
        R := G.AddConst(Off, Integer(Offsets[K]));
        Inc(K);
        if Put then G.PutValue(BB, R, G.MemberItem(S, G.SelfReg), S.Typ, -1)
        else G.GetValue(BB, R, G.MemberItem(S, G.SelfReg), S.Typ, -1);
      end;
      A := A.Parent;
    end;
    G.Finish(nil);
  finally
    G.Free;
    Offsets.Free;
  end;
end;

function TDroidCompiler.ExportsClass: string;
begin
  Result := ClassDesc(FProgram.Pkg, 'D7Exports');
end;

function TDroidCompiler.ProgramName: string;
begin
  Result := FProgram.Name;
end;

{ a type Java passes as it is: int (Integer and the other whole numbers up to 32 bits), long (Int64), boolean, char,
  double (Double, Real ...), float (Single), String }
function JavaPassable(T: TDType): Boolean;
begin
  Result := (T <> nil) and (T.Kind in [dtInt, dtInt64, dtBool, dtChar, dtFloat, dtString]);
end;

procedure TDroidCompiler.ResolveExports;
var
  T: TPasCheck;
  I, Last, J: Integer;
  Name, Alias: string;
  S, P: TDSym;
  Tok: PToken;
begin
  if FExportNode < 0 then RaiseAt(FProgram, 0, 'An Android library exports its routines: an exports clause is missing');
  T := FProgram.Tree;
  FCur := FProgram;
  I := T.Nodes[FExportNode].First + 1;
  Last := T.Nodes[FExportNode].Last;
  while I <= Last do
  begin
    { an item: [Unit.]Name [(params)] [name 'Alias'] [index N], up to a comma or the end }
    Tok := T.Token(I);
    if Tok.Kind <> tkIdent then RaiseAt(FProgram, I, 'Identifier expected');
    Name := T.TokenStr(I);
    J := I;
    Inc(I);
    while (I <= Last) and (T.Token(I).Kind = tkSymbol) and (T.Token(I).Symbol = syDot) do
    begin
      Name := T.TokenStr(I + 1);
      J := I + 1;
      Inc(I, 2);
    end;
    Alias := Name;
    while (I <= Last) and not ((T.Token(I).Kind = tkSymbol) and (T.Token(I).Symbol in [syComma, sySemicolon])) do
    begin
      if (T.Token(I).Kind = tkIdent) and (T.Token(I).Directive = dvName) and (I < Last) and
        (T.Token(I + 1).Kind = tkString) then
      begin
        Alias := Copy(T.TokenStr(I + 1), 2, Length(T.TokenStr(I + 1)) - 2);
        Inc(I);
      end;
      Inc(I);
    end;
    Inc(I);
    S := FProgram.Impl.Find(Name);
    if S = nil then S := FProgram.Intf.Find(Name);
    if (S = nil) or (S.Kind <> dsRoutine) then RaiseAt(FProgram, J, 'Undeclared identifier: ''' + Name + '''');
    if S.Overloads <> nil then
      RaiseAt(FProgram, J, 'An overloaded routine cannot be exported to Java: ''' + Name + '''');
    if (S.ResultType <> nil) and not JavaPassable(S.ResultType) then
      RaiseAt(FProgram, J, '''' + Name + ''' cannot be exported to Java: its result is of type ' + S.ResultType.Name);
    if S.Params <> nil then
      for J := 0 to S.Params.Count - 1 do
      begin
        P := TDSym(S.Params[J]);
        if not (P.Mode in [pmValue, pmConst]) or P.Untyped or not JavaPassable(P.Typ) then
          RaiseAt(FProgram, T.Nodes[FExportNode].First, '''' + Name + ''' cannot be exported to Java: its parameter ' +
            P.Name + ' is not a value of a type Java passes (Integer, Int64, Boolean, Char, Double, Single, string)');
      end;
    if LibExports.IndexOfName(Alias) >= 0 then
      RaiseAt(FProgram, T.Nodes[FExportNode].First, 'Duplicate export: ''' + Alias + '''');
    LibExports.Add(Alias + '=' + UnitDescOf(Self, S.UnitName) + '->' + S.JavaName + S.Proto);
  end;
end;

procedure TDroidCompiler.GenerateExports;
var
  Cls: TDexClass;
  Code: TDexCode;
  Done: TDexLabel;
  I, Words: Integer;
  Ref, Proto, Ret, Flag: string;
begin
  Cls := FDex.AddClass(ExportsClass, 'Ljava/lang/Object;', ACC_PUBLIC or ACC_FINAL);
  Flag := ExportsClass + '->$done:Z';
  Cls.AddField('$done', 'Z', ACC_PRIVATE or ACC_STATIC);
  { init: once - the units' initialization and the library's block (its main) }
  Code := Cls.AddMethod('init', '()V', ACC_PUBLIC or ACC_STATIC).Code;
  Code.Registers := 1;
  Done := Code.NewLabel;
  Code.I21c(OP_SGET_BOOLEAN, 0, drField, Flag);
  Code.I21t(OP_IF_NEZ, 0, Done);
  Code.I11n(OP_CONST_4, 0, 1);
  Code.I21c(OP_SPUT_BOOLEAN, 0, drField, Flag);
  Code.Invoke(OP_INVOKE_STATIC, FProgram.Desc + '->main()V', []);
  Code.Mark(Done);
  Code.I10x(OP_RETURN_VOID);
  { an export: its arguments, in the method's last registers, passed on as they came }
  for I := 0 to LibExports.Count - 1 do
  begin
    Ref := ValueFromIndex(LibExports, I);
    Proto := Copy(Ref, Pos('(', Ref), MaxInt);
    Ret := DexReturn(Proto);
    Words := DexArgWords(Proto, True);
    Code := Cls.AddMethod(LibExports.Names[I], Proto, ACC_PUBLIC or ACC_STATIC).Code;
    Code.Registers := Words + 2;
    Code.InvokeRange(OP_INVOKE_STATIC, Ref, 2, Words);
    if Ret = 'V' then Code.I10x(OP_RETURN_VOID)
    else if DexIsWide(Ret) then
    begin
      Code.I11x(OP_MOVE_RESULT_WIDE, 0);
      Code.I11x(OP_RETURN_WIDE, 0);
    end
    else if Ret[1] in ['L', '['] then
    begin
      Code.I11x(OP_MOVE_RESULT_OBJECT, 0);
      Code.I11x(OP_RETURN_OBJECT, 0);
    end
    else
    begin
      Code.I11x(OP_MOVE_RESULT, 0);
      Code.I11x(OP_RETURN, 0);
    end;
  end;
end;

procedure TDroidCompiler.GenerateMain;
const
  Act = 'Landroid/app/Activity;';
  Ctx = 'Landroid/content/Context;';
  View = 'Landroid/view/View;';
  TV = 'Landroid/widget/TextView;';
  SV = 'Landroid/widget/ScrollView;';
  Str = 'Ljava/lang/String;';
var
  P: TDroidUnit;
  Cls: TDexClass;
  M: TDexMethod;
  G: TGen;
  Code: TDexCode;
  TryS, TryE, Handler, After, Done: TDexLabel;

  { an override Method(Event)Z of the Activity: System's Hook(Event) first - True, the event taken -, else the Activity's
    own }
  procedure Dispatch(const Method, Event, Hook: string);
  begin
    Code := Cls.AddMethod(Method, '(' + Event + ')Z', ACC_PUBLIC).Code;
    Code.Registers := 3;                     // v0, this v1, the event v2
    Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->' + Hook + '(Ljava/lang/Object;)Z', [2]);
    Code.I11x(OP_MOVE_RESULT, 0);
    Done := Code.NewLabel;
    Code.I21t(OP_IF_EQZ, 0, Done);
    Code.I11x(OP_RETURN, 0);
    Code.Mark(Done);
    Code.Invoke(OP_INVOKE_SUPER, Act + '->' + Method + '(' + Event + ')Z', [1, 2]);
    Code.I11x(OP_MOVE_RESULT, 0);
    Code.I11x(OP_RETURN, 0);
  end;

  { an override Name(Arg) of the Activity that calls the Activity's own, then System's _ActivityEvent(Event) }
  procedure EventMethod(const Name, Arg: string; Event: Integer);
  begin
    if Arg = '' then
    begin
      Code := Cls.AddMethod(Name, '()V', ACC_PUBLIC).Code;
      Code.Registers := 2;                   // v0, this v1
      Code.Invoke(OP_INVOKE_SUPER, Act + '->' + Name + '()V', [1]);
    end
    else
    begin
      Code := Cls.AddMethod(Name, '(' + Arg + ')V', ACC_PUBLIC).Code;
      Code.Registers := 3;                   // v0, this v1, the argument v2
      Code.Invoke(OP_INVOKE_SUPER, Act + '->' + Name + '(' + Arg + ')V', [1, 2]);
    end;
    Code.I11n(OP_CONST_4, 0, Event);
    Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_ActivityEvent(I)V', [0]);
    Code.I10x(OP_RETURN_VOID);
  end;

  { an override Name(Arg): Boolean of the Activity that returns System's _Helper(Arg) }
  procedure HookMethod(const Name, Arg, Helper: string);
  begin
    Code := Cls.AddMethod(Name, '(' + Arg + ')Z', ACC_PUBLIC).Code;
    Code.Registers := 3;                     // this v1, the argument v2
    Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_' + Helper + '(Ljava/lang/Object;)Z', [2]);
    Code.I11x(OP_MOVE_RESULT, 0);
    Code.I11x(OP_RETURN, 0);
  end;

begin
  P := FProgram;
  FCur := P;
  { main(): the units' initialization, then the program's block }
  Cls := FDex.FindClass(P.Desc);
  M := Cls.AddMethod('main', '()V', ACC_PUBLIC or ACC_STATIC);
  G := TGen.Create(Self, P, M.Code, nil, nil);
  try
    G.Locals := TDScope.Create(nil);
    G.Invoke(OP_INVOKE_STATIC, P.Desc + '->$init()V', [], 0);
    if P.InitNode >= 0 then G.StmtList(P.InitNode);
    G.Finish(nil);
  finally
    G.GotoLabels.Free;
    G.Locals.Free;
    G.Free;
  end;
  if FLibrary then
  begin
    GenerateExports;
    Exit;
  end;
  { the Activity: runs main and shows what it wrote }
  Cls := FDex.AddClass(JavaDesc(AppPackage + '.Main'), Act, ACC_PUBLIC);
  Code := Cls.AddMethod('<init>', '()V', ACC_PUBLIC or ACC_CONSTRUCTOR).Code;
  Code.Registers := 1;
  Code.Invoke(OP_INVOKE_DIRECT, Act + '-><init>()V', [0]);
  Code.I10x(OP_RETURN_VOID);
  Code := Cls.AddMethod('onCreate', '(Landroid/os/Bundle;)V', ACC_PUBLIC).Code;
  Code.Registers := 8;                       // this v6, the bundle v7
  Code.Invoke(OP_INVOKE_SUPER, Act + '->onCreate(Landroid/os/Bundle;)V', [6, 7]);
  Code.I11n(OP_CONST_4, 0, ThemeMode);
  Code.I11n(OP_CONST_4, 1, ControlsLook);
  Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_SetLook(II)V', [0, 1]);
  Code.I31i(OP_CONST, 0, AppBarKind);
  Code.I31i(OP_CONST, 1, AppBarColor);
  Code.I31i(OP_CONST, 2, AppBarTitleColor);
  Code.I31i(OP_CONST, 3, AppBarElevation);
  Code.I21c(OP_CONST_STRING, 4, drString, AppBarSubtitle);
  Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_SetAppBar(IIIILjava/lang/String;)V', [0, 1, 2, 3, 4]);
  Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_SetActivity(Ljava/lang/Object;)V', [6]);
  TryS := Code.NewLabel;
  TryE := Code.NewLabel;
  Handler := Code.NewLabel;
  After := Code.NewLabel;
  { main once in a process: a new activity of the running program (Android's own, or the launcher's after Run's) shows
    its forms again, its output }
  Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_Started()Z', []);
  Code.I11x(OP_MOVE_RESULT, 3);
  Code.I21t(OP_IF_EQZ, 3, TryS);
  Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_Reattach()V', []);
  Code.Goto_(After);
  Code.Mark(TryS);
  Code.Invoke(OP_INVOKE_STATIC, P.Desc + '->main()V', []);
  Code.Mark(TryE);
  Code.Goto_(After);
  Code.Mark(Handler);
  Code.I11x(OP_MOVE_EXCEPTION, 0);
  Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_Unhandled(Ljava/lang/Throwable;)V', [0]);
  Code.Mark(After);
  Code.AddTry(TryS, TryE, '', Handler);
  Done := Code.NewLabel;
  Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_HasContent()Z', []);
  Code.I11x(OP_MOVE_RESULT, 3);
  Code.I21t(OP_IF_NEZ, 3, Done);
  Code.I21c(OP_NEW_INSTANCE, 1, drType, TV);
  Code.Invoke(OP_INVOKE_DIRECT, TV + '-><init>(' + Ctx + ')V', [1, 6]);
  Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_Output()' + Str, []);
  Code.I11x(OP_MOVE_RESULT_OBJECT, 2);
  Code.Invoke(OP_INVOKE_VIRTUAL, TV + '->setText(Ljava/lang/CharSequence;)V', [1, 2]);
  Code.I11n(OP_CONST_4, 5, 1);
  Code.Invoke(OP_INVOKE_VIRTUAL, TV + '->setTextIsSelectable(Z)V', [1, 5]);
  Code.I21s(OP_CONST_16, 3, 32);
  Code.Invoke(OP_INVOKE_VIRTUAL, View + '->setPadding(IIII)V', [1, 3, 3, 3, 3]);
  Code.I21c(OP_NEW_INSTANCE, 4, drType, SV);
  Code.Invoke(OP_INVOKE_DIRECT, SV + '-><init>(' + Ctx + ')V', [4, 6]);
  Code.Invoke(OP_INVOKE_VIRTUAL, View + '->setFitsSystemWindows(Z)V', [4, 5]);
  Code.Invoke(OP_INVOKE_VIRTUAL, 'Landroid/view/ViewGroup;->addView(' + View + ')V', [4, 1]);
  Code.Invoke(OP_INVOKE_VIRTUAL, Act + '->setContentView(' + View + ')V', [6, 4]);
  Code.Mark(Done);
  Code.I10x(OP_RETURN_VOID);
  { the options menu: System's hooks, which the Menus unit serves }
  HookMethod('onCreateOptionsMenu', 'Landroid/view/Menu;', 'OptionsMenu');
  HookMethod('onOptionsItemSelected', 'Landroid/view/MenuItem;', 'OptionsItem');
  { the lifecycle, to the Forms unit (System's ActivityStart ...): the application's events, the theme of the device }
  EventMethod('onStart', '', 1);
  EventMethod('onResume', '', 2);
  EventMethod('onPause', '', 3);
  EventMethod('onStop', '', 4);
  EventMethod('onConfigurationChanged', 'Landroid/content/res/Configuration;', 5);
  { an activity's answer and the user's to a permission request, to System's _ActivityResult and _PermissionsResult (the
    AndroidDevice unit's waits) }
  Code := Cls.AddMethod('onActivityResult', '(IILandroid/content/Intent;)V', ACC_PUBLIC).Code;
  Code.Registers := 4;                       // this v0, the request v1, the result v2, the intent v3
  Code.Invoke(OP_INVOKE_SUPER, Act + '->onActivityResult(IILandroid/content/Intent;)V', [0, 1, 2, 3]);
  Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_ActivityResult(IILjava/lang/Object;)V', [1, 2, 3]);
  Code.I10x(OP_RETURN_VOID);
  Code := Cls.AddMethod('onRequestPermissionsResult', '(I[Ljava/lang/String;[I)V', ACC_PUBLIC).Code;
  Code.Registers := 4;                       // this v0, the request v1, the permissions v2, the grants v3
  Code.Invoke(OP_INVOKE_SUPER, Act + '->onRequestPermissionsResult(I[Ljava/lang/String;[I)V', [0, 1, 2, 3]);
  Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_PermissionsResult(ILjava/lang/Object;Ljava/lang/Object;)V',
    [1, 2, 3]);
  Code.I10x(OP_RETURN_VOID);
  { the running program started again by an intent - a share, a link -: the activity's intent is it from now on, and
    System's _NewIntent tells the program }
  Code := Cls.AddMethod('onNewIntent', '(Landroid/content/Intent;)V', ACC_PUBLIC).Code;
  Code.Registers := 2;                       // this v0, the intent v1
  Code.Invoke(OP_INVOKE_SUPER, Act + '->onNewIntent(Landroid/content/Intent;)V', [0, 1]);
  Code.Invoke(OP_INVOKE_VIRTUAL, Act + '->setIntent(Landroid/content/Intent;)V', [0, 1]);
  Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_NewIntent(Ljava/lang/Object;)V', [1]);
  Code.I10x(OP_RETURN_VOID);
  { the device's keys: System's _KeyEvent first (the Forms unit's controls), the Activity's own dispatch for the rest; the
    touches the same way, System's _TouchEvent first (a drawer's swipe from the form's edge) }
  Dispatch('dispatchKeyEvent', 'Landroid/view/KeyEvent;', '_KeyEvent');
  Dispatch('dispatchTouchEvent', 'Landroid/view/MotionEvent;', '_TouchEvent');
end;

function TDroidCompiler.ReloadUnitText: string;
var
  I, K, J: Integer;
  U: TDroidUnit;
  Names, Frames: TStringList;
  Body, Calls, Stmts, FormClass, Why, Err: string;

  procedure AddUse(const Name: string);
  begin
    if not SameText(Name, 'System') and not SameText(Name, 'SysInit') and (Names.IndexOf(Name) < 0) then
      Names.Add(Name);
  end;

  { the statements of FormTexts[I]'s changes; False with ReloadWhy }
  function Changes(I: Integer; Frames: TStrings): Boolean;
  begin
    Result := False;
    K := ReloadFrom.IndexOf(FormTexts[I]);
    if K < 0 then
    begin
      ReloadWhy := Format('%s has a new form', [FormTexts[I]]);
      Exit;
    end;
    Stmts := DfmReloadText(TDroidAsset(ReloadFrom.Objects[K]).Data, TDroidAsset(FormTexts.Objects[I]).Data, Frames,
      FormClass, Why, Err);
    if Err <> '' then Why := Err;
    if Why <> '' then ReloadWhy := FormTexts[I] + ': ' + Why;
    Result := Why = '';
  end;

begin
  Result := '';
  Names := TStringList.Create;
  Frames := TStringList.Create;
  try
    for I := 0 to ReloadFrom.Count - 1 do
      if FormTexts.IndexOf(ReloadFrom[I]) < 0 then
      begin
        ReloadWhy := Format('the form of %s is no longer in the program', [ReloadFrom[I]]);
        Exit;
      end;
    { the forms and frames whose own texts changed: a frame's placed on a form gets all the form gives it again }
    for I := 0 to FormTexts.Count - 1 do
    begin
      if not Changes(I, nil) then Exit;
      if Stmts <> '' then Frames.Add(FormClass);
    end;
    AddUse('Classes');
    AddUse('Forms');
    Body := '';
    Calls := '';
    { a unit's form after those of the units it reads (its frames, its ancestor), which were read after it }
    for I := FormTexts.Count - 1 downto 0 do
    begin
      if not Changes(I, Frames) then Exit;
      if Stmts = '' then Continue;
      Inc(ReloadCount);
      U := TDroidUnit(FUnits.Objects[FUnits.IndexOf(FormTexts[I])]);
      for J := 0 to U.IntfUses.Count - 1 do AddUse(TDroidUnit(U.IntfUses[J]).Name);
      for J := 0 to U.ImplUses.Count - 1 do AddUse(TDroidUnit(U.ImplUses[J]).Name);
      AddUse(U.Name);
      { the statements' strings may hold a '%': no Format }
      Body := Body + 'procedure Change' + IntToStr(ReloadCount) + '(F: ' + FormClass + ');'#13#10'begin'#13#10'  with F do'#13#10 +
        '  begin'#13#10'    ' + Stmts + #13#10'  end;'#13#10'end;'#13#10#13#10;
      Calls := Calls + Format('  if C is %s then Change%d(%s(C));'#13#10, [FormClass, ReloadCount, FormClass]);
    end;
    if ReloadCount = 0 then Exit;
    Result := 'unit ' + ReloadUnit + ';'#13#10#13#10'interface'#13#10#13#10'procedure ApplyForms;'#13#10#13#10 +
      'implementation'#13#10#13#10'uses'#13#10'  ' + StringReplace(Trim(Names.Text), #13#10, ', ', [rfReplaceAll]) +
      ';'#13#10#13#10 + Body + 'procedure Change(C: TComponent);'#13#10'begin'#13#10 + Calls + 'end;'#13#10#13#10 +
      'procedure ApplyForms;'#13#10'begin'#13#10'  ApplyFormChanges(Change);'#13#10'end;'#13#10#13#10'end.'#13#10;
  finally
    Frames.Free;
    Names.Free;
  end;
end;
function TDroidCompiler.CompileProgram(const FileName: string; out Dex: string): Boolean;
var
  U: TDroidUnit;
  I: Integer;

  procedure DeclareAll;
  var
    I: Integer;
    Changed: Boolean;
  begin
    repeat
      Changed := False;
      for I := 0 to FUnits.Count - 1 do
        if not TDroidUnit(FUnits.Objects[I]).ImplDone then
        begin
          DeclareImpl(TDroidUnit(FUnits.Objects[I]));
          Changed := True;
          Break;
        end;
    until not Changed;
  end;

begin
  Result := False;
  Dex := '';
  for I := 0 to FormTexts.Count - 1 do FormTexts.Objects[I].Free;
  FormTexts.Clear;
  ReloadWhy := '';
  ReloadCount := 0;
  FReloadFile := '';
  FReloadText := '';
  ErrorText := '';
  ErrorFile := '';
  ErrorLine := 0;
  ErrorCol := 0;
  FreeAndNil(FDex);
  FDex := TDexFile.Create;
  FCur := nil;
  FTotalLines := 0;
  try
    FSystem := LoadUnit('System', -1);
    DeclareImpl(FSystem);
    U := TDroidUnit.Create;
    U.FileName := ExpandFileName(FileName);
    U.Name := ChangeFileExt(ExtractFileName(FileName), '');
    U.IsProgram := True;
    FProgram := U;
    FCur := U;
    ParseUnit(U);
    if (U.Tree.NodeCount = 0) or (U.Tree.Nodes[0].Kind <> pnProgram) then RaiseAt(U, 0, 'PROGRAM expected');
    FLibrary := (U.Tree.Token(0).Kind = tkKeyword) and (U.Tree.Token(0).Keyword = kwLibrary);
    FExportNode := -1;
    LibExports.Clear;
    if (U.Tree.Token(0).Kind = tkKeyword) and (U.Tree.Token(0).Keyword in [kwProgram, kwLibrary]) then
      U.Name := U.Tree.TokenStr(1);
    NameUnit(U);
    FUnits.AddObject(U.Name, U);
    DeclareIntf(U);
    DeclareAll;
    { Apply Form Changes: the unit of the changes, beside the program's (none changed: no DEX) }
    if ReloadFrom <> nil then
    begin
      FReloadText := ReloadUnitText;
      if FReloadText = '' then
      begin
        Result := True;
        Exit;
      end;
      FReloadFile := ExtractFilePath(U.FileName) + ReloadUnit + '.pas';
      LoadUnit(ReloadUnit, -1, FReloadFile);
      DeclareAll;
    end;
    if FLibrary then ResolveExports;
    MarkAddressed;
    FOrder.Clear;
    for I := 0 to FUnits.Count - 1 do
    begin
      GenerateUnit(TDroidUnit(FUnits.Objects[I]));
      FOrder.Add(FUnits.Objects[I]);
    end;
    GenerateMain;
    if ReloadFrom <> nil then Dex := FDex.BuildPackage(ReloadPackage) else Dex := FDex.Build;
    Result := True;
  except
    on E: EDroid do
    begin
      ErrorText := E.Message;
      ErrorFile := E.FileName;
      ErrorLine := E.Line;
      ErrorCol := E.Col;
    end;
    on E: EDex do
    begin
      ErrorText := 'DEX: ' + E.Message;
      if FCur <> nil then ErrorFile := FCur.FileName;
    end;
    on E: Exception do
    begin
      ErrorText := 'Internal error: ' + E.ClassName + ': ' + E.Message;
      if FCur <> nil then ErrorFile := FCur.FileName;
    end;
  end;
end;

function TDroidCompiler.ProgramClassDesc: string;
begin
  if FProgram <> nil then Result := FProgram.Desc else Result := '';
end;

procedure TDroidCompiler.DumpModel(Strings: TStrings);
var
  I, J: Integer;
  T: TDType;
  S: TDSym;
  Super, St: string;

  procedure Accessor(const Kind, OwnerDesc, Prop, PropDesc: string; Acc: TDSym);
  begin
    if Acc = nil then Exit;
    if Acc.Kind = dsRoutine then
      Strings.Add(Kind + '|' + OwnerDesc + '|' + Prop + '|' + PropDesc + '|' + Acc.JavaName + '|' + Acc.Proto)
    else if Acc.Kind = dsField then
      Strings.Add(Kind + '|' + OwnerDesc + '|' + Prop + '|' + PropDesc + '|' + Acc.JavaName + '|' + Acc.Typ.Desc);
  end;

begin
  if Strings = nil then Exit;
  for I := 0 to FTypes.Count - 1 do
  begin
    T := TDType(FTypes[I]);
    if not (T.Kind in [dtClass, dtInterface]) then Continue;
    if (T.Name = '') or (T.Desc = '') or (T.Members = nil) then Continue;
    if T.Forward then Continue;
    Super := '';
    if T.Parent <> nil then Super := T.Parent.Desc;
    Strings.Add('C|' + T.Name + '|' + T.Desc + '|' + Super);
    for J := 0 to T.Members.Count - 1 do
    begin
      S := T.Members.Item(J);
      if S = nil then Continue;
      if S.Kind = dsRoutine then
      begin
        if (S.JavaName <> '') and (S.Proto <> '') then
        begin
          if rfStatic in S.Flags then St := '1' else St := '0';
          Strings.Add('M|' + T.Desc + '|' + S.JavaName + '|' + S.Proto + '|' + St);
        end;
      end
      else if S.Kind = dsProperty then
      begin
        if S.Typ <> nil then
        begin
          Accessor('G', T.Desc, S.Name, S.Typ.Desc, S.ReadSym);
          Accessor('S', T.Desc, S.Name, S.Typ.Desc, S.WriteSym);
          { a default array property (Items[i], Strings[i]): its getter and setter, so obj[i] / obj[i] = v call them }
          if S.IsDefault and (S.ReadSym <> nil) and (S.ReadSym.Kind = dsRoutine) then
          begin
            St := S.ReadSym.JavaName + '|' + S.ReadSym.Proto + '|';
            if (S.WriteSym <> nil) and (S.WriteSym.Kind = dsRoutine) then
              St := St + S.WriteSym.JavaName + '|' + S.WriteSym.Proto
            else
              St := St + '|';
            Strings.Add('D|' + T.Desc + '|' + St);
          end;
        end;
      end;
    end;
  end;
end;

{ the units' free routines, so C++ code can call the RTL's own procedures (ShowMessage ...): each a static method of its
  unit's class (U.Desc); the result descriptor is the method prototype's tail ('V' for a procedure) }
procedure TDroidCompiler.DumpRoutines(ExtFuncs: TStrings);
var
  I, J, P: Integer;
  U: TDroidUnit;
  R: TDSym;
  Proto, Ret: string;
begin
  if ExtFuncs = nil then Exit;
  for I := 0 to FUnits.Count - 1 do
  begin
    U := TDroidUnit(FUnits.Objects[I]);
    if (U = nil) or (U.Routines = nil) or (U.Desc = '') then Continue;
    for J := 0 to U.Routines.Count - 1 do
    begin
      R := TDSym(U.Routines[J]);
      if (R = nil) or (R.Kind <> dsRoutine) or (R.JavaName = '') then Continue;
      Proto := R.Proto;
      if (Proto = '') or (Proto[1] <> '(') then Continue;
      P := Pos(')', Proto);
      if P = 0 then Continue;
      Ret := Copy(Proto, P + 1, MaxInt);
      if ExtFuncs.IndexOfName(R.Name) < 0 then
        ExtFuncs.Add(R.Name + '=' + U.Desc + '|' + R.JavaName + '|' + Proto + '|' + Ret);
    end;
  end;
end;

end.
