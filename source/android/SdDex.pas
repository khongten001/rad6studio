{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit SdDex;

{ D6 Studio - a DEX file (Dalvik executable, version 035) written without Android's tools.

  TDexFile holds classes (TDexClass) with their fields and methods; a method's code is a TDexCode, an assembler of
  Dalvik instructions whose references - strings, types, fields, methods - are given by name and whose branches go to
  labels. Build lays the file out: the tables sorted as ART's verifier requires, the references resolved, the
  branches and switch tables placed, nested try blocks flattened into the non-overlapping ranges DEX keeps, the
  lines and local variables as debug information, the checksum and the SHA-1 signature.

  Names are descriptors: types 'Ljava/lang/String;', 'I', '[B'; a method's prototype '(ILjava/lang/String;)V'; a
  field reference 'Lcls;->name:Type', a method reference 'Lcls;->name(params)Ret'. String text is the IDE's (UTF-8) and
  is written as DEX's modified UTF-8. }

interface

uses
  SysUtils, Classes, SdHash;

const
  ACC_PUBLIC = $1; ACC_PRIVATE = $2; ACC_PROTECTED = $4; ACC_STATIC = $8; ACC_FINAL = $10;
  ACC_SYNCHRONIZED = $20; ACC_VOLATILE = $40; ACC_BRIDGE = $40; ACC_TRANSIENT = $80; ACC_VARARGS = $80;
  ACC_NATIVE = $100; ACC_INTERFACE = $200; ACC_ABSTRACT = $400; ACC_SYNTHETIC = $1000; ACC_ENUM = $4000;
  ACC_CONSTRUCTOR = $10000;

  { Dalvik opcodes }
  OP_NOP = $00; OP_MOVE = $01; OP_MOVE_FROM16 = $02; OP_MOVE_16 = $03; OP_MOVE_WIDE = $04; OP_MOVE_WIDE_FROM16 = $05;
  OP_MOVE_WIDE_16 = $06; OP_MOVE_OBJECT = $07; OP_MOVE_OBJECT_FROM16 = $08; OP_MOVE_OBJECT_16 = $09;
  OP_MOVE_RESULT = $0A; OP_MOVE_RESULT_WIDE = $0B; OP_MOVE_RESULT_OBJECT = $0C; OP_MOVE_EXCEPTION = $0D;
  OP_RETURN_VOID = $0E; OP_RETURN = $0F; OP_RETURN_WIDE = $10; OP_RETURN_OBJECT = $11;
  OP_CONST_4 = $12; OP_CONST_16 = $13; OP_CONST = $14; OP_CONST_HIGH16 = $15; OP_CONST_WIDE_16 = $16;
  OP_CONST_WIDE_32 = $17; OP_CONST_WIDE = $18; OP_CONST_WIDE_HIGH16 = $19; OP_CONST_STRING = $1A;
  OP_CONST_STRING_JUMBO = $1B; OP_CONST_CLASS = $1C; OP_MONITOR_ENTER = $1D; OP_MONITOR_EXIT = $1E;
  OP_CHECK_CAST = $1F; OP_INSTANCE_OF = $20; OP_ARRAY_LENGTH = $21; OP_NEW_INSTANCE = $22; OP_NEW_ARRAY = $23;
  OP_FILLED_NEW_ARRAY = $24; OP_FILLED_NEW_ARRAY_RANGE = $25; OP_FILL_ARRAY_DATA = $26; OP_THROW = $27;
  OP_GOTO = $28; OP_GOTO_16 = $29; OP_GOTO_32 = $2A; OP_PACKED_SWITCH = $2B; OP_SPARSE_SWITCH = $2C;
  OP_CMPL_FLOAT = $2D; OP_CMPG_FLOAT = $2E; OP_CMPL_DOUBLE = $2F; OP_CMPG_DOUBLE = $30; OP_CMP_LONG = $31;
  OP_IF_EQ = $32; OP_IF_NE = $33; OP_IF_LT = $34; OP_IF_GE = $35; OP_IF_GT = $36; OP_IF_LE = $37;
  OP_IF_EQZ = $38; OP_IF_NEZ = $39; OP_IF_LTZ = $3A; OP_IF_GEZ = $3B; OP_IF_GTZ = $3C; OP_IF_LEZ = $3D;
  OP_AGET = $44; OP_AGET_WIDE = $45; OP_AGET_OBJECT = $46; OP_AGET_BOOLEAN = $47; OP_AGET_BYTE = $48;
  OP_AGET_CHAR = $49; OP_AGET_SHORT = $4A; OP_APUT = $4B; OP_APUT_WIDE = $4C; OP_APUT_OBJECT = $4D;
  OP_APUT_BOOLEAN = $4E; OP_APUT_BYTE = $4F; OP_APUT_CHAR = $50; OP_APUT_SHORT = $51;
  OP_IGET = $52; OP_IGET_WIDE = $53; OP_IGET_OBJECT = $54; OP_IGET_BOOLEAN = $55; OP_IGET_BYTE = $56;
  OP_IGET_CHAR = $57; OP_IGET_SHORT = $58; OP_IPUT = $59; OP_IPUT_WIDE = $5A; OP_IPUT_OBJECT = $5B;
  OP_IPUT_BOOLEAN = $5C; OP_IPUT_BYTE = $5D; OP_IPUT_CHAR = $5E; OP_IPUT_SHORT = $5F;
  OP_SGET = $60; OP_SGET_WIDE = $61; OP_SGET_OBJECT = $62; OP_SGET_BOOLEAN = $63; OP_SGET_BYTE = $64;
  OP_SGET_CHAR = $65; OP_SGET_SHORT = $66; OP_SPUT = $67; OP_SPUT_WIDE = $68; OP_SPUT_OBJECT = $69;
  OP_SPUT_BOOLEAN = $6A; OP_SPUT_BYTE = $6B; OP_SPUT_CHAR = $6C; OP_SPUT_SHORT = $6D;
  OP_INVOKE_VIRTUAL = $6E; OP_INVOKE_SUPER = $6F; OP_INVOKE_DIRECT = $70; OP_INVOKE_STATIC = $71;
  OP_INVOKE_INTERFACE = $72; OP_INVOKE_VIRTUAL_RANGE = $74; OP_INVOKE_SUPER_RANGE = $75;
  OP_INVOKE_DIRECT_RANGE = $76; OP_INVOKE_STATIC_RANGE = $77; OP_INVOKE_INTERFACE_RANGE = $78;
  OP_NEG_INT = $7B; OP_NOT_INT = $7C; OP_NEG_LONG = $7D; OP_NOT_LONG = $7E; OP_NEG_FLOAT = $7F; OP_NEG_DOUBLE = $80;
  OP_INT_TO_LONG = $81; OP_INT_TO_FLOAT = $82; OP_INT_TO_DOUBLE = $83; OP_LONG_TO_INT = $84; OP_LONG_TO_FLOAT = $85;
  OP_LONG_TO_DOUBLE = $86; OP_FLOAT_TO_INT = $87; OP_FLOAT_TO_LONG = $88; OP_FLOAT_TO_DOUBLE = $89;
  OP_DOUBLE_TO_INT = $8A; OP_DOUBLE_TO_LONG = $8B; OP_DOUBLE_TO_FLOAT = $8C; OP_INT_TO_BYTE = $8D;
  OP_INT_TO_CHAR = $8E; OP_INT_TO_SHORT = $8F;
  { binary operations: + 0 int, + $0B long, + $16 float (add .. rem), + $1B double (add .. rem); in that order:
    add, sub, mul, div, rem, and, or, xor, shl, shr, ushr }
  OP_ADD_INT = $90; OP_SUB_INT = $91; OP_MUL_INT = $92; OP_DIV_INT = $93; OP_REM_INT = $94; OP_AND_INT = $95;
  OP_OR_INT = $96; OP_XOR_INT = $97; OP_SHL_INT = $98; OP_SHR_INT = $99; OP_USHR_INT = $9A;
  OP_ADD_LONG = $9B; OP_SUB_LONG = $9C; OP_MUL_LONG = $9D; OP_DIV_LONG = $9E; OP_REM_LONG = $9F;
  OP_AND_LONG = $A0; OP_OR_LONG = $A1; OP_XOR_LONG = $A2; OP_SHL_LONG = $A3; OP_SHR_LONG = $A4;
  OP_USHR_LONG = $A5; OP_ADD_FLOAT = $A6; OP_SUB_FLOAT = $A7; OP_MUL_FLOAT = $A8; OP_DIV_FLOAT = $A9;
  OP_REM_FLOAT = $AA; OP_ADD_DOUBLE = $AB; OP_SUB_DOUBLE = $AC; OP_MUL_DOUBLE = $AD; OP_DIV_DOUBLE = $AE;
  OP_REM_DOUBLE = $AF;
  OP_2ADDR = $20;                  // an operation above + OP_2ADDR: its /2addr form (12x)
  OP_ADD_INT_LIT16 = $D0; OP_RSUB_INT = $D1; OP_MUL_INT_LIT16 = $D2; OP_DIV_INT_LIT16 = $D3;
  OP_REM_INT_LIT16 = $D4; OP_AND_INT_LIT16 = $D5; OP_OR_INT_LIT16 = $D6; OP_XOR_INT_LIT16 = $D7;
  OP_ADD_INT_LIT8 = $D8; OP_RSUB_INT_LIT8 = $D9; OP_MUL_INT_LIT8 = $DA; OP_DIV_INT_LIT8 = $DB;
  OP_REM_INT_LIT8 = $DC; OP_AND_INT_LIT8 = $DD; OP_OR_INT_LIT8 = $DE; OP_XOR_INT_LIT8 = $DF;
  OP_SHL_INT_LIT8 = $E0; OP_SHR_INT_LIT8 = $E1; OP_USHR_INT_LIT8 = $E2;

type
  EDex = class(Exception);

  TDexFmt = (df10x, df12x, df11n, df11x, df10t, df20t, df22x, df21t, df21s, df21h, df21c, df23x, df22b, df22t,
    df22s, df22c, df30t, df32x, df31i, df31t, df31c, df35c, df3rc, df51l);
  TDexRefKind = (drNone, drString, drType, drField, drMethod);
  TDexLabel = Integer;

  TDexInsn = record
    Op: Byte;
    Fmt: TDexFmt;
    A, B, C: Integer;
    Lit: Int64;
    RefKind: TDexRefKind;
    Ref: string;
    Target: TDexLabel;             // a branch's label, a switch's table
    Pos: Integer;                  // its address in code units (Build)
  end;

  TDexTry = record
    StartL, EndL: TDexLabel;
    CatchType: string;             // '' catches everything
    Handler: TDexLabel;
    Order: Integer;
  end;

  TDexDebugKind = (ddLine, ddStartLocal, ddEndLocal);
  TDexDebug = record
    Kind: TDexDebugKind;
    Insn: Integer;                 // before instruction Insn
    Value: Integer;                // the line, the register
    Name, TypeDesc: string;
  end;

  TDexSwitch = record
    Insn: Integer;                 // the packed-switch
    FirstKey: Integer;
    Targets: array of TDexLabel;
  end;

  TDexCode = class
  private
    FInsns: array of TDexInsn;
    FCount: Integer;
    FLabels: array of Integer;     // the instruction a label marks; -1 not yet marked
    FTries: array of TDexTry;
    FDebug: array of TDexDebug;
    FSwitches: array of TDexSwitch;
    FParamNames: TStringList;
    function Add(Op: Byte; Fmt: TDexFmt; A, B, C: Integer; Lit: Int64; RefKind: TDexRefKind; const Ref: string;
      Target: TDexLabel): Integer;
    procedure AddDebug(Kind: TDexDebugKind; Value: Integer; const Name, TypeDesc: string);
  public
    Registers: Integer;            // the frame's registers, the arguments the last ones
    constructor Create;
    destructor Destroy; override;
    function NewLabel: TDexLabel;
    procedure Mark(L: TDexLabel);
    { debug information: the source line of what follows; a local variable from here; its end }
    procedure Line(N: Integer);
    procedure StartLocal(Reg: Integer; const Name, TypeDesc: string);
    procedure EndLocal(Reg: Integer);
    property ParamNames: TStringList read FParamNames;   // the parameters' names, '' for none
    { the formats: Op, then its registers and literal, then a reference or a label }
    procedure I10x(Op: Byte);
    procedure I12x(Op: Byte; A, B: Integer);
    procedure I11n(Op: Byte; A, Lit: Integer);
    procedure I11x(Op: Byte; A: Integer);
    procedure I22x(Op: Byte; A, B: Integer);
    procedure I32x(Op: Byte; A, B: Integer);
    procedure I21s(Op: Byte; A, Lit: Integer);
    procedure I21h(Op: Byte; A, Lit: Integer);
    procedure I31i(Op: Byte; A, Lit: Integer);
    procedure I51l(Op: Byte; A: Integer; Lit: Int64);
    procedure I21c(Op: Byte; A: Integer; Kind: TDexRefKind; const Ref: string);
    procedure I22c(Op: Byte; A, B: Integer; Kind: TDexRefKind; const Ref: string);
    procedure I23x(Op: Byte; A, B, C: Integer);
    procedure I22b(Op: Byte; A, B, Lit: Integer);
    procedure I22s(Op: Byte; A, B, Lit: Integer);
    procedure I21t(Op: Byte; A: Integer; L: TDexLabel);
    procedure I22t(Op: Byte; A, B: Integer; L: TDexLabel);
    procedure Goto_(L: TDexLabel);
    { invoke-kind (vC .. vG) when Regs are at most five, each below 16; else the /range form, which needs them
      consecutive - Invoke raises EDex otherwise. Op is the non-range opcode. }
    procedure Invoke(Op: Byte; const Method: string; const Regs: array of Integer);
    procedure InvokeRange(Op: Byte; const Method: string; First, Count: Integer);
    procedure FilledNewArray(const ArrayType: string; const Regs: array of Integer);
    procedure PackedSwitch(Reg, FirstKey: Integer; const Targets: array of TDexLabel);
    { Start .. End (labels) handled at Handler when CatchType ('' anything) is thrown; nested regions give the inner
      handlers first }
    procedure AddTry(StartL, EndL: TDexLabel; const CatchType: string; Handler: TDexLabel);
    { every register operand at or above Threshold moved by Delta: a code generator numbers the arguments' registers
      above its own before it knows the frame's size. Raises EDex when a moved register no longer fits its field. }
    procedure RemapRegisters(Threshold, Delta: Integer);
    property Count: Integer read FCount;
  end;

  TDexField = class
  public
    Name, TypeDesc: string;
    Flags: Cardinal;
  end;

  TDexMethod = class
  public
    Name, Proto: string;
    Flags: Cardinal;
    Code: TDexCode;                // nil: abstract or native
    destructor Destroy; override;
  end;

  TDexClass = class
  private
    FFields, FMethods: TList;
  public
    Desc, Super: string;
    Flags: Cardinal;
    Interfaces: TStringList;
    SourceFile: string;
    constructor Create;
    destructor Destroy; override;
    function AddField(const Name, TypeDesc: string; Flags: Cardinal): TDexField;
    function AddMethod(const Name, Proto: string; Flags: Cardinal): TDexMethod;
    function FieldCount: Integer;
    function Field(I: Integer): TDexField;
    function MethodCount: Integer;
    function Method(I: Integer): TDexMethod;
  end;

  TDexFile = class
  private
    FClasses: TList;
  public
    constructor Create;
    destructor Destroy; override;
    function AddClass(const Desc, Super: string; Flags: Cardinal): TDexClass;
    function FindClass(const Desc: string): TDexClass;
    function ClassCount: Integer;
    function ClassAt(I: Integer): TDexClass;
    function Build: string;
    { the file of the classes of Java package Pkg alone ('a/b'), what they refer to elsewhere left to the class loader:
      a part loaded beside a running program }
    function BuildPackage(const Pkg: string): string;
    { Into (sorted, each once): what the code refers to outside the file - Java's classes, their methods and fields -, a
      line each: 'T Lcls;', 'M Lcls;->name(..)R', 'F Lcls;->name:T'; and for a class of the file's that derives from one
      of Java's or implements one of Java's interfaces, each method as 'O Ljava;->name(..)R' - where Java's class has a
      method of that name, one with that prototype, or Android never calls it. The bindings a device must have }
    procedure ExternalRefs(Into: TStrings);
  end;

{ the parameters' descriptors of a prototype '(..)R', its return descriptor, its shorty }
function DexParams(const Proto: string): TStringList;
function DexReturn(const Proto: string): string;
function DexShorty(const Proto: string): string;
{ registers the arguments take: 2 for J and D, 1 else; plus 'this' unless Static }
function DexArgWords(const Proto: string; Static: Boolean): Integer;
function DexIsWide(const Desc: string): Boolean;

implementation

uses
  SdApk, BCrypt;

{ ---- descriptors ------------------------------------------------------------------------------------------------ }

function DexParams(const Proto: string): TStringList;
var
  I, J: Integer;
begin
  Result := TStringList.Create;
  if (Proto = '') or (Proto[1] <> '(') then raise EDex.CreateFmt('Not a prototype: %s', [Proto]);
  I := 2;
  while (I <= Length(Proto)) and (Proto[I] <> ')') do
  begin
    J := I;
    while Proto[J] = '[' do Inc(J);
    if Proto[J] = 'L' then
      while (J <= Length(Proto)) and (Proto[J] <> ';') do Inc(J);
    Result.Add(Copy(Proto, I, J - I + 1));
    I := J + 1;
  end;
end;

function DexReturn(const Proto: string): string;
begin
  Result := Copy(Proto, Pos(')', Proto) + 1, MaxInt);
end;

function ShortyChar(const Desc: string): Char;
begin
  if Desc[1] in ['L', '['] then Result := 'L' else Result := Desc[1];
end;

function DexShorty(const Proto: string): string;
var
  P: TStringList;
  I: Integer;
begin
  Result := ShortyChar(DexReturn(Proto));
  P := DexParams(Proto);
  try
    for I := 0 to P.Count - 1 do Result := Result + ShortyChar(P[I]);
  finally
    P.Free;
  end;
end;

function DexIsWide(const Desc: string): Boolean;
begin
  Result := (Desc = 'J') or (Desc = 'D');
end;

function DexArgWords(const Proto: string; Static: Boolean): Integer;
var
  P: TStringList;
  I: Integer;
begin
  if Static then Result := 0 else Result := 1;
  P := DexParams(Proto);
  try
    for I := 0 to P.Count - 1 do
      if DexIsWide(P[I]) then Inc(Result, 2) else Inc(Result);
  finally
    P.Free;
  end;
end;

{ 'Lcls;->name(..)R' / 'Lcls;->name:T' into its parts }
procedure SplitRef(const Ref: string; out Cls, Name, Rest: string; IsField: Boolean);
var
  A, B: Integer;
begin
  A := Pos('->', Ref);
  if A = 0 then raise EDex.CreateFmt('Not a member reference: %s', [Ref]);
  Cls := Copy(Ref, 1, A - 1);
  if IsField then B := Pos(':', Ref) else B := Pos('(', Ref);
  if B <= A then raise EDex.CreateFmt('Not a member reference: %s', [Ref]);
  Name := Copy(Ref, A + 2, B - A - 2);
  if IsField then Rest := Copy(Ref, B + 1, MaxInt) else Rest := Copy(Ref, B, MaxInt);
end;

procedure TDexFile.ExternalRefs(Into: TStrings);
var
  L: TStringList;

  { the class a descriptor names, arrays' elements too ('' a primitive) }
  function ClassOf(const Desc: string): string;
  var
    I: Integer;
  begin
    I := 1;
    while (I <= Length(Desc)) and (Desc[I] = '[') do Inc(I);
    if (I <= Length(Desc)) and (Desc[I] = 'L') then Result := Copy(Desc, I, MaxInt) else Result := '';
  end;

  procedure AddType(const Desc: string);
  var
    C: string;
  begin
    C := ClassOf(Desc);
    if (C <> '') and (FindClass(C) = nil) then L.Add('T ' + C);
  end;

  { the first of Cls and its ancestors that is not the file's ('' none) }
  function OuterSuper(Cls: TDexClass): string;
  begin
    Result := '';
    while (Cls <> nil) and (Result = '') do
      if Cls.Super = '' then Cls := nil
      else if FindClass(Cls.Super) = nil then Result := Cls.Super
      else Cls := FindClass(Cls.Super);
  end;

  procedure AddMember(const Kind, Ref: string);
  var
    Cls, Name, Rest: string;
  begin
    SplitRef(Ref, Cls, Name, Rest, Kind = 'F');
    AddType(Cls);
    if FindClass(Cls) = nil then L.Add(Kind + ' ' + Ref);
  end;

var
  C, I, J: Integer;
  Cls: TDexClass;
  M: TDexMethod;
  Code: TDexCode;
  Outer: string;
begin
  L := TStringList.Create;
  try
    L.Sorted := True;
    L.Duplicates := dupIgnore;
    for C := 0 to ClassCount - 1 do
    begin
      Cls := ClassAt(C);
      if Cls.Super <> '' then AddType(Cls.Super);
      for I := 0 to Cls.Interfaces.Count - 1 do AddType(Cls.Interfaces[I]);
      Outer := OuterSuper(Cls);
      for I := 0 to Cls.MethodCount - 1 do
      begin
        M := Cls.Method(I);
        if (M.Name <> '<init>') and (M.Name <> '<clinit>') and (M.Flags and ACC_STATIC = 0) then
        begin
          if (Outer <> '') and (Outer <> 'Ljava/lang/Object;') then L.Add('O ' + Outer + '->' + M.Name + M.Proto);
          for J := 0 to Cls.Interfaces.Count - 1 do
            if FindClass(Cls.Interfaces[J]) = nil then L.Add('O ' + Cls.Interfaces[J] + '->' + M.Name + M.Proto);
        end;
        Code := M.Code;
        if Code = nil then Continue;
        for J := 0 to Code.FCount - 1 do
          with Code.FInsns[J] do
            case RefKind of
              drType: AddType(Ref);
              drField: AddMember('F', Ref);
              drMethod: AddMember('M', Ref);
            end;
      end;
    end;
    Into.Assign(L);
  finally
    L.Free;
  end;
end;

{ ---- the assembler --------------------------------------------------------------------------------------------- }

constructor TDexCode.Create;
begin
  inherited Create;
  FParamNames := TStringList.Create;
end;

destructor TDexCode.Destroy;
begin
  FParamNames.Free;
  inherited;
end;

function TDexCode.Add(Op: Byte; Fmt: TDexFmt; A, B, C: Integer; Lit: Int64; RefKind: TDexRefKind;
  const Ref: string; Target: TDexLabel): Integer;
begin
  if FCount = Length(FInsns) then SetLength(FInsns, FCount * 2 + 16);
  FInsns[FCount].Op := Op;
  FInsns[FCount].Fmt := Fmt;
  FInsns[FCount].A := A;
  FInsns[FCount].B := B;
  FInsns[FCount].C := C;
  FInsns[FCount].Lit := Lit;
  FInsns[FCount].RefKind := RefKind;
  FInsns[FCount].Ref := Ref;
  FInsns[FCount].Target := Target;
  Result := FCount;
  Inc(FCount);
end;

function TDexCode.NewLabel: TDexLabel;
begin
  Result := Length(FLabels);
  SetLength(FLabels, Result + 1);
  FLabels[Result] := -1;
end;

procedure TDexCode.Mark(L: TDexLabel);
begin
  FLabels[L] := FCount;
end;

procedure TDexCode.AddDebug(Kind: TDexDebugKind; Value: Integer; const Name, TypeDesc: string);
var
  N: Integer;
begin
  N := Length(FDebug);
  SetLength(FDebug, N + 1);
  FDebug[N].Kind := Kind;
  FDebug[N].Insn := FCount;
  FDebug[N].Value := Value;
  FDebug[N].Name := Name;
  FDebug[N].TypeDesc := TypeDesc;
end;

procedure TDexCode.Line(N: Integer);
begin
  if N > 0 then AddDebug(ddLine, N, '', '');
end;

procedure TDexCode.StartLocal(Reg: Integer; const Name, TypeDesc: string);
begin
  AddDebug(ddStartLocal, Reg, Name, TypeDesc);
end;

procedure TDexCode.EndLocal(Reg: Integer);
begin
  AddDebug(ddEndLocal, Reg, '', '');
end;

procedure TDexCode.I10x(Op: Byte);
begin
  Add(Op, df10x, 0, 0, 0, 0, drNone, '', -1);
end;

procedure TDexCode.I12x(Op: Byte; A, B: Integer);
begin
  Add(Op, df12x, A, B, 0, 0, drNone, '', -1);
end;

procedure TDexCode.I11n(Op: Byte; A, Lit: Integer);
begin
  Add(Op, df11n, A, 0, 0, Lit, drNone, '', -1);
end;

procedure TDexCode.I11x(Op: Byte; A: Integer);
begin
  Add(Op, df11x, A, 0, 0, 0, drNone, '', -1);
end;

procedure TDexCode.I22x(Op: Byte; A, B: Integer);
begin
  Add(Op, df22x, A, B, 0, 0, drNone, '', -1);
end;

procedure TDexCode.I32x(Op: Byte; A, B: Integer);
begin
  Add(Op, df32x, A, B, 0, 0, drNone, '', -1);
end;

procedure TDexCode.I21s(Op: Byte; A, Lit: Integer);
begin
  Add(Op, df21s, A, 0, 0, Lit, drNone, '', -1);
end;

procedure TDexCode.I21h(Op: Byte; A, Lit: Integer);
begin
  Add(Op, df21h, A, 0, 0, Lit, drNone, '', -1);
end;

procedure TDexCode.I31i(Op: Byte; A, Lit: Integer);
begin
  Add(Op, df31i, A, 0, 0, Lit, drNone, '', -1);
end;

procedure TDexCode.I51l(Op: Byte; A: Integer; Lit: Int64);
begin
  Add(Op, df51l, A, 0, 0, Lit, drNone, '', -1);
end;

procedure TDexCode.I21c(Op: Byte; A: Integer; Kind: TDexRefKind; const Ref: string);
begin
  Add(Op, df21c, A, 0, 0, 0, Kind, Ref, -1);
end;

procedure TDexCode.I22c(Op: Byte; A, B: Integer; Kind: TDexRefKind; const Ref: string);
begin
  Add(Op, df22c, A, B, 0, 0, Kind, Ref, -1);
end;

procedure TDexCode.I23x(Op: Byte; A, B, C: Integer);
begin
  Add(Op, df23x, A, B, C, 0, drNone, '', -1);
end;

procedure TDexCode.I22b(Op: Byte; A, B, Lit: Integer);
begin
  Add(Op, df22b, A, B, 0, Lit, drNone, '', -1);
end;

procedure TDexCode.I22s(Op: Byte; A, B, Lit: Integer);
begin
  Add(Op, df22s, A, B, 0, Lit, drNone, '', -1);
end;

procedure TDexCode.I21t(Op: Byte; A: Integer; L: TDexLabel);
begin
  Add(Op, df21t, A, 0, 0, 0, drNone, '', L);
end;

procedure TDexCode.I22t(Op: Byte; A, B: Integer; L: TDexLabel);
begin
  Add(Op, df22t, A, B, 0, 0, drNone, '', L);
end;

procedure TDexCode.Goto_(L: TDexLabel);
begin
  Add(OP_GOTO_32, df30t, 0, 0, 0, 0, drNone, '', L);
end;

{ 35c's registers: up to five nibbles in Lit, their number in A }
function PackRegs(const Regs: array of Integer; out Fits: Boolean): Int64;
var
  I: Integer;
begin
  Result := 0;
  Fits := Length(Regs) <= 5;
  for I := 0 to High(Regs) do
  begin
    if (Regs[I] < 0) or (Regs[I] > 15) then Fits := False;
    if Fits then Result := Result or (Int64(Regs[I]) shl (4 * I));
  end;
end;

procedure TDexCode.Invoke(Op: Byte; const Method: string; const Regs: array of Integer);
var
  Fits: Boolean;
  Lit: Int64;
  I: Integer;
begin
  Lit := PackRegs(Regs, Fits);
  if Fits then
  begin
    Add(Op, df35c, Length(Regs), 0, 0, Lit, drMethod, Method, -1);
    Exit;
  end;
  for I := 1 to High(Regs) do
    if Regs[I] <> Regs[0] + I then raise EDex.CreateFmt('Arguments not consecutive for %s', [Method]);
  InvokeRange(Op, Method, Regs[0], Length(Regs));
end;

procedure TDexCode.InvokeRange(Op: Byte; const Method: string; First, Count: Integer);
begin
  { the /range opcodes follow the others at + 6 }
  if Count = 0 then First := 0;
  Add(Op + 6, df3rc, Count, First, 0, 0, drMethod, Method, -1);
end;

procedure TDexCode.FilledNewArray(const ArrayType: string; const Regs: array of Integer);
var
  Fits: Boolean;
  Lit: Int64;
begin
  Lit := PackRegs(Regs, Fits);
  if not Fits then raise EDex.Create('filled-new-array takes up to five registers below 16');
  Add(OP_FILLED_NEW_ARRAY, df35c, Length(Regs), 0, 0, Lit, drType, ArrayType, -1);
end;

procedure TDexCode.PackedSwitch(Reg, FirstKey: Integer; const Targets: array of TDexLabel);
var
  N, I: Integer;
begin
  N := Length(FSwitches);
  SetLength(FSwitches, N + 1);
  FSwitches[N].Insn := Add(OP_PACKED_SWITCH, df31t, Reg, 0, 0, 0, drNone, '', N);
  FSwitches[N].FirstKey := FirstKey;
  SetLength(FSwitches[N].Targets, Length(Targets));
  for I := 0 to High(Targets) do FSwitches[N].Targets[I] := Targets[I];
end;

procedure TDexCode.AddTry(StartL, EndL: TDexLabel; const CatchType: string; Handler: TDexLabel);
var
  N: Integer;
begin
  N := Length(FTries);
  SetLength(FTries, N + 1);
  FTries[N].StartL := StartL;
  FTries[N].EndL := EndL;
  FTries[N].CatchType := CatchType;
  FTries[N].Handler := Handler;
  FTries[N].Order := N;
end;

procedure TDexCode.RemapRegisters(Threshold, Delta: Integer);

  procedure Map(var R: Integer; Bits: Integer);
  begin
    if R < Threshold then Exit;
    Inc(R, Delta);
    if R >= 1 shl Bits then raise EDex.CreateFmt('Register v%d does not fit a %d-bit field', [R, Bits]);
  end;

var
  I, K, N, R: Integer;
  NewLit: Int64;
begin
  for I := 0 to FCount - 1 do
    with FInsns[I] do
      case Fmt of
        df12x, df22t, df22c:
          begin
            Map(A, 4);
            Map(B, 4);
          end;
        df11n: Map(A, 4);
        df11x, df21t, df21s, df21h, df21c, df31i, df31t, df31c, df51l: Map(A, 8);
        df22x:
          begin
            Map(A, 8);
            Map(B, 16);
          end;
        df32x:
          begin
            Map(A, 16);
            Map(B, 16);
          end;
        df23x:
          begin
            Map(A, 8);
            Map(B, 8);
            Map(C, 8);
          end;
        df22b:
          begin
            Map(A, 8);
            Map(B, 8);
          end;
        df22s:
          begin
            Map(A, 4);
            Map(B, 4);
          end;
        df35c:
          begin
            N := A;
            NewLit := 0;
            for K := 0 to N - 1 do
            begin
              R := (FInsns[I].Lit shr (4 * K)) and $F;
              Map(R, 4);
              NewLit := NewLit or (Int64(R) shl (4 * K));
            end;
            FInsns[I].Lit := NewLit;
          end;
        df3rc: if A > 0 then Map(B, 16);
      end;
  for I := 0 to High(FDebug) do
    if FDebug[I].Kind in [ddStartLocal, ddEndLocal] then Map(FDebug[I].Value, 16);
end;

const
  FmtUnits: array[TDexFmt] of Integer = (1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 5);

{ ---- classes ----------------------------------------------------------------------------------------------------- }

destructor TDexMethod.Destroy;
begin
  Code.Free;
  inherited;
end;

constructor TDexClass.Create;
begin
  inherited Create;
  FFields := TList.Create;
  FMethods := TList.Create;
  Interfaces := TStringList.Create;
end;

destructor TDexClass.Destroy;
var
  I: Integer;
begin
  for I := 0 to FFields.Count - 1 do TObject(FFields[I]).Free;
  for I := 0 to FMethods.Count - 1 do TObject(FMethods[I]).Free;
  FFields.Free;
  FMethods.Free;
  Interfaces.Free;
  inherited;
end;

function TDexClass.AddField(const Name, TypeDesc: string; Flags: Cardinal): TDexField;
begin
  Result := TDexField.Create;
  Result.Name := Name;
  Result.TypeDesc := TypeDesc;
  Result.Flags := Flags;
  FFields.Add(Result);
end;

function TDexClass.AddMethod(const Name, Proto: string; Flags: Cardinal): TDexMethod;
begin
  Result := TDexMethod.Create;
  Result.Name := Name;
  Result.Proto := Proto;
  Result.Flags := Flags;
  if Flags and (ACC_ABSTRACT or ACC_NATIVE) = 0 then Result.Code := TDexCode.Create;
  FMethods.Add(Result);
end;

function TDexClass.FieldCount: Integer;
begin
  Result := FFields.Count;
end;

function TDexClass.Field(I: Integer): TDexField;
begin
  Result := FFields[I];
end;

function TDexClass.MethodCount: Integer;
begin
  Result := FMethods.Count;
end;

function TDexClass.Method(I: Integer): TDexMethod;
begin
  Result := FMethods[I];
end;

constructor TDexFile.Create;
begin
  inherited Create;
  FClasses := TList.Create;
end;

destructor TDexFile.Destroy;
var
  I: Integer;
begin
  for I := 0 to FClasses.Count - 1 do TObject(FClasses[I]).Free;
  FClasses.Free;
  inherited;
end;

function TDexFile.AddClass(const Desc, Super: string; Flags: Cardinal): TDexClass;
begin
  if FindClass(Desc) <> nil then raise EDex.CreateFmt('Class %s twice', [Desc]);
  Result := TDexClass.Create;
  Result.Desc := Desc;
  Result.Super := Super;
  Result.Flags := Flags;
  FClasses.Add(Result);
end;

function TDexFile.FindClass(const Desc: string): TDexClass;
var
  I: Integer;
begin
  for I := 0 to FClasses.Count - 1 do
  begin
    Result := FClasses[I];
    if Result.Desc = Desc then Exit;
  end;
  Result := nil;
end;

function TDexFile.ClassCount: Integer;
begin
  Result := FClasses.Count;
end;

function TDexFile.ClassAt(I: Integer): TDexClass;
begin
  Result := FClasses[I];
end;

{ ---- the writer -------------------------------------------------------------------------------------------------- }

type
  { one table of a DEX file: its keys interned, then sorted; Rank[id] is a key's index in the file }
  TDexTable = class
  public
    Keys: TInterner;
    Order: array of Integer;       // the file's index -> id
    Rank: array of Integer;        // id -> the file's index
    constructor Create;
    destructor Destroy; override;
    function Count: Integer;
  end;

  TDexWriter = class
  private
    FFile: TDexFile;
    FStrs, FTypes, FProtos, FFields, FMethods: TDexTable;
    FWide: array of WideString;    // the strings as UTF-16, by id
    FSorting: TDexTable;
    FData: string;                 // the data section
    FDataOff: Cardinal;
    FTypeLists: TInterner;
    FTypeListOffs: array of Cardinal;
    FMap: string;
    FMapCount: Integer;
    function Str(const S: string): Integer;
    function Typ(const D: string): Integer;
    procedure Proto(const P: string);
    procedure FieldRef(const R: string);
    procedure MethodRef(const R: string);
    procedure Collect;
    procedure SortTables;
    function CmpStr(I, J: Integer): Integer;
    function CmpRank(I, J: Integer): Integer;
    function CmpProto(I, J: Integer): Integer;
    function CmpRef(I, J: Integer; IsField: Boolean): Integer;
    function CmpField(I, J: Integer): Integer;
    function CmpMethod(I, J: Integer): Integer;
    procedure Swap(I, J: Integer);
    procedure SortTable(T: TDexTable; Compare: TSortCompare);
    function SIdx(const S: string): Integer;
    function TIdx(const D: string): Integer;
    function PIdx(const P: string): Integer;
    function FIdx(const R: string): Integer;
    function MIdx(const R: string): Integer;
    function Here: Cardinal;
    procedure MapItem(Typ, Size, Ofs: Cardinal);
    function TypeList(const Types: TStrings): Cardinal;
    function CodeItem(M: TDexMethod; Cls: TDexClass): Cardinal;
    function DebugInfo(Code: TDexCode; const Pos: array of Integer): Cardinal;
    function OrderedClasses: TList;
  public
    constructor Create(AFile: TDexFile);
    destructor Destroy; override;
    function Build: string;
  end;

function ULeb(V: Cardinal): string;
begin
  Result := '';
  repeat
    if V >= $80 then Result := Result + Chr((V and $7F) or $80) else Result := Result + Chr(V);
    V := V shr 7;
  until V = 0;
end;

function SLeb(V: Integer): string;
var
  More: Boolean;
  B: Integer;
begin
  Result := '';
  repeat
    B := V and $7F;
    V := V div 128 - Ord((V < 0) and (V mod 128 <> 0));      // arithmetic shift right by 7
    More := not (((V = 0) and (B and $40 = 0)) or ((V = -1) and (B and $40 <> 0)));
    if More then B := B or $80;
    Result := Result + Chr(B);
  until not More;
end;

{ modified UTF-8: UTF-16 units each as 1 - 3 bytes, U+0000 as C0 80 }
function Mutf8(const W: WideString): string;
var
  I: Integer;
  U: Cardinal;
begin
  Result := '';
  for I := 1 to Length(W) do
  begin
    U := Ord(W[I]);
    if (U > 0) and (U < $80) then Result := Result + Chr(U)
    else if U < $800 then Result := Result + Chr($C0 or (U shr 6)) + Chr($80 or (U and $3F))
    else Result := Result + Chr($E0 or (U shr 12)) + Chr($80 or ((U shr 6) and $3F)) + Chr($80 or (U and $3F));
  end;
end;

constructor TDexTable.Create;
begin
  inherited Create;
  Keys := TInterner.Create(256);
end;

destructor TDexTable.Destroy;
begin
  Keys.Free;
  inherited;
end;

function TDexTable.Count: Integer;
begin
  Result := Keys.Count;
end;

constructor TDexWriter.Create(AFile: TDexFile);
begin
  inherited Create;
  FFile := AFile;
  FStrs := TDexTable.Create;
  FTypes := TDexTable.Create;
  FProtos := TDexTable.Create;
  FFields := TDexTable.Create;
  FMethods := TDexTable.Create;
  FTypeLists := TInterner.Create(64);
end;

destructor TDexWriter.Destroy;
begin
  FStrs.Free;
  FTypes.Free;
  FProtos.Free;
  FFields.Free;
  FMethods.Free;
  FTypeLists.Free;
  inherited;
end;

function TDexWriter.Str(const S: string): Integer;
begin
  Result := FStrs.Keys.Id(S);
end;

function TDexWriter.Typ(const D: string): Integer;
begin
  Str(D);
  Result := FTypes.Keys.Id(D);
end;

procedure TDexWriter.Proto(const P: string);
var
  L: TStringList;
  I: Integer;
begin
  if FProtos.Keys.Find(P) >= 0 then Exit;
  Str(DexShorty(P));
  Typ(DexReturn(P));
  L := DexParams(P);
  try
    for I := 0 to L.Count - 1 do Typ(L[I]);
  finally
    L.Free;
  end;
  FProtos.Keys.Id(P);
end;

procedure TDexWriter.FieldRef(const R: string);
var
  Cls, Name, T: string;
begin
  if FFields.Keys.Find(R) >= 0 then Exit;
  SplitRef(R, Cls, Name, T, True);
  Typ(Cls);
  Str(Name);
  Typ(T);
  FFields.Keys.Id(R);
end;

procedure TDexWriter.MethodRef(const R: string);
var
  Cls, Name, P: string;
begin
  if FMethods.Keys.Find(R) >= 0 then Exit;
  SplitRef(R, Cls, Name, P, False);
  Typ(Cls);
  Str(Name);
  Proto(P);
  FMethods.Keys.Id(R);
end;

procedure TDexWriter.Collect;
var
  C, I, J: Integer;
  Cls: TDexClass;
  M: TDexMethod;
  F: TDexField;
  Code: TDexCode;
begin
  for C := 0 to FFile.ClassCount - 1 do
  begin
    Cls := FFile.ClassAt(C);
    Typ(Cls.Desc);
    if Cls.Super <> '' then Typ(Cls.Super);
    for I := 0 to Cls.Interfaces.Count - 1 do Typ(Cls.Interfaces[I]);
    if Cls.SourceFile <> '' then Str(Cls.SourceFile);
    for I := 0 to Cls.FieldCount - 1 do
    begin
      F := Cls.Field(I);
      FieldRef(Cls.Desc + '->' + F.Name + ':' + F.TypeDesc);
    end;
    for I := 0 to Cls.MethodCount - 1 do
    begin
      M := Cls.Method(I);
      MethodRef(Cls.Desc + '->' + M.Name + M.Proto);
      Code := M.Code;
      if Code = nil then Continue;
      for J := 0 to Code.FCount - 1 do
        with Code.FInsns[J] do
          case RefKind of
            drString: Str(Ref);
            drType: Typ(Ref);
            drField: FieldRef(Ref);
            drMethod: MethodRef(Ref);
          end;
      for J := 0 to High(Code.FTries) do
        if Code.FTries[J].CatchType <> '' then Typ(Code.FTries[J].CatchType);
      for J := 0 to High(Code.FDebug) do
        if Code.FDebug[J].Kind = ddStartLocal then
        begin
          Str(Code.FDebug[J].Name);
          Typ(Code.FDebug[J].TypeDesc);
        end;
      for J := 0 to Code.FParamNames.Count - 1 do
        if Code.FParamNames[J] <> '' then Str(Code.FParamNames[J]);
    end;
  end;
end;

{ the strings in the order of their UTF-16 code units }
function TDexWriter.CmpStr(I, J: Integer): Integer;
var
  A, B: WideString;
  K, N: Integer;
begin
  A := FWide[FSorting.Order[I]];
  B := FWide[FSorting.Order[J]];
  N := Length(A);
  if Length(B) < N then N := Length(B);
  for K := 1 to N do
    if A[K] <> B[K] then
    begin
      Result := Ord(A[K]) - Ord(B[K]);
      Exit;
    end;
  Result := Length(A) - Length(B);
end;

{ types by their descriptor's string index }
function TDexWriter.CmpRank(I, J: Integer): Integer;
begin
  Result := SIdx(FSorting.Keys.Key(FSorting.Order[I])) - SIdx(FSorting.Keys.Key(FSorting.Order[J]));
end;

function TDexWriter.CmpProto(I, J: Integer): Integer;
var
  A, B: string;
  PA, PB: TStringList;
  K: Integer;
begin
  A := FSorting.Keys.Key(FSorting.Order[I]);
  B := FSorting.Keys.Key(FSorting.Order[J]);
  Result := TIdx(DexReturn(A)) - TIdx(DexReturn(B));
  if Result <> 0 then Exit;
  PA := DexParams(A);
  PB := DexParams(B);
  try
    K := 0;
    while (Result = 0) and (K < PA.Count) and (K < PB.Count) do
    begin
      Result := TIdx(PA[K]) - TIdx(PB[K]);
      Inc(K);
    end;
    if Result = 0 then Result := PA.Count - PB.Count;
  finally
    PA.Free;
    PB.Free;
  end;
end;

{ field or method references in DEX's order: their class, their name, then a field's type or a method's prototype }
function TDexWriter.CmpRef(I, J: Integer; IsField: Boolean): Integer;
var
  C1, N1, T1, C2, N2, T2: string;
begin
  SplitRef(FSorting.Keys.Key(FSorting.Order[I]), C1, N1, T1, IsField);
  SplitRef(FSorting.Keys.Key(FSorting.Order[J]), C2, N2, T2, IsField);
  Result := TIdx(C1) - TIdx(C2);
  if Result = 0 then Result := SIdx(N1) - SIdx(N2);
  if Result <> 0 then Exit;
  if IsField then Result := TIdx(T1) - TIdx(T2) else Result := PIdx(T1) - PIdx(T2);
end;

function TDexWriter.CmpField(I, J: Integer): Integer;
begin
  Result := CmpRef(I, J, True);
end;

function TDexWriter.CmpMethod(I, J: Integer): Integer;
begin
  Result := CmpRef(I, J, False);
end;

procedure TDexWriter.Swap(I, J: Integer);
var
  T: Integer;
begin
  T := FSorting.Order[I];
  FSorting.Order[I] := FSorting.Order[J];
  FSorting.Order[J] := T;
end;

procedure TDexWriter.SortTable(T: TDexTable; Compare: TSortCompare);
var
  I: Integer;
begin
  SetLength(T.Order, T.Count);
  SetLength(T.Rank, T.Count);
  for I := 0 to T.Count - 1 do T.Order[I] := I;
  FSorting := T;
  QuickSort(0, T.Count - 1, Compare, Swap);
  for I := 0 to T.Count - 1 do T.Rank[T.Order[I]] := I;
end;

procedure TDexWriter.SortTables;
var
  I: Integer;
begin
  SetLength(FWide, FStrs.Count);
  for I := 0 to FStrs.Count - 1 do
  begin
    FWide[I] := Utf16(FStrs.Keys.Key(I));
  end;
  SortTable(FStrs, CmpStr);
  SortTable(FTypes, CmpRank);
  SortTable(FProtos, CmpProto);
  SortTable(FFields, CmpField);
  SortTable(FMethods, CmpMethod);
end;

function Lookup(T: TDexTable; const Key, What: string): Integer;
var
  Id: Integer;
begin
  Id := T.Keys.Find(Key);
  if Id < 0 then raise EDex.CreateFmt('Unknown %s: %s', [What, Key]);
  if Length(T.Rank) = 0 then Result := Id else Result := T.Rank[Id];
end;

function TDexWriter.SIdx(const S: string): Integer;
begin
  Result := Lookup(FStrs, S, 'string');
end;

function TDexWriter.TIdx(const D: string): Integer;
begin
  Result := Lookup(FTypes, D, 'type');
end;

function TDexWriter.PIdx(const P: string): Integer;
begin
  Result := Lookup(FProtos, P, 'prototype');
end;

function TDexWriter.FIdx(const R: string): Integer;
begin
  Result := Lookup(FFields, R, 'field');
end;

function TDexWriter.MIdx(const R: string): Integer;
begin
  Result := Lookup(FMethods, R, 'method');
end;

function TDexWriter.Here: Cardinal;
begin
  Result := FDataOff + Cardinal(Length(FData));
end;


procedure TDexWriter.MapItem(Typ, Size, Ofs: Cardinal);
begin
  if Size = 0 then Exit;
  FMap := FMap + ApkU16(Typ) + ApkU16(0) + ApkU32(Size) + ApkU32(Ofs);
  Inc(FMapCount);
end;

{ a type_list (written once per distinct list); 0 for none }
function TDexWriter.TypeList(const Types: TStrings): Cardinal;
var
  Key, S: string;
  I, Id: Integer;
begin
  Result := 0;
  if Types.Count = 0 then Exit;
  Key := Types.Text;
  Id := FTypeLists.Find(Key);
  if Id >= 0 then
  begin
    Result := FTypeListOffs[Id];
    Exit;
  end;
  Pad4(FData);
  Result := Here;
  S := ApkU32(Types.Count);
  for I := 0 to Types.Count - 1 do S := S + ApkU16(TIdx(Types[I]));
  FData := FData + S;
  Id := FTypeLists.Id(Key);
  SetLength(FTypeListOffs, Id + 1);
  FTypeListOffs[Id] := Result;
end;

function U16At(V: Integer): string;
begin
  Result := ApkU16(Cardinal(V) and $FFFF);
end;

function TDexWriter.CodeItem(M: TDexMethod; Cls: TDexClass): Cardinal;
type
  TRange = record
    S, E: Integer;                 // addresses
    Handlers: array of Integer;    // tries, inner first
  end;
var
  Code: TDexCode;
  Pos: array of Integer;
  I, J, K, N, Addr, Outs, Ins, Off, Units: Integer;
  Insns, S, Tries, Handlers: string;
  Ranges: array of TRange;
  Bounds: array of Integer;
  HandlerKeys: TInterner;
  HandlerOffs: array of Integer;
  Key: string;
  CatchAll: Integer;

  function LabelPos(L: TDexLabel): Integer;
  begin
    if (L < 0) or (L > High(Code.FLabels)) or (Code.FLabels[L] < 0) then
      raise EDex.CreateFmt('A label of %s%s is not placed', [Cls.Desc, M.Name]);
    Result := Pos[Code.FLabels[L]];
  end;

  function Branch(const X: TDexInsn; Bits: Integer): Integer;
  begin
    Result := LabelPos(X.Target) - X.Pos;
    if (Bits = 16) and ((Result < -32768) or (Result > 32767)) then
      raise EDex.CreateFmt('A branch of %s%s is too far', [Cls.Desc, M.Name]);
  end;

  function RefIdx(const X: TDexInsn): Integer;
  begin
    case X.RefKind of
      drString: Result := SIdx(X.Ref);
      drType: Result := TIdx(X.Ref);
      drField: Result := FIdx(X.Ref);
      drMethod: Result := MIdx(X.Ref);
    else
      Result := 0;
    end;
  end;

  function Covers(const T: TDexTry; A: Integer): Boolean;
  begin
    Result := (A >= LabelPos(T.StartL)) and (A < LabelPos(T.EndL));
  end;

begin
  Code := M.Code;
  { addresses: instructions, then the switch tables, each 4-byte aligned }
  SetLength(Pos, Code.FCount + 1);
  Addr := 0;
  for I := 0 to Code.FCount - 1 do
  begin
    Pos[I] := Addr;
    Code.FInsns[I].Pos := Addr;
    Inc(Addr, FmtUnits[Code.FInsns[I].Fmt]);
  end;
  Pos[Code.FCount] := Addr;
  Insns := '';
  Outs := 0;
  for I := 0 to Code.FCount - 1 do
    with Code.FInsns[I] do
    begin
      case Fmt of
        df10x: S := ApkU16(Op);
        df12x: S := ApkU16((B shl 12) or (A shl 8) or Op);
        df11n: S := ApkU16(((Lit and $F) shl 12) or (A shl 8) or Op);
        df11x: S := ApkU16((A shl 8) or Op);
        df10t: S := ApkU16(((Branch(Code.FInsns[I], 8) and $FF) shl 8) or Op);
        df20t: S := ApkU16(Op) + U16At(Branch(Code.FInsns[I], 16));
        df22x: S := ApkU16((A shl 8) or Op) + ApkU16(B);
        df21t: S := ApkU16((A shl 8) or Op) + U16At(Branch(Code.FInsns[I], 16));
        df21s, df21h: S := ApkU16((A shl 8) or Op) + U16At(Lit);
        df21c: S := ApkU16((A shl 8) or Op) + ApkU16(RefIdx(Code.FInsns[I]));
        df23x: S := ApkU16((A shl 8) or Op) + ApkU16((C shl 8) or B);
        df22b: S := ApkU16((A shl 8) or Op) + ApkU16(((Lit and $FF) shl 8) or B);
        df22t: S := ApkU16((B shl 12) or (A shl 8) or Op) + U16At(Branch(Code.FInsns[I], 16));
        df22s: S := ApkU16((B shl 12) or (A shl 8) or Op) + U16At(Lit);
        df22c: S := ApkU16((B shl 12) or (A shl 8) or Op) + ApkU16(RefIdx(Code.FInsns[I]));
        df30t: S := ApkU16(Op) + ApkU32(Cardinal(Branch(Code.FInsns[I], 32)));
        df32x: S := ApkU16(Op) + ApkU16(A) + ApkU16(B);
        df31i: S := ApkU16((A shl 8) or Op) + ApkU32(Cardinal(Lit));
        df31t: S := ApkU16((A shl 8) or Op) + ApkU32(0);      // the table's offset, below
        df31c: S := ApkU16((A shl 8) or Op) + ApkU32(RefIdx(Code.FInsns[I]));
        df35c:
          begin
            S := ApkU16((A shl 12) or (((Lit shr 16) and $F) shl 8) or Op) + ApkU16(RefIdx(Code.FInsns[I])) +
              ApkU16(Lit and $FFFF);
            if (RefKind = drMethod) and (A > Outs) then Outs := A;
          end;
        df3rc:
          begin
            S := ApkU16((A shl 8) or Op) + ApkU16(RefIdx(Code.FInsns[I])) + ApkU16(B);
            if (RefKind = drMethod) and (A > Outs) then Outs := A;
          end;
        df51l: S := ApkU16((A shl 8) or Op) + ApkU32(Int64Rec(Lit).Lo) + ApkU32(Int64Rec(Lit).Hi);
      end;
      Insns := Insns + S;
    end;
  { the switch tables }
  for I := 0 to High(Code.FSwitches) do
  begin
    if (Length(Insns) div 2) mod 2 <> 0 then Insns := Insns + ApkU16(OP_NOP);
    Units := Length(Insns) div 2;
    with Code.FSwitches[I] do
    begin
      Off := Units - Pos[Insn];
      Move(Off, Insns[Pos[Insn] * 2 + 3], 4);
      S := ApkU16($0100) + ApkU16(Length(Targets)) + ApkU32(Cardinal(FirstKey));
      for J := 0 to High(Targets) do S := S + ApkU32(Cardinal(LabelPos(Targets[J]) - Pos[Insn]));
    end;
    Insns := Insns + S;
  end;
  Units := Length(Insns) div 2;

  { the try ranges: cut at every region's ends, each piece's handlers inner (shorter) first }
  Tries := '';
  Handlers := '';
  N := 0;
  if Length(Code.FTries) > 0 then
  begin
    for I := 0 to High(Code.FTries) do
    begin
      SetLength(Bounds, Length(Bounds) + 2);
      Bounds[High(Bounds) - 1] := LabelPos(Code.FTries[I].StartL);
      Bounds[High(Bounds)] := LabelPos(Code.FTries[I].EndL);
    end;
    for I := 1 to High(Bounds) do                                  // sort, few items
      for J := I downto 1 do
        if Bounds[J - 1] > Bounds[J] then
        begin
          K := Bounds[J];
          Bounds[J] := Bounds[J - 1];
          Bounds[J - 1] := K;
        end else Break;
    for I := 0 to High(Bounds) - 1 do
    begin
      if Bounds[I] = Bounds[I + 1] then Continue;
      SetLength(Ranges, Length(Ranges) + 1);
      with Ranges[High(Ranges)] do
      begin
        S := Bounds[I];
        E := Bounds[I + 1];
        for J := 0 to High(Code.FTries) do
          if Covers(Code.FTries[J], S) then
          begin
            { inner first: a shorter region, then the one added first }
            K := Length(Handlers);
            SetLength(Handlers, K + 1);
            while (K > 0) and ((LabelPos(Code.FTries[Handlers[K - 1]].EndL) -
              LabelPos(Code.FTries[Handlers[K - 1]].StartL) > LabelPos(Code.FTries[J].EndL) -
              LabelPos(Code.FTries[J].StartL))) do
            begin
              Handlers[K] := Handlers[K - 1];
              Dec(K);
            end;
            Handlers[K] := J;
          end;
        if Length(Handlers) = 0 then SetLength(Ranges, Length(Ranges) - 1);
      end;
    end;
    { encoded handler lists, one per distinct list }
    HandlerKeys := TInterner.Create(16);
    try
      Handlers := '';
      for I := 0 to High(Ranges) do
      begin
        Key := '';
        for J := 0 to High(Ranges[I].Handlers) do Key := Key + IntToStr(Ranges[I].Handlers[J]) + ',';
        if HandlerKeys.Find(Key) >= 0 then Continue;
        K := HandlerKeys.Id(Key);
        SetLength(HandlerOffs, K + 1);
        HandlerOffs[K] := Length(Handlers);
        S := '';
        N := 0;
        CatchAll := -1;
        for J := 0 to High(Ranges[I].Handlers) do
          with Code.FTries[Ranges[I].Handlers[J]] do
            if CatchType = '' then
            begin
              CatchAll := LabelPos(Handler);
              Break;
            end
            else
            begin
              S := S + ULeb(TIdx(CatchType)) + ULeb(LabelPos(Handler));
              Inc(N);
            end;
        if CatchAll >= 0 then Handlers := Handlers + SLeb(-N) + S + ULeb(CatchAll)
        else Handlers := Handlers + SLeb(N) + S;
      end;
      Handlers := ULeb(HandlerKeys.Count) + Handlers;
      K := Length(ULeb(HandlerKeys.Count));
      for I := 0 to High(Ranges) do
      begin
        Key := '';
        for J := 0 to High(Ranges[I].Handlers) do Key := Key + IntToStr(Ranges[I].Handlers[J]) + ',';
        Tries := Tries + ApkU32(Ranges[I].S) + ApkU16(Ranges[I].E - Ranges[I].S) +
          ApkU16(HandlerOffs[HandlerKeys.Find(Key)] + K);
      end;
      N := Length(Ranges);
    finally
      HandlerKeys.Free;
    end;
  end;

  Ins := DexArgWords(M.Proto, M.Flags and ACC_STATIC <> 0);
  if Code.Registers < Ins then raise EDex.CreateFmt('%s%s has fewer registers than arguments', [Cls.Desc, M.Name]);
  Pad4(FData);
  Result := Here;
  { the debug information goes elsewhere: its offset is patched in }
  FData := FData + ApkU16(Code.Registers) + ApkU16(Ins) + ApkU16(Outs) + ApkU16(N) + ApkU32(0) + ApkU32(Units) +
    Insns;
  if N > 0 then
  begin
    if Units mod 2 <> 0 then FData := FData + ApkU16(0);
    FData := FData + Tries + Handlers;
  end;
end;

{ debug_info_item: the parameters' names, then positions and locals }
function TDexWriter.DebugInfo(Code: TDexCode; const Pos: array of Integer): Cardinal;
const
  DBG_END_SEQUENCE = 0; DBG_ADVANCE_PC = 1; DBG_ADVANCE_LINE = 2; DBG_START_LOCAL = 3; DBG_END_LOCAL = 5;
var
  I, Addr, LineNo, FirstLine, A: Integer;
  S: string;
begin
  FirstLine := 0;
  for I := 0 to High(Code.FDebug) do
    if Code.FDebug[I].Kind = ddLine then
    begin
      FirstLine := Code.FDebug[I].Value;
      Break;
    end;
  S := ULeb(FirstLine) + ULeb(Code.FParamNames.Count);
  for I := 0 to Code.FParamNames.Count - 1 do
    if Code.FParamNames[I] = '' then S := S + ULeb(0) else S := S + ULeb(SIdx(Code.FParamNames[I]) + 1);
  Addr := 0;
  LineNo := FirstLine;
  for I := 0 to High(Code.FDebug) do
    with Code.FDebug[I] do
    begin
      A := Pos[Insn];
      if A > Addr then
      begin
        S := S + Chr(DBG_ADVANCE_PC) + ULeb(A - Addr);
        Addr := A;
      end;
      case Kind of
        ddLine:
          begin
            if Value <> LineNo then S := S + Chr(DBG_ADVANCE_LINE) + SLeb(Value - LineNo);
            LineNo := Value;
            S := S + Chr($0A + 4);                 // a position entry: line + 0, address + 0
          end;
        ddStartLocal: S := S + Chr(DBG_START_LOCAL) + ULeb(Value) + ULeb(SIdx(Name) + 1) + ULeb(TIdx(TypeDesc) + 1);
        ddEndLocal: S := S + Chr(DBG_END_LOCAL) + ULeb(Value);
      end;
    end;
  S := S + Chr(DBG_END_SEQUENCE);
  Result := Here;
  FData := FData + S;
end;

{ superclasses and interfaces defined here before the classes that extend them }
function TDexWriter.OrderedClasses: TList;
var
  Done: TInterner;
  List: TList;
  I: Integer;

  procedure Visit(Cls: TDexClass);
  var
    K: Integer;
  begin
    if (Cls = nil) or (Done.Find(Cls.Desc) >= 0) then Exit;
    Done.Id(Cls.Desc);
    Visit(FFile.FindClass(Cls.Super));
    for K := 0 to Cls.Interfaces.Count - 1 do Visit(FFile.FindClass(Cls.Interfaces[K]));
    List.Add(Cls);
  end;

begin
  List := TList.Create;
  Done := TInterner.Create(64);
  try
    for I := 0 to FFile.ClassCount - 1 do Visit(FFile.ClassAt(I));
  finally
    Done.Free;
  end;
  Result := List;
end;

type
  TMemberRow = record
    Idx: Integer;
    Flags: Cardinal;
    CodeOff: Cardinal;
  end;
  TMemberRows = array of TMemberRow;

procedure SortRows(var R: TMemberRows);
var
  I, J: Integer;
  T: TMemberRow;
begin
  for I := 1 to High(R) do
  begin
    T := R[I];
    J := I;
    while (J > 0) and (R[J - 1].Idx > T.Idx) do
    begin
      R[J] := R[J - 1];
      Dec(J);
    end;
    R[J] := T;
  end;
end;

function EncodeRows(const R: TMemberRows; WithCode: Boolean): string;
var
  I, Prev: Integer;
begin
  Result := '';
  Prev := 0;
  for I := 0 to High(R) do
  begin
    Result := Result + ULeb(R[I].Idx - Prev) + ULeb(R[I].Flags);
    if WithCode then Result := Result + ULeb(R[I].CodeOff);
    Prev := R[I].Idx;
  end;
end;

procedure AddRow(var R: TMemberRows; Idx: Integer; Flags, CodeOff: Cardinal);
begin
  SetLength(R, Length(R) + 1);
  R[High(R)].Idx := Idx;
  R[High(R)].Flags := Flags;
  R[High(R)].CodeOff := CodeOff;
end;

{ a table's size and offset in the header: the offset 0 when it is empty }
function Table(Count: Integer; Ofs: Cardinal): string;
begin
  if Count = 0 then Ofs := 0;
  Result := ApkU32(Count) + ApkU32(Ofs);
end;

function Adler32(const S: string; From: Integer): Cardinal;
var
  A, B: Cardinal;
  I: Integer;
begin
  A := 1;
  B := 0;
  for I := From to Length(S) do
  begin
    A := (A + Ord(S[I])) mod 65521;
    B := (B + A) mod 65521;
  end;
  Result := (B shl 16) or A;
end;

function TDexWriter.Build: string;
var
  StrIdsOff, TypeIdsOff, ProtoIdsOff, FieldIdsOff, MethodIdsOff, ClassDefsOff: Cardinal;
  CodeOff, TypeListOff, StrDataOff, DebugOff, ClassDataOff, MapOff: Cardinal;
  NCode, NDebug, I, J, C: Integer;
  Classes: TList;
  Cls: TDexClass;
  M: TDexMethod;
  F: TDexField;
  Code: TDexCode;
  CodeOffs, DebugOffs, ProtoParams, ClassData, Interfaces, StrOffs: array of Cardinal;
  Pos: array of Integer;
  L: TStringList;
  StaticF, InstF, Direct, Virt: TMemberRows;
  Ids, Head, Cls1, Proto1, Field1, Name1: string;
  K, Addr: Integer;
  CodeAt: array of Integer;        // the code item of a method, in FData, to patch its debug offset
begin
  Collect;
  SortTables;
  if (FTypes.Count > $FFFF) or (FFields.Count > $FFFF) or (FMethods.Count > $FFFF) then
    raise EDex.Create('The program has more than 65535 types, fields or methods: one DEX file cannot hold it.');
  Classes := OrderedClasses;
  try
    StrIdsOff := $70;
    TypeIdsOff := StrIdsOff + 4 * Cardinal(FStrs.Count);
    ProtoIdsOff := TypeIdsOff + 4 * Cardinal(FTypes.Count);
    FieldIdsOff := ProtoIdsOff + 12 * Cardinal(FProtos.Count);
    MethodIdsOff := FieldIdsOff + 8 * Cardinal(FFields.Count);
    ClassDefsOff := MethodIdsOff + 8 * Cardinal(FMethods.Count);
    FDataOff := ClassDefsOff + 32 * Cardinal(Classes.Count);
    FData := '';
    FMap := '';
    FMapCount := 0;

    { code items }
    CodeOff := Here;
    NCode := 0;
    SetLength(CodeOffs, 0);
    SetLength(CodeAt, 0);
    for C := 0 to Classes.Count - 1 do
    begin
      Cls := Classes[C];
      for I := 0 to Cls.MethodCount - 1 do
      begin
        M := Cls.Method(I);
        SetLength(CodeOffs, Length(CodeOffs) + 1);
        SetLength(CodeAt, Length(CodeAt) + 1);
        CodeOffs[High(CodeOffs)] := 0;
        if M.Code = nil then Continue;
        CodeOffs[High(CodeOffs)] := CodeItem(M, Cls);
        CodeAt[High(CodeAt)] := CodeOffs[High(CodeOffs)] - FDataOff;
        Inc(NCode);
      end;
    end;

    { type lists: the prototypes' parameters, the classes' interfaces }
    Pad4(FData);
    TypeListOff := Here;
    SetLength(ProtoParams, FProtos.Count);
    for I := 0 to FProtos.Count - 1 do
    begin
      L := DexParams(FProtos.Keys.Key(FProtos.Order[I]));
      try
        ProtoParams[I] := TypeList(L);
      finally
        L.Free;
      end;
    end;
    SetLength(Interfaces, Classes.Count);
    for C := 0 to Classes.Count - 1 do Interfaces[C] := TypeList(TDexClass(Classes[C]).Interfaces);

    { string data }
    StrDataOff := Here;
    SetLength(StrOffs, FStrs.Count);
    for I := 0 to FStrs.Count - 1 do
    begin
      StrOffs[I] := Here;
      J := FStrs.Order[I];
      FData := FData + ULeb(Length(FWide[J])) + Mutf8(FWide[J]) + #0;
    end;

    { debug information, patched into the code items }
    DebugOff := Here;
    NDebug := 0;
    K := 0;
    for C := 0 to Classes.Count - 1 do
    begin
      Cls := Classes[C];
      for I := 0 to Cls.MethodCount - 1 do
      begin
        Code := Cls.Method(I).Code;
        if (Code <> nil) and ((Length(Code.FDebug) > 0) or (Code.FParamNames.Count > 0)) then
        begin
          SetLength(Pos, Code.FCount + 1);
          Addr := 0;
          for J := 0 to Code.FCount - 1 do
          begin
            Pos[J] := Addr;
            Inc(Addr, FmtUnits[Code.FInsns[J].Fmt]);
          end;
          Pos[Code.FCount] := Addr;
          J := DebugInfo(Code, Pos);
          Move(J, FData[CodeAt[K] + 9], 4);
          Inc(NDebug);
        end;
        Inc(K);
      end;
    end;

    { class data }
    ClassDataOff := Here;
    SetLength(ClassData, Classes.Count);
    K := 0;
    for C := 0 to Classes.Count - 1 do
    begin
      Cls := Classes[C];
      SetLength(StaticF, 0);
      SetLength(InstF, 0);
      SetLength(Direct, 0);
      SetLength(Virt, 0);
      for I := 0 to Cls.FieldCount - 1 do
      begin
        F := Cls.Field(I);
        J := FIdx(Cls.Desc + '->' + F.Name + ':' + F.TypeDesc);
        if F.Flags and ACC_STATIC <> 0 then AddRow(StaticF, J, F.Flags, 0) else AddRow(InstF, J, F.Flags, 0);
      end;
      for I := 0 to Cls.MethodCount - 1 do
      begin
        M := Cls.Method(I);
        J := MIdx(Cls.Desc + '->' + M.Name + M.Proto);
        if (M.Flags and (ACC_STATIC or ACC_PRIVATE or ACC_CONSTRUCTOR) <> 0) or (M.Name = '<init>') or
          (M.Name = '<clinit>') then
          AddRow(Direct, J, M.Flags, CodeOffs[K])
        else
          AddRow(Virt, J, M.Flags, CodeOffs[K]);
        Inc(K);
      end;
      SortRows(StaticF);
      SortRows(InstF);
      SortRows(Direct);
      SortRows(Virt);
      ClassData[C] := Here;
      FData := FData + ULeb(Length(StaticF)) + ULeb(Length(InstF)) + ULeb(Length(Direct)) + ULeb(Length(Virt)) +
        EncodeRows(StaticF, False) + EncodeRows(InstF, False) + EncodeRows(Direct, True) + EncodeRows(Virt, True);
    end;

    { the map }
    Pad4(FData);
    MapOff := Here;
    MapItem($0000, 1, 0);
    MapItem($0001, FStrs.Count, StrIdsOff);
    MapItem($0002, FTypes.Count, TypeIdsOff);
    MapItem($0003, FProtos.Count, ProtoIdsOff);
    MapItem($0004, FFields.Count, FieldIdsOff);
    MapItem($0005, FMethods.Count, MethodIdsOff);
    MapItem($0006, Classes.Count, ClassDefsOff);
    MapItem($2001, NCode, CodeOff);
    MapItem($1001, FTypeLists.Count, TypeListOff);
    MapItem($2002, FStrs.Count, StrDataOff);
    MapItem($2003, NDebug, DebugOff);
    MapItem($2000, Classes.Count, ClassDataOff);
    MapItem($1000, 1, MapOff);
    FData := FData + ApkU32(FMapCount) + FMap;

    { the index tables }
    Ids := '';
    for I := 0 to FStrs.Count - 1 do Ids := Ids + ApkU32(StrOffs[I]);
    for I := 0 to FTypes.Count - 1 do Ids := Ids + ApkU32(SIdx(FTypes.Keys.Key(FTypes.Order[I])));
    for I := 0 to FProtos.Count - 1 do
    begin
      Proto1 := FProtos.Keys.Key(FProtos.Order[I]);
      Ids := Ids + ApkU32(SIdx(DexShorty(Proto1))) + ApkU32(TIdx(DexReturn(Proto1))) + ApkU32(ProtoParams[I]);
    end;
    for I := 0 to FFields.Count - 1 do
    begin
      SplitRef(FFields.Keys.Key(FFields.Order[I]), Cls1, Name1, Field1, True);
      Ids := Ids + ApkU16(TIdx(Cls1)) + ApkU16(TIdx(Field1)) + ApkU32(SIdx(Name1));
    end;
    for I := 0 to FMethods.Count - 1 do
    begin
      SplitRef(FMethods.Keys.Key(FMethods.Order[I]), Cls1, Name1, Proto1, False);
      Ids := Ids + ApkU16(TIdx(Cls1)) + ApkU16(PIdx(Proto1)) + ApkU32(SIdx(Name1));
    end;
    for C := 0 to Classes.Count - 1 do
    begin
      Cls := Classes[C];
      Ids := Ids + ApkU32(TIdx(Cls.Desc)) + ApkU32(Cls.Flags);
      if Cls.Super = '' then Ids := Ids + ApkU32($FFFFFFFF) else Ids := Ids + ApkU32(TIdx(Cls.Super));
      Ids := Ids + ApkU32(Interfaces[C]);
      if Cls.SourceFile = '' then Ids := Ids + ApkU32($FFFFFFFF) else Ids := Ids + ApkU32(SIdx(Cls.SourceFile));
      Ids := Ids + ApkU32(0) + ApkU32(ClassData[C]) + ApkU32(0);
    end;
  finally
    Classes.Free;
  end;

  Pad4(FData);
  Head := 'dex'#10'035'#0 + ApkU32(0) + StringOfChar(#0, 20) +
    ApkU32(FDataOff + Cardinal(Length(FData))) + ApkU32($70) + ApkU32($12345678) + ApkU32(0) + ApkU32(0) +
    ApkU32(MapOff) + Table(FStrs.Count, StrIdsOff) + Table(FTypes.Count, TypeIdsOff) +
    Table(FProtos.Count, ProtoIdsOff) + Table(FFields.Count, FieldIdsOff) + Table(FMethods.Count, MethodIdsOff) +
    Table(FFile.ClassCount, ClassDefsOff) + ApkU32(Length(FData)) + ApkU32(FDataOff);
  Result := Head + Ids + FData;
  if Cardinal(Length(Head + Ids)) <> FDataOff then raise EDex.Create('DEX layout');
  Head := ApkSha(BCRYPT_SHA1_ALGORITHM, Copy(Result, 33, MaxInt));
  Move(Head[1], Result[13], 20);
  J := Integer(Adler32(Result, 13));
  Move(J, Result[9], 4);
end;

function TDexFile.Build: string;
var
  W: TDexWriter;
begin
  W := TDexWriter.Create(Self);
  try
    Result := W.Build;
  finally
    W.Free;
  end;
end;

function TDexFile.BuildPackage(const Pkg: string): string;
var
  All, Part: TList;
  I: Integer;
begin
  All := FClasses;
  Part := TList.Create;
  try
    for I := 0 to All.Count - 1 do
      if SameText(Copy(TDexClass(All[I]).Desc, 1, Length(Pkg) + 2), 'L' + Pkg + '/') then Part.Add(All[I]);
    FClasses := Part;
    Result := Build;
  finally
    FClasses := All;
    Part.Free;
  end;
end;

end.
