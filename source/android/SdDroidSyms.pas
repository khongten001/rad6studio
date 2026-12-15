{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit SdDroidSyms;

{ D6 Studio - the Android compiler's model of a program: types (TDType), symbols (TDSym) and scopes (TDScope).

  How Pascal maps onto the Java virtual machine:
  * Integer, Cardinal, Byte, Word, SmallInt, ShortInt, enumerations, Char: int / char ('I', 'C'), Int64 'J',
    Boolean 'Z', Double, Real, Extended 'D', Single 'F', string Java's String;
  * a class of the program: a Java class named <unit>.<Class> (the unit's name in lower case as the package); TObject
    is the runtime's; a class an import unit declares with the directive $JAVA 'pkg/Name' before it is that Java class;
  * arrays: Java arrays (a static array keeps its low bound), sets of up to 64 elements: long;
  * a unit: a Java class <unit>.<Unit> holding its variables as static fields and its routines as static methods. }

interface

uses
  SysUtils, Classes, SdHash;

type
  TDTypeKind = (dtVoid, dtInt, dtInt64, dtBool, dtChar, dtFloat, dtString, dtEnum, dtSet, dtArray, dtDynArray,
    dtOpenArray, dtRecord, dtClass, dtClassRef, dtInterface, dtProc, dtNil, dtUntyped,
    { a typed pointer ^T: System's TPtr - an array and the index of its element (Elem: T; PointeeName: T's name until it
      is declared, a pointer type may come before it) }
    dtPointer,
    { a file - TextFile (IsText), file of T (Elem T), file (Elem nil): System's TFileVar }
    dtFile,
    { Variant, OleVariant: a java.lang.Object - an Integer, Long, Double, Boolean or String, System's Null object, nil
      (Unassigned), a variant array (System's TVarArray) }
    dtVariant);

  TDScope = class;
  TDSym = class;

  TDType = class
  public
    Kind: TDTypeKind;
    Name: string;
    Desc: string;                  // its JVM descriptor
    Low, High: Int64;              // ordinal types: the range; a static array: its index range
    Bits: Integer;                 // dtInt: 8, 16, 32; dtFloat: 32, 64
    Unsigned: Boolean;
    Elem: TDType;                  // arrays, sets: the element; a class reference: the class; a subrange: the base
    Members: TDScope;              // records, classes, interfaces
    Parent: TDType;                // a class's or interface's ancestor
    Interfaces: TList;             // a class's interfaces (TDType)
    IsJava: Boolean;               // declared after the directive $JAVA: a Java class; members by their Java names
    JavaRoot: Boolean;             // a class of the program whose root is a Java class (not TObject)
    Guid: string;                  // an interface's identification, '{...}' ('' none)
    Abstract: Boolean;
    Forward: Boolean;              // declared 'class;', its body to come
    EnumNames: TStringList;        // an enumeration's values
    Sym: TDSym;                    // the type's symbol (nil: anonymous)
    UnitName: string;              // the unit that declares it
    ProcRoutine: TDSym;            // dtProc: the signature (a routine symbol without body)
    OfObject: Boolean;             // dtProc: a method pointer
    IsPacked: Boolean;             // a packed record: its fields without alignment
    PointeeName: string;           // dtPointer: the pointee's name while it is not declared yet
    IsText: Boolean;               // dtFile: a text file
    { an old-style object type: a record (a value, copied on assignment) with methods and an ancestor (Parent) }
    ObjectType: Boolean;
    { a record with a variant part: its bytes from the variant part on - the field $v, a static array of Byte at the
      part's offset -, its fields' offsets (TDSym.Offset), Delphi 7's size and alignment, worked out at its declaration }
    VarStore: TDSym;
    DSize, DAlign: Integer;
    constructor Create(AKind: TDTypeKind; const AName, ADesc: string);
    destructor Destroy; override;
    function IsOrdinal: Boolean;
    function IsObject: Boolean;    // a reference on the JVM (strings, arrays, classes ...)
    function IsWide: Boolean;      // two registers: Int64, Double, a set of up to 64 elements
    { a set of elements above 63 (set of Char ...): a java.util.BitSet, copied on assignment as a record (Bits 0) }
    function IsBigSet: Boolean;
    function InheritsFrom(T: TDType): Boolean;
    function DisplayName: string;
  end;

  { dsVarField: a field of a record's variant part, its value in the record's bytes (TDType.VarStore) at its Offset }
  TDSymKind = (dsConst, dsVar, dsType, dsRoutine, dsProperty, dsUnit, dsField, dsVarField);
  TDVarPlace = (vpGlobal, vpLocal, vpParam, vpResult);
  TDParamMode = (pmValue, pmConst, pmVar, pmOut);

  TDRoutineFlag = (rfFunction, rfConstructor, rfDestructor, rfClassMethod, rfVirtual, rfOverride, rfAbstract,
    rfOverload, rfForward, rfExternal, rfStatic, rfJavaStatic, rfIntrinsic, rfReintroduce, rfDynamic);
  TDRoutineFlags = set of TDRoutineFlag;

  TDConstValue = record
    Typ: TDType;
    I: Int64;
    F: Double;
    S: string;
  end;

  TDSym = class
  public
    Name: string;
    Kind: TDSymKind;
    Typ: TDType;
    UnitName: string;
    Owner: TDType;                 // a member's class, record or interface
    Node: Integer;                 // its declaration's node
    Visibility: Integer;           // 0 private .. 3 published
    { constants }
    Value: TDConstValue;
    { variables, fields, parameters }
    Place: TDVarPlace;
    Reg: Integer;                  // a local's register, a parameter's index
    Mode: TDParamMode;
    Boxed: Boolean;                // a var parameter: held in a one-element array
    Untyped: Boolean;              // an untyped var / const parameter: an object
    Default: Integer;              // a parameter's default value's node (-1 none)
    JavaName: string;              // the field's or method's name on the JVM
    Offset: Integer;               // a field of a record with a variant part: its offset in Delphi 7's layout
    AliasOf: TDSym;                // a variable declared absolute: the variable whose place it names
    IsStatic: Boolean;             // a class field or a unit's variable
    { a threadvar: its box (Boxed) one per thread, slot ThreadSlot of the array its unit's ThreadLocal $tv gives }
    IsThreadVar: Boolean;
    ThreadSlot: Integer;
    { routines }
    Flags: TDRoutineFlags;
    Params: TList;                 // TDSym (dsVar, vpParam)
    ResultType: TDType;            // nil: a procedure
    Body: Integer;                 // the routine's node (-1: none)
    Impl: TDSym;                   // a declaration's implementation
    Intrinsic: Integer;            // the compiler's own routines
    Overloads: TDSym;              // the next routine of the name in its scope
    Locals: TDScope;
    Overridden: TDSym;             // the ancestor's method an override replaces
    Outer: TDSym;                  // a nested routine's enclosing one
    { a nested routine of a routine: its first argument is that routine's frame, an array of the boxes of its
      parameters and variables (slot 0 the frame of the routine around it) }
    FrameParam: Boolean;
    FrameSlot: Integer;            // a parameter or variable of a routine with nested routines: its box's slot (0 none)
    Home: TDSym;                   // a parameter, variable or Result: the routine it belongs to (nil: the program's)    { properties }
    ReadSym, WriteSym: TDSym;
    IndexParams: TList;            // an array property's parameters
    PropIndex: Integer;            // an index specifier (MaxInt: none)
    IsDefault: Boolean;
    constructor Create(AKind: TDSymKind; const AName: string);
    destructor Destroy; override;
    function ParamCount: Integer;
    function Param(I: Integer): TDSym;
    { the JVM prototype: '(params)Result', with 'this' left out }
    function Proto: string;
    { Other takes the same parameters by their Pascal types: its prototype, and Integer apart from Cardinal, Byte from
      ShortInt ... - which the JVM's int holds alike }
    function SameHeading(Other: TDSym): Boolean;
    function IsMethod: Boolean;
  end;

  { names to symbols, without regard to case; a name may have several routines (overloads, chained) }
  TDScope = class
  private
    FMap: TTextMap;
    FList: TList;
  public
    Parent: TDScope;               // the scope searched next
    Owner: TDType;                 // a class's or record's members
    constructor Create(AParent: TDScope);
    destructor Destroy; override;
    { adds S; a routine joins the routines of its name as an overload; False: the name is taken by another kind }
    function Add(S: TDSym): Boolean;
    function FindHere(const Name: string): TDSym;
    function Find(const Name: string): TDSym;
    function Count: Integer;
    function Item(I: Integer): TDSym;
  end;

{ a class's member, its ancestors searched too }
function FindMember(T: TDType; const Name: string): TDSym;
{ the descriptor of a Java class name 'android/widget/TextView' or 'android.widget.TextView' }
function JavaDesc(const JavaName: string): string;
{ the descriptor of class Name in Java's package Pkg: 'Lunit1/TForm1;' }
function ClassDesc(const Pkg, Name: string): string;
{ the Java package of a unit's classes: its name in lower case }
function UnitPackage(const UnitName: string): string;
{ Delphi 7's layout of a value of type T - what SizeOf gives, and the layout of raw memory, variant records and typed files:
  its size in bytes, its alignment ($A8: a field on a boundary of its own alignment up to 8; a packed record's fields
  on none), $Z1 enumerations; a string, an object, a pointer 4 bytes, a method pointer 8 }
function DelphiSize(T: TDType): Integer;
function DelphiAlign(T: TDType): Integer;
{ record T's size in Delphi 7's layout, and its fields' offsets into Offsets (one an Integer for each field of its members,
  in their order; nil: not wanted) }
function DelphiRecordLayout(T: TDType; Offsets: TList): Integer;
{ the offset of record T's field S (a dsField or dsVarField of its members) in Delphi 7's layout }
function DelphiFieldOffset(T: TDType; S: TDSym): Integer;
{ a class descriptor's package and simple name: 'Lunit1/TForm1;' -> 'unit1', 'TForm1' }
function DescPackage(const Desc: string): string;
function DescSimpleName(const Desc: string): string;
{ the descriptor of T as an array's element: Byte and ShortInt are Java's bytes there (byte[], as Java's APIs take
  them), elsewhere ints }
function ElemDesc(T: TDType): string;

implementation

constructor TDType.Create(AKind: TDTypeKind; const AName, ADesc: string);
begin
  inherited Create;
  Kind := AKind;
  Name := AName;
  Desc := ADesc;
  Bits := 32;
end;

destructor TDType.Destroy;
begin
  Members.Free;
  Interfaces.Free;
  EnumNames.Free;
  inherited;
end;

function TDType.IsOrdinal: Boolean;
begin
  Result := Kind in [dtInt, dtInt64, dtBool, dtChar, dtEnum];
end;

function TDType.IsObject: Boolean;
begin
  Result := Kind in [dtString, dtSet, dtArray, dtDynArray, dtOpenArray, dtRecord, dtClass, dtClassRef, dtInterface,
    dtProc, dtNil, dtPointer, dtFile, dtVariant];
  if Kind = dtSet then Result := Bits = 0;         // a set is a long, a large one a BitSet
end;

function TDType.IsWide: Boolean;
begin
  Result := (Kind = dtInt64) or ((Kind = dtSet) and (Bits <> 0)) or ((Kind = dtFloat) and (Bits = 64));
end;

function TDType.IsBigSet: Boolean;
begin
  Result := (Kind = dtSet) and (Bits = 0);
end;

function TDType.InheritsFrom(T: TDType): Boolean;
var
  C: TDType;
  I: Integer;
begin
  C := Self;
  while C <> nil do
  begin
    if C = T then
    begin
      Result := True;
      Exit;
    end;
    if C.Interfaces <> nil then
      for I := 0 to C.Interfaces.Count - 1 do
        if TDType(C.Interfaces[I]).InheritsFrom(T) then
        begin
          Result := True;
          Exit;
        end;
    C := C.Parent;
  end;
  Result := False;
end;

function TDType.DisplayName: string;
begin
  if Name <> '' then
    Result := Name
  else
    case Kind of
      dtArray, dtDynArray, dtOpenArray: Result := 'array';
      dtSet: Result := 'set';
      dtProc: Result := 'procedure';
      dtRecord: Result := 'record';
      dtNil: Result := 'Pointer';
      dtPointer: if Elem <> nil then Result := '^' + Elem.DisplayName else Result := '^' + PointeeName;
      dtFile: if Elem <> nil then Result := 'file of ' + Elem.DisplayName else Result := 'file';
      dtVariant: Result := 'Variant';
    else
      Result := '?';
    end;
end;

constructor TDSym.Create(AKind: TDSymKind; const AName: string);
begin
  inherited Create;
  Kind := AKind;
  Name := AName;
  Body := -1;
  Node := -1;
  Default := -1;
  Reg := -1;
  PropIndex := MaxInt;
  Visibility := 2;
end;

destructor TDSym.Destroy;
var
  I: Integer;
begin
  if Params <> nil then
    for I := 0 to Params.Count - 1 do TObject(Params[I]).Free;
  Params.Free;
  if IndexParams <> nil then
    for I := 0 to IndexParams.Count - 1 do TObject(IndexParams[I]).Free;
  IndexParams.Free;
  Locals.Free;
  inherited;
end;

function TDSym.ParamCount: Integer;
begin
  if Params = nil then Result := 0 else Result := Params.Count;
end;

function TDSym.Param(I: Integer): TDSym;
begin
  Result := Params[I];
end;

function TDSym.SameHeading(Other: TDSym): Boolean;
var
  I: Integer;
  A, B: TDType;
begin
  Result := Proto = Other.Proto;
  if Result then
    for I := 0 to ParamCount - 1 do
    begin
      A := Param(I).Typ;
      B := Other.Param(I).Typ;
      if (A <> B) and (A <> nil) and (B <> nil) and ((A.Kind <> B.Kind) or (A.Bits <> B.Bits) or
        (A.Unsigned <> B.Unsigned)) then
      begin
        Result := False;
        Exit;
      end;
    end;
end;

function TDSym.Proto: string;
var
  I: Integer;
  P: TDSym;
begin
  Result := '(';
  if FrameParam then Result := Result + '[Ljava/lang/Object;';
  for I := 0 to ParamCount - 1 do
  begin
    P := Param(I);
    if P.Boxed then Result := Result + '[' + ElemDesc(P.Typ) else Result := Result + P.Typ.Desc;
  end;
  Result := Result + ')';
  if ResultType = nil then Result := Result + 'V' else Result := Result + ResultType.Desc;
end;

function TDSym.IsMethod: Boolean;
begin
  Result := (Kind = dsRoutine) and (Owner <> nil);
end;

constructor TDScope.Create(AParent: TDScope);
begin
  inherited Create;
  Parent := AParent;
  FMap := TTextMap.Create(16);
  FList := TList.Create;
end;

destructor TDScope.Destroy;
var
  I: Integer;
  S, N: TDSym;
begin
  for I := 0 to FList.Count - 1 do
  begin
    S := FList[I];
    while S <> nil do
    begin
      N := S.Overloads;
      S.Free;
      S := N;
    end;
  end;
  FMap.Free;
  FList.Free;
  inherited;
end;

function TDScope.Add(S: TDSym): Boolean;
var
  Old: TObject;
  O: TDSym;
  K: Integer;
  Clash: Boolean;
begin
  Result := True;
  if FMap.Find(S.Name, Old) then
  begin
    O := TDSym(Old);
    if (O.Kind = dsRoutine) and (S.Kind = dsRoutine) then
    begin
      { overloads the JVM would take for one method (Integer's and Cardinal's var parameters: int[]) get names of
        their own }
      K := 1;
      Clash := False;
      repeat
        if (O.Proto = S.Proto) and not O.SameHeading(S) then Clash := True;
        if O.Overloads = nil then Break;
        O := O.Overloads;
        Inc(K);
      until False;
      if Clash then S.JavaName := S.JavaName + '$' + IntToStr(K);
      O.Overloads := S;
    end
    else
      Result := False;
    Exit;
  end;
  FMap.Add(S.Name, S);
  FList.Add(S);
end;

function TDScope.FindHere(const Name: string): TDSym;
var
  O: TObject;
begin
  if FMap.Find(Name, O) then Result := TDSym(O) else Result := nil;
end;

function TDScope.Find(const Name: string): TDSym;
var
  S: TDScope;
begin
  S := Self;
  while S <> nil do
  begin
    Result := S.FindHere(Name);
    if Result <> nil then Exit;
    S := S.Parent;
  end;
  Result := nil;
end;

function TDScope.Count: Integer;
begin
  Result := FList.Count;
end;

function TDScope.Item(I: Integer): TDSym;
begin
  Result := FList[I];
end;

function FindMember(T: TDType; const Name: string): TDSym;
var
  I: Integer;
begin
  while T <> nil do
  begin
    if T.Members <> nil then
    begin
      Result := T.Members.FindHere(Name);
      if Result <> nil then Exit;
    end;
    if (T.Kind = dtInterface) and (T.Interfaces <> nil) then
      for I := 0 to T.Interfaces.Count - 1 do
      begin
        Result := FindMember(TDType(T.Interfaces[I]), Name);
        if Result <> nil then Exit;
      end;
    T := T.Parent;
  end;
  Result := nil;
end;

function JavaDesc(const JavaName: string): string;
begin
  Result := 'L' + StringReplace(JavaName, '.', '/', [rfReplaceAll]) + ';';
end;

function ClassDesc(const Pkg, Name: string): string;
begin
  Result := 'L' + Pkg + '/' + Name + ';';
end;

{ an object type or one of its ancestors declares a virtual method: its instances have Delphi 7's VMT link }
function HasVmt(T: TDType): Boolean;
var
  I: Integer;
  S: TDSym;
begin
  Result := False;
  while (T <> nil) and not Result do
  begin
    if T.Members <> nil then
      for I := 0 to T.Members.Count - 1 do
      begin
        S := T.Members.Item(I);
        while S <> nil do
        begin
          if (S.Kind = dsRoutine) and (rfVirtual in S.Flags) then Result := True;
          S := S.Overloads;
        end;
      end;
    T := T.Parent;
  end;
end;

function DelphiAlign(T: TDType): Integer;
var
  I, A: Integer;
  S: TDSym;
begin
  Result := 1;
  if T = nil then Exit;
  case T.Kind of
    dtArray: Result := DelphiAlign(T.Elem);
    dtSet: Result := 1;
    dtRecord:
      if T.VarStore <> nil then
        Result := T.DAlign
      else if not T.IsPacked and (T.Members <> nil) then
      begin
        for I := 0 to T.Members.Count - 1 do
        begin
          S := T.Members.Item(I);
          if S.Kind <> dsField then Continue;
          A := DelphiAlign(S.Typ);
          if A > Result then Result := A;
        end;
        { an object: its ancestors' fields and the VMT link too }
        if T.ObjectType and (T.Parent <> nil) and (DelphiAlign(T.Parent) > Result) then Result := DelphiAlign(T.Parent);
        if T.ObjectType and HasVmt(T) and (Result < 4) then Result := 4;
      end;
  else
    Result := DelphiSize(T);
    if Result > 8 then Result := 8;
    if Result < 1 then Result := 1;
  end;
end;

function DelphiRecordLayout(T: TDType; Offsets: TList): Integer;
var
  I, A: Integer;
  S: TDSym;
begin
  Result := 0;
  if T.Members = nil then Exit;
  if T.ObjectType then
  begin
    { an object (measured with dcc32): its fields after its ancestor's size, the VMT link (4 bytes) after the fields of
      the first type that declares a virtual method, the size not rounded up }
    if T.Parent <> nil then Result := DelphiRecordLayout(T.Parent, nil);
    for I := 0 to T.Members.Count - 1 do
    begin
      S := T.Members.Item(I);
      if S.Kind <> dsField then Continue;
      if not T.IsPacked then
      begin
        A := DelphiAlign(S.Typ);
        Result := (Result + A - 1) div A * A;
      end;
      if Offsets <> nil then Offsets.Add(Pointer(Result));
      Inc(Result, DelphiSize(S.Typ));
    end;
    if HasVmt(T) and not HasVmt(T.Parent) then Result := (Result + 3) div 4 * 4 + 4;
    Exit;
  end;
  if T.VarStore <> nil then
  begin
    { worked out at the declaration }
    if Offsets <> nil then
      for I := 0 to T.Members.Count - 1 do
        if T.Members.Item(I).Kind = dsField then Offsets.Add(Pointer(T.Members.Item(I).Offset));
    Result := T.DSize;
    Exit;
  end;
  for I := 0 to T.Members.Count - 1 do
  begin
    S := T.Members.Item(I);
    if S.Kind <> dsField then Continue;
    if not T.IsPacked then
    begin
      A := DelphiAlign(S.Typ);
      Result := (Result + A - 1) div A * A;
    end;
    if Offsets <> nil then Offsets.Add(Pointer(Result));
    Inc(Result, DelphiSize(S.Typ));
  end;
  A := DelphiAlign(T);
  Result := (Result + A - 1) div A * A;
end;

function DelphiFieldOffset(T: TDType; S: TDSym): Integer;
var
  Offsets: TList;
  I, K: Integer;
begin
  Result := S.Offset;
  if (T.VarStore <> nil) or (S.Kind = dsVarField) then Exit;
  Offsets := TList.Create;
  try
    DelphiRecordLayout(T, Offsets);
    K := 0;
    for I := 0 to T.Members.Count - 1 do
      if T.Members.Item(I).Kind = dsField then
      begin
        if T.Members.Item(I) = S then Result := Integer(Offsets[K]);
        Inc(K);
      end;
  finally
    Offsets.Free;
  end;
end;

function DelphiSize(T: TDType): Integer;
var
  Count: Int64;
begin
  Result := 0;
  if T = nil then Exit;
  case T.Kind of
    dtInt: Result := T.Bits div 8;
    dtInt64: Result := 8;
    dtBool, dtChar: Result := 1;
    dtFloat: Result := T.Bits div 8;
    dtEnum:
      begin
        Count := T.High - T.Low + 1;
        if Count <= 256 then Result := 1 else if Count <= 65536 then Result := 2 else Result := 4;
      end;
    dtSet:
      begin
        { set of Char: Delphi 7's Char has 256 values, Android's 65536 }
        if T.Elem = nil then Result := 32
        else if (T.Elem.Kind = dtChar) and (T.Elem.High > 255) then Result := 32 - T.Elem.Low div 8
        else Result := T.Elem.High div 8 - T.Elem.Low div 8 + 1;
        if Result = 3 then Result := 4;
      end;
    dtArray: Result := (T.High - T.Low + 1) * DelphiSize(T.Elem);
    dtRecord: Result := DelphiRecordLayout(T, nil);
    dtProc: if T.OfObject then Result := 8 else Result := 4;
    { Delphi 7's TTextRec and TFileRec }
    dtFile: if T.IsText then Result := 460 else Result := 332;
    dtVariant: Result := 16;
    dtString, dtDynArray, dtOpenArray, dtClass, dtClassRef, dtInterface, dtNil, dtPointer: Result := 4;
  end;
end;
function UnitPackage(const UnitName: string): string;
begin
  Result := LowerCase(UnitName);
end;

function DescPackage(const Desc: string): string;
var
  P: Integer;
begin
  Result := '';
  P := Length(Desc);
  while (P > 1) and (Desc[P] <> '/') do Dec(P);
  if P > 2 then Result := Copy(Desc, 2, P - 2);
end;

function DescSimpleName(const Desc: string): string;
var
  P: Integer;
begin
  Result := Desc;
  if (Result <> '') and (Result[Length(Result)] = ';') then SetLength(Result, Length(Result) - 1);
  if (Result <> '') and (Result[1] = 'L') then Delete(Result, 1, 1);
  P := Length(Result);
  while (P > 0) and (Result[P] <> '/') do Dec(P);
  Result := Copy(Result, P + 1, MaxInt);
end;

function ElemDesc(T: TDType): string;
begin
  if (T.Kind = dtInt) and (T.Bits = 8) then Result := 'B' else Result := T.Desc;
end;

end.
