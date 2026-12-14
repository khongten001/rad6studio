unit SdDroidIr;
{ The intermediate representation that the C++ front end (and, later, the Pascal front end) lower to, and that
  SdDroidGen turns into Dalvik through SdDex. Everything a front end resolves - names, overloads, types - is
  written on the node, so the generator never looks anything up.

  A node is a kind, an optional resolved symbol (a local, a field, a method, the class), a type descriptor
  (JVM: I J F D Z C V, an object's Lname;, an array's [..), an operator/name text, literal values, and ordered
  children. This unit is language-independent: it knows nothing of Pascal or C++ syntax. }

interface

uses
  SysUtils, Classes;

type
  { the value types the subset maps onto (the JVM primitives plus the reference kinds) }
  TSdTypeKind = (tyVoid, tyInt, tyLong, tyFloat, tyDouble, tyBool, tyChar, tyByte, tyShort,
    tyString, tyObject, tyArray, tyPointer, tyNull);

  TSdSymKind = (skLocal, skParam, skField, skStaticField, skMethod, skClass, skThis, skUnit);

  { a resolved symbol. A local/parameter carries its register once the generator allocates it; a field carries
    its owner and its index; a method its owner, name and prototype. }
  TSdSym = class
  public
    Name: string;          // the source name
    Kind: TSdSymKind;
    Desc: string;          // its type, as a JVM descriptor ('I', 'Ljava/lang/String;', '[I', 'V' for a method's return)
    Owner: string;         // a member's class descriptor; '' for a local or a free method
    JvmName: string;       // the name in the DEX (a mangled name for a C++ overload/const method)
    Proto: string;         // a method's prototype '(...)R'
    IsStatic: Boolean;
    IsConst: Boolean;      // a const member function (mangled to name$c when a non-const sibling exists)
    IsAbstract: Boolean;   // a pure-virtual member function (declared '= 0'): no code, the class is abstract
    IsSet: Boolean;        // a Set<T> value: an int, its elements bits (listed, shifted, tested as one)
    Reg: Integer;          // a local/parameter's register (set by the generator)
    Slot: Integer;         // a field's index in its class (set by the generator's caller)
    constructor Create(AKind: TSdSymKind; const AName, ADesc: string);
    { the field's reference 'Lowner;->name:Desc', or the method's 'Lowner;->name(proto)ret' }
    function FieldRef: string;
    function MethodRef: string;
    function ArrayDesc: string; // '[' + Desc
  end;

  TSdIrKind = (
    { statements }
    ikBlock, ikVarDecl, ikLocal, ikAssign, ikCall, ikIf, ikWhile, ikDo, ikRepeat, ikFor, ikCase, ikSwitch,
    ikTry, ikRaise, ikReturn, ikBreak, ikContinue, ikGoto, ikLabel, ikExprStmt, ikThrow,
    { expressions }
    ikIdent, ikField, ikIndex, ikDeref, ikAddr, ikConstInt, ikConstLong, ikConstFloat, ikConstDouble,
    ikConstStr, ikConstNull, ikBool, ikBin, ikUn, ikCast, ikNew, ikDelete, ikCallExpr, ikThis, ikNewArray,
    ikArrayLen, ikResize,
    ikMethodPtr);   { a method pointer: a TMethod of the receiver (child 0) and the method (Sym) }

  TSdIrNode = class
  public
    Kind: TSdIrKind;
    Text: string;          // the operator ('+', '<', 'add', ...), a label's name, a call's method name
    Sym: TSdSym;           // the resolved symbol (a method for a call, a field for a field, a local for an ident)
    Desc: string;          // the node's result type, as a JVM descriptor
    IntValue: Int64;
    FloatValue: Extended;
    StrValue: string;
    Line, Col: Integer;
    Kids: TList;           // owned children, in source order
    constructor Create(AKind: TSdIrKind);
    destructor Destroy; override;
    function Add(AKind: TSdIrKind): TSdIrNode;
    procedure AddNode(Node: TSdIrNode);
    function Count: Integer;
    function Kid(I: Integer): TSdIrNode;
  end;

{ JVM descriptor helpers }
function SdDescOf(kind: TSdTypeKind): string;
function SdIsWide(const Desc: string): Boolean;     // J or D take two registers
function SdIsRef(const Desc: string): Boolean;      // an object or an array

implementation

{ TSdSym }

constructor TSdSym.Create(AKind: TSdSymKind; const AName, ADesc: string);
begin
  inherited Create;
  Kind := AKind;
  Name := AName;
  Desc := ADesc;
  JvmName := AName;
  Reg := -1;
  Slot := -1;
end;

function TSdSym.FieldRef: string;
begin
  Result := Owner + '->' + JvmName + ':' + Desc;
end;

function TSdSym.MethodRef: string;
begin
  Result := Owner + '->' + JvmName + Proto;
end;

function TSdSym.ArrayDesc: string;
begin
  Result := '[' + Desc;
end;

{ TSdIrNode }

constructor TSdIrNode.Create(AKind: TSdIrKind);
begin
  inherited Create;
  Kind := AKind;
  Kids := TList.Create;
end;

destructor TSdIrNode.Destroy;
var
  I: Integer;
begin
  for I := 0 to Kids.Count - 1 do
    TSdIrNode(Kids[I]).Free;
  Kids.Free;
  inherited Destroy;
end;

function TSdIrNode.Add(AKind: TSdIrKind): TSdIrNode;
begin
  Result := TSdIrNode.Create(AKind);
  Kids.Add(Result);
end;

procedure TSdIrNode.AddNode(Node: TSdIrNode);
begin
  if Node <> nil then Kids.Add(Node);
end;

function TSdIrNode.Count: Integer;
begin
  Result := Kids.Count;
end;

function TSdIrNode.Kid(I: Integer): TSdIrNode;
begin
  if (I >= 0) and (I < Kids.Count) then Result := TSdIrNode(Kids[I]) else Result := nil;
end;

{ descriptor helpers }

function SdDescOf(kind: TSdTypeKind): string;
begin
  case kind of
    tyVoid: Result := 'V';
    tyInt: Result := 'I';
    tyLong: Result := 'J';
    tyFloat: Result := 'F';
    tyDouble: Result := 'D';
    tyBool: Result := 'Z';
    tyChar: Result := 'C';
    tyByte: Result := 'B';
    tyShort: Result := 'S';
    tyString: Result := 'Ljava/lang/String;';
    tyPointer: Result := 'Lsystem/TPtr;';
    tyNull: Result := 'Ljava/lang/Object;';
  else
    Result := 'Ljava/lang/Object;';
  end;
end;

function SdIsWide(const Desc: string): Boolean;
begin
  Result := (Desc = 'J') or (Desc = 'D');
end;

function SdIsRef(const Desc: string): Boolean;
begin
  Result := (Desc <> '') and ((Desc[1] = 'L') or (Desc[1] = '['));
end;

end.
