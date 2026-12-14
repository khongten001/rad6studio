unit SdDroidGen;
{ C++ front end for Android programs, F3: the IR -> Dalvik code generator. It turns the SdDroidIr bodies SdDroidCpp
  lowers into a TDexFile (SdDex), using the same register discipline SdDroidComp's TGen uses:
    - v0..v5 are scratch, for the 4-bit register fields of the 2- and 3-operand forms;
    - locals and temporaries are numbered 6 upward, a high-water mark is kept;
    - parameters are numbered from ArgBase and moved down onto the frame at Finish (RemapRegisters).
  This increment emits the core subset: static functions/methods with int locals and parameters, integer
  arithmetic/bitwise, comparison/logical results 0/1 by branches, negation/complement, calls to free functions,
  return, if/else, while, do, break, continue and expression statements. Class fields, new/delete, strings,
  wide values and try/throw are reported as not-yet-lowered, never mis-generated. }

interface

uses
  SysUtils, Classes, SdDex, SdDroidIr, SdCppSem;

type
  { one lowered method: its symbol, its parameters, and its IR body (an ikBlock) }
  TSdIrMethod = class
  public
    Sym: TSdSym;
    Params: TList;   // TSdSym skParam, in order
    Body: TSdIrNode;
    constructor Create(ASym: TSdSym; ABody: TSdIrNode);
    destructor Destroy; override;
    procedure AddParam(Sym: TSdSym);
  end;

  { a lowered unit: its free functions and its classes' methods }
  TSdIrProgram = class
  public
    Sem: TSdCppSem;
    Methods: TList;   // TSdIrMethod
    constructor Create(ASem: TSdCppSem);
    destructor Destroy; override;
    function AddMethod(Sym: TSdSym; Body: TSdIrNode): TSdIrMethod;
  end;

{ emit the DEX for a lowered unit; False (and Errors via the exception message) when a body uses a construct the
  generator does not handle yet. DexSize is the DEX's byte length. }
function SdDroidEmitDex(Prog: TSdIrProgram; out Dex: string; out DexSize: Integer; out GenErrors: TStrings;
  const PackageName: string = ''): Boolean;

{ add a lowered C++ program's classes and methods to an existing DEX (one that already holds the Pascal RTL), so a C++
  class can extend an RTL class and both live in one DEX. It does not Build: the caller builds once at the end. }
procedure SdDroidEmitInto(DexFile: TDexFile; Prog: TSdIrProgram; out GenErrors: TStrings;
  const PackageName: string = '');


implementation

const
  ScratchRegs = 6;
  ArgBase = $4000;

{ the IEEE-754 bits of a double, for CONST_WIDE }
function DblBits(V: Double): Int64;
begin
  Result := 0;
  Move(V, Result, 8);
end;

type
  TDroidMethodGen = class
  private
    FCode: TDexCode;
    FSym: TSdSym;
    FNextReg, FMaxReg: Integer;
    FParamWords: Integer;
    FBreak: TList;      // TDexLabel
    FContinue: TList;   // TDexLabel
    FErrors: TStrings;
    FReturnDesc: string;
    function AllocWords(N: Integer): Integer;
    procedure Release(Mark: Integer);
    procedure LoadInt(Reg: Integer; V: Int64);
    procedure Move(Dst, Src: Integer);
    procedure MoveTyped(Dst, Src: Integer; const Desc: string);
    function Scratch(Reg: Integer; Slot: Integer): Integer;
    { as Scratch, but the copy keeps the value's type: an object through move-object, a wide through move-wide (a
      4-bit operand field needs a low register, and the Dalvik verifier tracks reference/wide register types) }
    function ScratchT(Reg: Integer; Slot: Integer; const Desc: string): Integer;
    function EmitExpr(Node: TSdIrNode): Integer;
    function EmitCompare(const Op: string; L, R: Integer): Integer;
    function EmitCall(Node: TSdIrNode): Integer;
    function EnsureStringReg(Reg: Integer; const Desc: string): Integer;
    function ToDouble(Reg: Integer; const FromDesc: string): Integer;
    function EmitDoubleCompare(const Op: string; L, R: Integer): Integer;
    procedure EmitTry(Node: TSdIrNode);
    procedure EmitStmt(Node: TSdIrNode);
    procedure EmitBlock(Node: TSdIrNode);
    procedure EmitReturn(Node: TSdIrNode);
    procedure AddError(const Msg: string; Node: TSdIrNode);
  public
    constructor Create(Code: TDexCode; Sym: TSdSym);
    destructor Destroy; override;
    procedure AddParam(Sym: TSdSym);
    procedure Finish;
    property Errors: TStrings read FErrors;
  end;

constructor TSdIrMethod.Create(ASym: TSdSym; ABody: TSdIrNode);
begin
  inherited Create;
  Sym := ASym;
  Params := TList.Create;
  Body := ABody;
end;

destructor TSdIrMethod.Destroy;
begin
  Params.Free;
  inherited Destroy;
end;

procedure TSdIrMethod.AddParam(Sym: TSdSym);
begin
  Params.Add(Sym);
end;

constructor TSdIrProgram.Create(ASem: TSdCppSem);
begin
  inherited Create;
  Sem := ASem;
  Methods := TList.Create;
end;

destructor TSdIrProgram.Destroy;
var
  I: Integer;
begin
  for I := 0 to Methods.Count - 1 do
  begin
    TSdIrMethod(Methods[I]).Body.Free;
    TSdIrMethod(Methods[I]).Free;
  end;
  Methods.Free;
  inherited Destroy;
end;

function TSdIrProgram.AddMethod(Sym: TSdSym; Body: TSdIrNode): TSdIrMethod;
begin
  Result := TSdIrMethod.Create(Sym, Body);
  Methods.Add(Result);
end;

{ TDroidMethodGen }

constructor TDroidMethodGen.Create(Code: TDexCode; Sym: TSdSym);
begin
  inherited Create;
  FCode := Code;
  FSym := Sym;
  FNextReg := ScratchRegs;
  FMaxReg := ScratchRegs;
  FParamWords := 0;
  FBreak := TList.Create;
  FContinue := TList.Create;
  FErrors := TStringList.Create;
  FReturnDesc := Sym.Desc;
end;

destructor TDroidMethodGen.Destroy;
begin
  FBreak.Free;
  FContinue.Free;
  FErrors.Free;
  inherited Destroy;
end;

procedure TDroidMethodGen.AddError(const Msg: string; Node: TSdIrNode);
var L, C: Integer;
begin
  if Node <> nil then begin L := Node.Line; C := Node.Col; end else begin L := 0; C := 0; end;
  FErrors.Add(Format('%s(%d,%d): %s', [FSym.JvmName, L, C, Msg]));
end;

function TDroidMethodGen.AllocWords(N: Integer): Integer;
begin
  Result := FNextReg;
  Inc(FNextReg, N);
  if FNextReg > FMaxReg then FMaxReg := FNextReg;
  if FNextReg > 250 then AddError('the routine is too large; split it', nil);
end;

procedure TDroidMethodGen.Release(Mark: Integer);
begin
  FNextReg := Mark;
end;

procedure TDroidMethodGen.AddParam(Sym: TSdSym);
begin
  Sym.Reg := ArgBase + FParamWords;
  if SdIsWide(Sym.Desc) then Inc(FParamWords, 2) else Inc(FParamWords, 1);
end;

procedure TDroidMethodGen.Move(Dst, Src: Integer);
begin
  if Dst = Src then Exit;
  if (Dst < 16) and (Src < 16) then FCode.I12x(OP_MOVE, Dst, Src)
  else if Dst < 256 then FCode.I22x(OP_MOVE_FROM16, Dst, Src)
  else FCode.I32x(OP_MOVE_16, Dst, Src);
end;

procedure TDroidMethodGen.MoveTyped(Dst, Src: Integer; const Desc: string);
begin
  if Dst = Src then Exit;
  if SdIsWide(Desc) then
  begin
    if (Dst < 16) and (Src < 16) then FCode.I12x(OP_MOVE_WIDE, Dst, Src)
    else if Dst < 256 then FCode.I22x(OP_MOVE_WIDE_FROM16, Dst, Src)
    else FCode.I32x(OP_MOVE_WIDE_16, Dst, Src);
  end
  else if SdIsRef(Desc) then
  begin
    if (Dst < 16) and (Src < 16) then FCode.I12x(OP_MOVE_OBJECT, Dst, Src)
    else if Dst < 256 then FCode.I22x(OP_MOVE_OBJECT_FROM16, Dst, Src)
    else FCode.I32x(OP_MOVE_OBJECT_16, Dst, Src);
  end
  else
    Move(Dst, Src);
end;

procedure TDroidMethodGen.LoadInt(Reg: Integer; V: Int64);
begin
  { const/4 has a 4-bit register field, so it may only target v0..v15; a higher register needs const/16 (8-bit) or const }
  if (Reg < 16) and (V >= -8) and (V <= 7) then FCode.I11n(OP_CONST_4, Reg, V)
  else if (Reg < 256) and (V >= -32768) and (V <= 32767) then FCode.I21s(OP_CONST_16, Reg, V)
  else if Reg < 256 then FCode.I31i(OP_CONST, Reg, V)
  else FCode.I51l(OP_CONST_WIDE, Reg, V);
end;

function TDroidMethodGen.Scratch(Reg: Integer; Slot: Integer): Integer;
begin
  if Reg < 16 then begin Result := Reg; Exit; end;
  Result := Slot * 2;
  Move(Result, Reg);
end;

function TDroidMethodGen.ScratchT(Reg: Integer; Slot: Integer; const Desc: string): Integer;
begin
  if Reg < 16 then begin Result := Reg; Exit; end;
  Result := Slot * 2;
  MoveTyped(Result, Reg, Desc);
end;

function TDroidMethodGen.EmitCompare(const Op: string; L, R: Integer): Integer;
var
  LTrue, LEnd: TDexLabel;
  Cc: Byte;
begin
  Result := AllocWords(1);
  LoadInt(Result, 0);
  if Op = '<' then Cc := OP_IF_LT
  else if Op = '>' then Cc := OP_IF_GT
  else if Op = '<=' then Cc := OP_IF_LE
  else if Op = '>=' then Cc := OP_IF_GE
  else if Op = '==' then Cc := OP_IF_EQ
  else Cc := OP_IF_NE;
  LTrue := FCode.NewLabel;
  LEnd := FCode.NewLabel;
  FCode.I22t(Cc, Scratch(L, 1), Scratch(R, 2), LTrue);
  FCode.Goto_(LEnd);
  FCode.Mark(LTrue);
  LoadInt(Result, 1);
  FCode.Mark(LEnd);
end;

function TDroidMethodGen.EnsureStringReg(Reg: Integer; const Desc: string): Integer;
var
  Sig: string;
begin
  if Desc = 'Ljava/lang/String;' then
  begin
    Result := Reg;
    Exit;
  end;
  { wrap a non-string value as a String through String.valueOf }
  Sig := 'Ljava/lang/String;->valueOf(';
  if Desc = 'Z' then Sig := Sig + 'Z)'
  else if Desc = 'C' then Sig := Sig + 'C)'
  else if Desc = 'J' then Sig := Sig + 'J)'
  else if Desc = 'D' then Sig := Sig + 'D)'
  else Sig := Sig + 'I)';
  Sig := Sig + 'Ljava/lang/String;';
  FCode.Invoke(OP_INVOKE_STATIC, Sig, [Scratch(Reg, 0)]);
  Result := AllocWords(1);
  FCode.I11x(OP_MOVE_RESULT_OBJECT, Result);
end;

function TDroidMethodGen.ToDouble(Reg: Integer; const FromDesc: string): Integer;
var
  Op: Byte;
  Src: Integer;
begin
  if FromDesc = 'D' then begin Result := Reg; Exit; end;
  if FromDesc = 'F' then Op := OP_FLOAT_TO_DOUBLE
  else if FromDesc = 'J' then Op := OP_LONG_TO_DOUBLE
  else Op := OP_INT_TO_DOUBLE;   { I, Z, C, B, S }
  Result := AllocWords(2);
  { the conversion is 12x (v0..v15): the source and the two-word result must be low. Pick scratch registers that do
    not collide with the source, then move a high result out. }
  if Reg >= 16 then begin Move(6, Reg); Src := 6; end else Src := Reg;   { v6 is above the low scratch slots below }
  if Result < 16 then FCode.I12x(Op, Result, Src)
  else begin
    if Src = 0 then begin Move(6, 0); Src := 6; end;   { keep the source clear of the v0/v1 result pair }
    FCode.I12x(Op, 0, Src);
    MoveTyped(Result, 0, 'D');
  end;
end;

function TDroidMethodGen.EmitDoubleCompare(const Op: string; L, R: Integer): Integer;
var
  Cmp: Integer;
  LTrue, LEnd: TDexLabel;
  Cc: Byte;
begin
  Cmp := AllocWords(1);
  { 23x has 8-bit register fields, so the wide operands go in directly (Scratch would keep only their low word) }
  FCode.I23x(OP_CMPL_DOUBLE, Cmp, L, R);
  Result := AllocWords(1);
  LoadInt(Result, 0);
  if Op = '<' then Cc := OP_IF_LTZ
  else if Op = '>' then Cc := OP_IF_GTZ
  else if Op = '<=' then Cc := OP_IF_LEZ
  else if Op = '>=' then Cc := OP_IF_GEZ
  else if Op = '==' then Cc := OP_IF_EQZ
  else Cc := OP_IF_NEZ;
  LTrue := FCode.NewLabel;
  LEnd := FCode.NewLabel;
  FCode.I21t(Cc, Cmp, LTrue);
  FCode.Goto_(LEnd);
  FCode.Mark(LTrue);
  LoadInt(Result, 1);
  FCode.Mark(LEnd);
end;

procedure TDroidMethodGen.EmitTry(Node: TSdIrNode);
var
  LStart, LEnd, LHandler, LAfter: TDexLabel;
  CatchBlk: TSdIrNode;
begin
  if Node.Count = 0 then Exit;
  LStart := FCode.NewLabel;
  LEnd := FCode.NewLabel;
  LHandler := FCode.NewLabel;
  LAfter := FCode.NewLabel;
  FCode.Mark(LStart);
  EmitStmt(Node.Kid(0));
  FCode.Mark(LEnd);
  FCode.Goto_(LAfter);
  FCode.Mark(LHandler);
  if Node.Count > 1 then
  begin
    CatchBlk := Node.Kid(1);
    if CatchBlk.Sym <> nil then
    begin
      CatchBlk.Sym.Reg := AllocWords(1);
      FCode.I11x(OP_MOVE_EXCEPTION, CatchBlk.Sym.Reg);
    end;
    EmitBlock(CatchBlk);
  end
  else
    FCode.I10x(OP_RETURN_VOID);   { no catch: rethrow-ish; keep the frame valid }
  FCode.Mark(LAfter);
  FCode.AddTry(LStart, LEnd, '', LHandler);
end;

function TDroidMethodGen.EmitCall(Node: TSdIrNode): Integer;
var
  WRegs: array of Integer;
  VRegs: array of Integer;
  VDescs: array of string;
  I, First, N, R: Integer;
  VCount, Total, Cur, Block: Integer;
  Fits35, Consec: Boolean;
begin
  if Node.Sym = nil then
  begin
    AddError('call to an unknown function: ' + Node.Text, Node);
    Result := AllocWords(1);
    LoadInt(Result, 0);
    Exit;
  end;
  if Node.Sym.IsStatic then
    First := 0           { every child is an argument }
  else
    First := 1;          { child 0 is the receiver }
  N := Node.Count - First;
  if N < 0 then N := 0;
  { the call's values, each a register and its descriptor: the receiver (an instance call), then the arguments }
  VCount := 0;
  if not Node.Sym.IsStatic then
  begin
    SetLength(VRegs, VCount + 1); SetLength(VDescs, VCount + 1);
    VRegs[VCount] := EmitExpr(Node.Kid(0));
    VDescs[VCount] := Node.Kid(0).Desc;
    Inc(VCount);
  end;
  for I := 0 to N - 1 do
  begin
    R := EmitExpr(Node.Kid(First + I));
    SetLength(VRegs, VCount + 1); SetLength(VDescs, VCount + 1);
    VRegs[VCount] := R;
    VDescs[VCount] := Node.Kid(First + I).Desc;
    Inc(VCount);
  end;
  { the invoke's register list counts words: a wide (double/long) value contributes its low and high registers. The
    35c form needs every word in v0..v15; otherwise the /range form needs the words consecutive. When they are not, the
    values are copied down into the low scratch registers v0.. (the sources are locals/temporaries in v6 and above, so
    this never grows the frame with a per-call block) - a wide pair moved whole, so it stays consecutive. }
  Total := 0;
  for I := 0 to VCount - 1 do
    if SdIsWide(VDescs[I]) then Inc(Total, 2) else Inc(Total, 1);
  SetLength(WRegs, Total);
  Cur := 0;
  for I := 0 to VCount - 1 do
  begin
    WRegs[Cur] := VRegs[I];
    if SdIsWide(VDescs[I]) then begin WRegs[Cur + 1] := VRegs[I] + 1; Inc(Cur, 2); end
    else Inc(Cur, 1);
  end;
  Fits35 := True;
  for I := 0 to Total - 1 do
    if WRegs[I] >= 16 then begin Fits35 := False; Break; end;
  Consec := True;
  for I := 1 to Total - 1 do
    if WRegs[I] <> WRegs[0] + I then begin Consec := False; Break; end;
  if (not Fits35) and (not Consec) and (Total > 0) then
  begin
    if Total <= 6 then
    begin
      Cur := 0;
      for I := 0 to VCount - 1 do
      begin
        MoveTyped(Cur, VRegs[I], VDescs[I]);
        if SdIsWide(VDescs[I]) then Inc(Cur, 2) else Inc(Cur, 1);
      end;
      for I := 0 to Total - 1 do WRegs[I] := I;
    end
    else
    begin
      Block := AllocWords(Total);
      Cur := Block;
      for I := 0 to VCount - 1 do
      begin
        MoveTyped(Cur, VRegs[I], VDescs[I]);
        if SdIsWide(VDescs[I]) then Inc(Cur, 2) else Inc(Cur, 1);
      end;
      for I := 0 to Total - 1 do WRegs[I] := Block + I;
    end;
  end;
  if Node.Sym.IsStatic then
    FCode.Invoke(OP_INVOKE_STATIC, Node.Sym.MethodRef, WRegs)
  else
    FCode.Invoke(OP_INVOKE_VIRTUAL, Node.Sym.MethodRef, WRegs);
  if Node.Desc = 'V' then
  begin
    Result := AllocWords(1);
    LoadInt(Result, 0);
  end
  else
  begin
    { move-result-wide writes two registers, object/int one }
    if SdIsWide(Node.Desc) then
    begin
      Result := AllocWords(2);
      FCode.I11x(OP_MOVE_RESULT_WIDE, Result);
    end
    else
    begin
      Result := AllocWords(1);
      if SdIsRef(Node.Desc) then FCode.I11x(OP_MOVE_RESULT_OBJECT, Result)
      else FCode.I11x(OP_MOVE_RESULT, Result);
    end;
  end;
end;

{ the number of parameters a method's prototype '(...)R' declares (a wide one still counts as one) }
function CountProtoParams(const Proto: string): Integer;
var
  P: Integer;
begin
  Result := 0;
  P := 2;
  if (Proto = '') or (Proto[1] <> '(') then Exit;
  while (P <= Length(Proto)) and (Proto[P] <> ')') do
  begin
    if Proto[P] = '[' then
    begin
      Inc(P);
      while (P <= Length(Proto)) and (Proto[P] = '[') do Inc(P);
      if (P <= Length(Proto)) and (Proto[P] = 'L') then
        while (P <= Length(Proto)) and (Proto[P] <> ';') do Inc(P);
    end
    else if Proto[P] = 'L' then
      while (P <= Length(Proto)) and (Proto[P] <> ';') do Inc(P);
    Inc(Result);
    Inc(P);
  end;
end;

{ the AGET/APUT opcode of an element type: Base is OP_AGET or OP_APUT, the variants follow it (wide, object, boolean,
  byte, char, short) }
function ArrayElemOp(const Desc: string; Base: Byte): Byte;
begin
  if (Desc = 'J') or (Desc = 'D') then Result := Base + 1
  else if (Desc <> '') and ((Desc[1] = 'L') or (Desc[1] = '[')) then Result := Base + 2
  else if Desc = 'Z' then Result := Base + 3
  else if Desc = 'B' then Result := Base + 4
  else if Desc = 'C' then Result := Base + 5
  else if Desc = 'S' then Result := Base + 6
  else Result := Base;
end;

function TDroidMethodGen.EmitExpr(Node: TSdIrNode): Integer;
var
  L, R, Mark, I, X, Src: Integer;
  Op: Byte;
  S: TSdSym;
  Regs: array of Integer;
  Proto: string;
begin
  Result := 0;
  if Node = nil then Exit;
  case Node.Kind of
    ikConstInt:
      begin Result := AllocWords(1); LoadInt(Result, Node.IntValue); end;
    ikConstNull:
      begin Result := AllocWords(1); FCode.I11n(OP_CONST_4, Result, 0); end;
    ikBool:
      begin Result := AllocWords(1); LoadInt(Result, Node.IntValue); end;
    ikConstStr:
      begin
        Result := AllocWords(1);
        FCode.I21c(OP_CONST_STRING, Result, drString, Node.StrValue);
      end;
    ikConstDouble:
      begin
        Result := AllocWords(2);
        FCode.I51l(OP_CONST_WIDE, Result, DblBits(Node.FloatValue));
      end;
    ikIdent:
      begin
        { a wide (double/long) value occupies two registers }
        if SdIsWide(Node.Desc) then Result := AllocWords(2) else Result := AllocWords(1);
        S := Node.Sym;
        if (S <> nil) and (S.Reg >= 0) then MoveTyped(Result, S.Reg, S.Desc)
        else if (S <> nil) and (S.Kind = skStaticField) then
        begin
          if SdIsWide(S.Desc) then FCode.I21c(OP_SGET_WIDE, Result, drField, S.FieldRef)
          else if SdIsRef(S.Desc) then FCode.I21c(OP_SGET_OBJECT, Result, drField, S.FieldRef)
          else FCode.I21c(OP_SGET, Result, drField, S.FieldRef);
        end
        else begin if SdIsWide(Node.Desc) then FCode.I51l(OP_CONST_WIDE, Result, 0) else LoadInt(Result, 0); end;
      end;
    ikUn:
      begin
        L := EmitExpr(Node.Kid(0));
        if Node.Text = '-' then
        begin
          Result := AllocWords(1);
          { neg-int is 12x (v0..v15): bring the operand into a low register and, when the result is high, negate into
            a low temp and move it out }
          Src := L;
          if Src >= 16 then begin Move(1, Src); Src := 1; end;
          if Result < 16 then FCode.I12x(OP_NEG_INT, Result, Src)
          else begin FCode.I12x(OP_NEG_INT, 0, Src); MoveTyped(Result, 0, 'I'); end;
        end
        else if Node.Text = '~' then
        begin
          Result := AllocWords(1);
          Src := L;
          if Src >= 16 then begin Move(1, Src); Src := 1; end;
          if Result < 16 then FCode.I12x(OP_NOT_INT, Result, Src)
          else begin FCode.I12x(OP_NOT_INT, 0, Src); MoveTyped(Result, 0, 'I'); end;
        end
        else
        begin
          { '!x' -> (x == 0) }
          R := AllocWords(1);
          LoadInt(R, 0);
          Result := EmitCompare('==', L, R);
        end;
      end;
    ikBin:
      begin
        { string operands: '+' is concat, '=='/'!=' is equals/not-equals }
        if (Node.Kid(0).Desc = 'Ljava/lang/String;') or (Node.Kid(1).Desc = 'Ljava/lang/String;') then
        begin
          if Node.Text = '+' then
          begin
            L := EnsureStringReg(EmitExpr(Node.Kid(0)), Node.Kid(0).Desc);
            R := EnsureStringReg(EmitExpr(Node.Kid(1)), Node.Kid(1).Desc);
            Result := AllocWords(1);
            FCode.Invoke(OP_INVOKE_VIRTUAL, 'Ljava/lang/String;->concat(Ljava/lang/String;)Ljava/lang/String;',
              [ScratchT(L, 0, 'Ljava/lang/String;'), ScratchT(R, 1, 'Ljava/lang/String;')]);
            FCode.I11x(OP_MOVE_RESULT_OBJECT, Result);
          end
          else if (Node.Text = '==') or (Node.Text = '!=') then
          begin
            L := EnsureStringReg(EmitExpr(Node.Kid(0)), Node.Kid(0).Desc);
            R := EnsureStringReg(EmitExpr(Node.Kid(1)), Node.Kid(1).Desc);
            Result := AllocWords(1);
            FCode.Invoke(OP_INVOKE_VIRTUAL, 'Ljava/lang/String;->equals(Ljava/lang/Object;)Z',
              [ScratchT(L, 0, 'Ljava/lang/String;'), ScratchT(R, 1, 'Ljava/lang/Object;')]);
            FCode.I11x(OP_MOVE_RESULT, Result);
            if Node.Text = '!=' then
            begin
              R := AllocWords(1);
              LoadInt(R, 1);
              FCode.I23x(OP_XOR_INT, Result, Result, R);
            end;
          end
          else
          begin
            AddError('string operator not lowered yet: ' + Node.Text, Node);
            Result := AllocWords(1);
            LoadInt(Result, 0);
          end;
        end
        else if (Node.Kid(0).Desc = 'D') or (Node.Kid(1).Desc = 'D') then
        begin
          L := ToDouble(EmitExpr(Node.Kid(0)), Node.Kid(0).Desc);
          R := ToDouble(EmitExpr(Node.Kid(1)), Node.Kid(1).Desc);
          if (Node.Text = '<') or (Node.Text = '>') or (Node.Text = '<=') or (Node.Text = '>=') or
             (Node.Text = '==') or (Node.Text = '!=') then
            Result := EmitDoubleCompare(Node.Text, L, R)
          else
          begin
            Result := AllocWords(2);
            Op := 0;
            if Node.Text = '+' then Op := OP_ADD_DOUBLE
            else if Node.Text = '-' then Op := OP_SUB_DOUBLE
            else if Node.Text = '*' then Op := OP_MUL_DOUBLE
            else if Node.Text = '/' then Op := OP_DIV_DOUBLE;
            if Op <> 0 then FCode.I23x(Op, Result, L, R)   { 23x is 8-bit: pass the wide registers directly }
            else
            begin
              AddError('double operator not lowered yet: ' + Node.Text, Node);
              LoadInt(Result, 0);
            end;
          end;
        end
        else
        begin
        L := EmitExpr(Node.Kid(0));
        if (Node.Text = '<') or (Node.Text = '>') or (Node.Text = '<=') or (Node.Text = '>=') or
           (Node.Text = '==') or (Node.Text = '!=') then
        begin
          R := EmitExpr(Node.Kid(1));
          Result := EmitCompare(Node.Text, L, R);
        end
        else
        begin
          Mark := FNextReg;
          R := EmitExpr(Node.Kid(1));
          Op := 0;
          if Node.Text = '+' then Op := OP_ADD_INT
          else if Node.Text = '-' then Op := OP_SUB_INT
          else if Node.Text = '*' then Op := OP_MUL_INT
          else if Node.Text = '/' then Op := OP_DIV_INT
          else if Node.Text = '%' then Op := OP_REM_INT
          else if Node.Text = '&' then Op := OP_AND_INT
          else if Node.Text = '|' then Op := OP_OR_INT
          else if Node.Text = '^' then Op := OP_XOR_INT
          else if Node.Text = '<<' then Op := OP_SHL_INT
          else if Node.Text = '>>' then Op := OP_SHR_INT;
          if Op <> 0 then
          begin
            Result := AllocWords(1);
            FCode.I23x(Op, Result, Scratch(L, 0), Scratch(R, 1));
          end
          else
          begin
            AddError('operator not lowered yet: ' + Node.Text, Node);
            Result := AllocWords(1);
            LoadInt(Result, 0);
          end;
        end;
        end;
      end;
    ikCallExpr:
      begin Result := EmitCall(Node); end;
    ikCast:
      begin
        Result := EmitExpr(Node.Kid(0));
        if Node.Desc = 'D' then
          Result := ToDouble(Result, Node.Kid(0).Desc)
        else if (Node.Kid(0).Desc = 'D') and ((Node.Desc = 'I') or (Node.Desc = 'Z') or (Node.Desc = 'C') or
                (Node.Desc = 'B') or (Node.Desc = 'S') or (Node.Desc = '')) then
        begin
          { double-to-int is 12x: both the wide source pair (v0/v1) and the int destination (v4) must be v0..v15 }
          L := Result;
          if L <> 0 then begin MoveTyped(0, L, 'D'); L := 0; end;
          FCode.I12x(OP_DOUBLE_TO_INT, 4, L);
          Result := AllocWords(1);
          MoveTyped(Result, 4, 'I');
        end;
        { other casts need no instruction: I/Z/C/B/S share the int representation }
      end;
    ikThis:
      begin
        Result := AllocWords(1);
        S := Node.Sym;
        if (S <> nil) and (S.Reg >= 0) then MoveTyped(Result, S.Reg, S.Desc)
        else MoveTyped(Result, ArgBase, 'Ljava/lang/Object;');
      end;
    ikField:
      begin
        { obj.field: the object's register, then IGET according to the field's type }
        L := EmitExpr(Node.Kid(0));
        S := Node.Sym;
        if S = nil then
        begin
          AddError('unknown field: ' + Node.Text, Node);
          Result := AllocWords(1);
          LoadInt(Result, 0);
        end
        else if SdIsWide(S.Desc) then
        begin
          { a wide field is two registers; IGET_WIDE's target must leave room for the high half (A <= 14) }
          Result := AllocWords(2);
          if Result <= 14 then FCode.I22c(OP_IGET_WIDE, Result, ScratchT(L, 0, Node.Kid(0).Desc), drField, S.FieldRef)
          else begin FCode.I22c(OP_IGET_WIDE, 8, ScratchT(L, 0, Node.Kid(0).Desc), drField, S.FieldRef); MoveTyped(Result, 8, S.Desc); end;
        end
        else
        begin
          Result := AllocWords(1);
          { IGET's register fields are 4-bit (v0..v15): read into a low temp when the result is a high register, then
            move it out; the object goes into the other low scratch slot }
          if Result < 16 then X := Result else X := 2;
          if SdIsRef(S.Desc) then FCode.I22c(OP_IGET_OBJECT, X, ScratchT(L, 0, Node.Kid(0).Desc), drField, S.FieldRef)
          else FCode.I22c(OP_IGET, X, ScratchT(L, 0, Node.Kid(0).Desc), drField, S.FieldRef);
          if Result >= 16 then MoveTyped(Result, X, S.Desc);
        end;
      end;
    ikNew:
      begin
        Result := AllocWords(1);
        FCode.I21c(OP_NEW_INSTANCE, Result, drType, Node.Desc);
        { call the constructor: NewInstance leaves the uninitialised object in Result }
        if Node.Sym = nil then
          AddError('new of an unknown class: ' + Node.Text, Node)
        else
        begin
          Regs := nil;
          SetLength(Regs, 1);
          Regs[0] := Result;
          Proto := '(';
          for I := 0 to Node.Count - 1 do
          begin
            R := EmitExpr(Node.Kid(I));
            SetLength(Regs, Length(Regs) + 1);
            Regs[High(Regs)] := R;
            if SdIsWide(Node.Kid(I).Desc) then
            begin
              SetLength(Regs, Length(Regs) + 1);
              Regs[High(Regs)] := R + 1;
            end;
            Proto := Proto + Node.Kid(I).Desc;
          end;
          Proto := Proto + ')V';
          if Node.Sym.Kind = skMethod then
          begin
            { a Pascal class: <init>()V allocates, then the named Create constructor (SdCppSem resolved it) sets it up }
            FCode.Invoke(OP_INVOKE_DIRECT, Node.Desc + '-><init>()V', [Result]);
            FCode.Invoke(OP_INVOKE_VIRTUAL, Node.Sym.MethodRef, Regs);
          end
          else
            { a Java class (or a C++ class): its <init> takes the arguments }
            FCode.Invoke(OP_INVOKE_DIRECT, Node.Desc + '-><init>' + Proto, Regs);
        end;
      end;
    ikArrayLen:
      begin
        L := EmitExpr(Node.Kid(0));
        FCode.I12x(OP_ARRAY_LENGTH, 0, ScratchT(L, 0, Node.Kid(0).Desc));
        Result := AllocWords(1);
        MoveTyped(Result, 0, 'I');
      end;
    ikIndex:
      begin
        Result := AllocWords(1);
        L := EmitExpr(Node.Kid(0));
        R := EmitExpr(Node.Kid(1));
        FCode.I23x(ArrayElemOp(Node.Desc, OP_AGET), Result, ScratchT(L, 0, Node.Kid(0).Desc), Scratch(R, 1));
      end;
    ikDelete:
      begin
        { delete is a no-op: the GC reclaims the object }
        EmitExpr(Node.Kid(0));
        Result := AllocWords(1);
        LoadInt(Result, 0);
      end;
    ikMethodPtr:
      begin
        { a method pointer: a TMethod of the receiver (child 0, the form) and the method (Sym) - Data, Cls, Name, Count }
        Result := AllocWords(1);
        L := EmitExpr(Node.Kid(0));                       { the receiver (this) }
        FCode.I21c(OP_NEW_INSTANCE, Result, drType, 'Lsystem/TMethod;');
        FCode.Invoke(OP_INVOKE_DIRECT, 'Lsystem/TMethod;-><init>()V', [Result]);
        FCode.I22c(OP_IPUT_OBJECT, ScratchT(L, 1, 'Ljava/lang/Object;'), ScratchT(Result, 0, 'Ljava/lang/Object;'),
          drField, 'Lsystem/TMethod;->Data:Ljava/lang/Object;');
        X := AllocWords(1);
        FCode.I21c(OP_CONST_CLASS, X, drType, Node.Sym.Owner);
        FCode.I22c(OP_IPUT_OBJECT, ScratchT(X, 1, 'Ljava/lang/Class;'), ScratchT(Result, 0, 'Ljava/lang/Object;'),
          drField, 'Lsystem/TMethod;->Cls:Ljava/lang/Class;');
        FCode.I21c(OP_CONST_STRING, X, drString, Node.Sym.JvmName);
        FCode.I22c(OP_IPUT_OBJECT, ScratchT(X, 1, 'Ljava/lang/String;'), ScratchT(Result, 0, 'Ljava/lang/Object;'),
          drField, 'Lsystem/TMethod;->Name:Ljava/lang/String;');
        LoadInt(X, CountProtoParams(Node.Sym.Proto));
        FCode.I22c(OP_IPUT, Scratch(X, 1), ScratchT(Result, 0, 'Ljava/lang/Object;'),
          drField, 'Lsystem/TMethod;->Count:I');
      end;
  else
    AddError('expression not lowered yet', Node);
    Result := AllocWords(1);
    LoadInt(Result, 0);
  end;
end;

procedure TDroidMethodGen.EmitReturn(Node: TSdIrNode);
var R: Integer;
begin
  if (Node.Count = 0) or (FReturnDesc = 'V') then
    FCode.I10x(OP_RETURN_VOID)
  else
  begin
    R := EmitExpr(Node.Kid(0));
    if FReturnDesc = 'D' then
    begin
      if Node.Kid(0).Desc <> 'D' then R := ToDouble(R, Node.Kid(0).Desc);
      if R <> 0 then begin MoveTyped(0, R, 'D'); R := 0; end;
      FCode.I11x(OP_RETURN_WIDE, R);
    end
    else if SdIsRef(FReturnDesc) then
    begin
      if R <> 0 then begin MoveTyped(0, R, 'Ljava/lang/Object;'); R := 0; end;
      FCode.I11x(OP_RETURN_OBJECT, R);
    end
    else if SdIsWide(FReturnDesc) then
    begin
      if R <> 0 then begin MoveTyped(0, R, 'J'); R := 0; end;
      FCode.I11x(OP_RETURN_WIDE, R);
    end
    else
      FCode.I11x(OP_RETURN, Scratch(R, 0));
  end;
end;

procedure TDroidMethodGen.EmitBlock(Node: TSdIrNode);
var I: Integer;
begin
  for I := 0 to Node.Count - 1 do
    EmitStmt(Node.Kid(I));
end;

procedure TDroidMethodGen.EmitStmt(Node: TSdIrNode);
var
  Mark, L, R, X: Integer;
  Arr, Len, NewArr, OldLen, MinLen: Integer;
  S: TSdSym;
  LElse, LEnd, LLoop, LCont, LBreak, LSkip: TDexLabel;
begin
  if Node = nil then Exit;
  Mark := FNextReg;
  { the DEX line table: point the code about to be emitted at this statement's source line }
  if Node.Line > 0 then FCode.Line(Node.Line);
  case Node.Kind of
    ikBlock: EmitBlock(Node);
    ikLocal:
      begin
        S := Node.Sym;
        if S <> nil then
        begin
          if SdIsWide(S.Desc) then S.Reg := AllocWords(2) else S.Reg := AllocWords(1);
          if Node.Count > 0 then
          begin
            X := EmitExpr(Node.Kid(0));
            if (S.Desc = 'D') and (Node.Kid(0).Desc <> 'D') then
              X := ToDouble(X, Node.Kid(0).Desc);
            MoveTyped(S.Reg, X, S.Desc);
          end
          else if S.Desc = 'D' then
            FCode.I51l(OP_CONST_WIDE, S.Reg, 0)
          else
            LoadInt(S.Reg, 0);
          { the local variable table: name and type from this point on, so a debugger shows the local by name }
          if (S.Name <> '') and (S.Desc <> '') then FCode.StartLocal(S.Reg, S.Name, S.Desc);
        end;
      end;
    ikAssign:
      begin
        if (Node.Text = '=') then
        begin
          if (Node.Kid(0) <> nil) and (Node.Kid(0).Kind = ikIndex) then
          begin
            { arr[i] = value: APUT, the opcode of the element's type }
            X := EmitExpr(Node.Kid(0).Kid(0));      { the array }
            R := EmitExpr(Node.Kid(0).Kid(1));      { the index }
            L := EmitExpr(Node.Kid(1));             { the value }
            FCode.I23x(ArrayElemOp(Node.Kid(0).Desc, OP_APUT), ScratchT(L, 2, Node.Kid(1).Desc),
              ScratchT(X, 0, Node.Kid(0).Kid(0).Desc), Scratch(R, 1));
          end
          else if (Node.Kid(0) <> nil) and (Node.Kid(0).Kind = ikField) then
          begin
            { obj.field = value: IPUT }
            S := Node.Kid(0).Sym;
            X := EmitExpr(Node.Kid(0).Kid(0));     { the object }
            R := EmitExpr(Node.Kid(1));            { the value }
            if S = nil then AddError('unknown field on the left of =', Node)
            else if SdIsRef(S.Desc) then FCode.I22c(OP_IPUT_OBJECT, ScratchT(R, 1, Node.Kid(1).Desc),
              ScratchT(X, 0, Node.Kid(0).Kid(0).Desc), drField, S.FieldRef)
            else if SdIsWide(S.Desc) then FCode.I22c(OP_IPUT_WIDE, ScratchT(R, 1, S.Desc),
              ScratchT(X, 0, Node.Kid(0).Kid(0).Desc), drField, S.FieldRef)
            else FCode.I22c(OP_IPUT, Scratch(R, 1), ScratchT(X, 0, Node.Kid(0).Kid(0).Desc), drField, S.FieldRef);
          end
          else
          begin
            S := nil;
            if Node.Kid(0) <> nil then S := Node.Kid(0).Sym;
            X := EmitExpr(Node.Kid(1));
            if (S <> nil) and (S.Reg >= 0) then MoveTyped(S.Reg, X, S.Desc)
            else if (S <> nil) and (S.Kind = skStaticField) then
            begin
              if SdIsRef(S.Desc) then FCode.I21c(OP_SPUT_OBJECT, ScratchT(X, 0, Node.Kid(1).Desc), drField, S.FieldRef)
              else if SdIsWide(S.Desc) then FCode.I21c(OP_SPUT_WIDE, ScratchT(X, 0, S.Desc), drField, S.FieldRef)
              else FCode.I21c(OP_SPUT, Scratch(X, 0), drField, S.FieldRef);
            end;
          end;
        end
        else
        begin
          { a compound assignment x op= y (a local only, for now) }
          S := nil;
          if Node.Kid(0) <> nil then S := Node.Kid(0).Sym;
          if (S <> nil) and (S.Reg >= 0) then
          begin
            R := EmitExpr(Node.Kid(1));
            if Node.Text = '+=' then FCode.I23x(OP_ADD_INT, S.Reg, Scratch(S.Reg, 0), Scratch(R, 1))
            else if Node.Text = '-=' then FCode.I23x(OP_SUB_INT, S.Reg, Scratch(S.Reg, 0), Scratch(R, 1))
            else if Node.Text = '*=' then FCode.I23x(OP_MUL_INT, S.Reg, Scratch(S.Reg, 0), Scratch(R, 1))
            else AddError('compound assignment not lowered yet: ' + Node.Text, Node);
          end
          else
            AddError('compound assignment target not supported yet', Node);
        end;
      end;
    ikExprStmt: EmitExpr(Node.Kid(0));
    ikReturn: EmitReturn(Node);
    ikIf:
      begin
        LElse := FCode.NewLabel;
        LEnd := FCode.NewLabel;
        X := EmitExpr(Node.Kid(0));
        FCode.I21t(OP_IF_EQZ, Scratch(X, 0), LElse);
        EmitStmt(Node.Kid(1));
        if Node.Count > 2 then
        begin
          FCode.Goto_(LEnd);
          FCode.Mark(LElse);
          EmitStmt(Node.Kid(2));
          FCode.Mark(LEnd);
        end
        else
          FCode.Mark(LElse);
      end;
    ikWhile:
      begin
        LLoop := FCode.NewLabel;
        LEnd := FCode.NewLabel;
        FCode.Mark(LLoop);
        X := EmitExpr(Node.Kid(0));
        FCode.I21t(OP_IF_EQZ, Scratch(X, 0), LEnd);
        FBreak.Add(Pointer(LEnd));
        FContinue.Add(Pointer(LLoop));
        EmitStmt(Node.Kid(1));
        FBreak.Delete(FBreak.Count - 1);
        FContinue.Delete(FContinue.Count - 1);
        FCode.Goto_(LLoop);
        FCode.Mark(LEnd);
      end;
    ikDo:
      begin
        LLoop := FCode.NewLabel;
        LCont := FCode.NewLabel;
        LEnd := FCode.NewLabel;
        FCode.Mark(LLoop);
        FBreak.Add(Pointer(LEnd));
        FContinue.Add(Pointer(LCont));
        EmitStmt(Node.Kid(0));
        FBreak.Delete(FBreak.Count - 1);
        FContinue.Delete(FContinue.Count - 1);
        FCode.Mark(LCont);
        X := EmitExpr(Node.Kid(1));
        FCode.I21t(OP_IF_NEZ, Scratch(X, 0), LLoop);
        FCode.Mark(LEnd);
      end;
    ikBreak:
      if FBreak.Count > 0 then FCode.Goto_(TDexLabel(FBreak.Last));
    ikContinue:
      if FContinue.Count > 0 then FCode.Goto_(TDexLabel(FContinue.Last));
    ikTry: EmitTry(Node);
    ikThrow:
      begin
        if Node.Count > 0 then
        begin
          X := EmitExpr(Node.Kid(0));
          FCode.I11x(OP_THROW, ScratchT(X, 0, Node.Kid(0).Desc));
        end
        else
          AddError('a bare throw is not lowered yet', Node);
      end;
    ikResize:
      begin
        { a.Length = n: a new array of n, the old elements copied (up to n) - the lvalue takes the new array }
        Arr := EmitExpr(Node.Kid(0));
        Len := EmitExpr(Node.Kid(1));
        NewArr := AllocWords(1);
        { NEW_ARRAY's destination is a 4-bit register: make the array in v0 and move it out }
        FCode.I22c(OP_NEW_ARRAY, 0, ScratchT(Len, 1, 'I'), drType, Node.Desc);
        MoveTyped(NewArr, 0, Node.Desc);
        LSkip := FCode.NewLabel;
        OldLen := AllocWords(1);
        R := AllocWords(1);
        X := AllocWords(1);
        { a null array (a fresh DynamicArray<T>) is just made }
        FCode.I21t(OP_IF_EQZ, ScratchT(Arr, 1, Node.Desc), LSkip);
        FCode.I12x(OP_ARRAY_LENGTH, 0, ScratchT(Arr, 2, Node.Desc));
        MoveTyped(OldLen, 0, 'I');
        FCode.Invoke(OP_INVOKE_STATIC, 'Ljava/lang/Math;->min(II)I',
          [ScratchT(OldLen, 0, 'I'), ScratchT(Len, 1, 'I')]);
        FCode.I11x(OP_MOVE_RESULT, R);
        LoadInt(X, 0);
        FCode.Invoke(OP_INVOKE_STATIC,
          'Ljava/lang/System;->arraycopy(Ljava/lang/Object;ILjava/lang/Object;II)V',
          [ScratchT(Arr, 0, Node.Desc), ScratchT(X, 1, 'I'), ScratchT(NewArr, 2, Node.Desc),
           ScratchT(X, 1, 'I'), ScratchT(R, 3, 'I')]);
        FCode.Mark(LSkip);
        if (Node.Kid(0).Kind = ikIdent) and (Node.Kid(0).Sym <> nil) and (Node.Kid(0).Sym.Reg >= 0) then
          MoveTyped(Node.Kid(0).Sym.Reg, NewArr, Node.Desc)
        else if (Node.Kid(0).Kind = ikField) and (Node.Kid(0).Sym <> nil) then
          FCode.I22c(OP_IPUT_OBJECT, ScratchT(NewArr, 1, Node.Desc), ScratchT(Arr, 0, Node.Desc),
            drField, Node.Kid(0).Sym.FieldRef)
        else
          AddError('a dynamic array resized that is not a variable', Node);
      end;
  else
    AddError('statement not lowered yet', Node);
  end;
end;

procedure TDroidMethodGen.Finish;
begin
  { the arguments were numbered from ArgBase while the frame grew; now that the highest scratch register is known,
    put them on top of the frame (they are the frame's last registers in Dalvik) by mapping ArgBase+k -> FMaxReg+k }
  FCode.Registers := FMaxReg + FParamWords;
  if FParamWords > 0 then
    FCode.RemapRegisters(ArgBase, FMaxReg - ArgBase);
end;

{ collects the class descriptor of every value a 'throw' raises, so those user classes can extend Throwable }
procedure CollectThrownDescs(Node: TSdIrNode; List: TStringList);
var
  I: Integer;
begin
  if Node = nil then Exit;
  if (Node.Kind = ikThrow) and (Node.Count > 0) then
    if (Node.Kid(0).Desc <> '') and (List.IndexOf(Node.Kid(0).Desc) < 0) then
      List.Add(Node.Kid(0).Desc);
  for I := 0 to Node.Count - 1 do
    CollectThrownDescs(Node.Kid(I), List);
end;

{ SdDroidEmitDex }

procedure SdDroidEmitInto(DexFile: TDexFile; Prog: TSdIrProgram; out GenErrors: TStrings;
  const PackageName: string);
var
  Cls, Owner: TDexClass;
  C: TSdCppClass;
  Field: TSdSym;
  Method: TSdIrMethod;
  Code: TDexCode;
  G: TDroidMethodGen;
  I, J, R: Integer;
  UnitDesc, BaseDesc, ThisReg: string;
  Thrown: TStringList;
  BaseRegs: array of Integer;
  BaseCtor: TSdSym;
  SrcFile: string;
  PSym: TSdSym;
  IsAbs: Boolean;
begin
  GenErrors := TStringList.Create;
  if Prog = nil then Exit;
  SrcFile := ExtractFileName(Prog.Sem.SourceFile);
  begin
    UnitDesc := Prog.Sem.UnitClassDesc;
    { a class raised with 'throw' must be a java.lang.Throwable to pass the Dalvik verifier: give such a class (with no
      explicit base) Throwable as its base }
    Thrown := TStringList.Create;
    try
      for I := 0 to Prog.Methods.Count - 1 do
        if TSdIrMethod(Prog.Methods[I]).Body <> nil then
          CollectThrownDescs(TSdIrMethod(Prog.Methods[I]).Body, Thrown);
      for I := 0 to Thrown.Count - 1 do
      begin
        C := Prog.Sem.FindClassByDesc(Thrown[I]);
        if (C <> nil) and ((C.BaseDesc = '') or (C.BaseDesc = 'Ljava/lang/Object;')) then
          C.BaseDesc := 'Ljava/lang/Throwable;';
      end;
    finally
      Thrown.Free;
    end;
    { the program class (the unit's free functions and globals live here) }
    Cls := DexFile.AddClass(UnitDesc, 'Ljava/lang/Object;', ACC_PUBLIC);
    Cls.SourceFile := SrcFile;
    for I := 0 to Prog.Sem.Globals.Count - 1 do
    begin
      Field := TSdSym(Prog.Sem.Globals[I]);
      Cls.AddField(Field.JvmName, Field.Desc, ACC_PUBLIC or ACC_STATIC);
    end;
    { every user class, with its fields }
    for I := 0 to Prog.Sem.Classes.Count - 1 do
    begin
      C := TSdCppClass(Prog.Sem.Classes[I]);
      { a class with a pure-virtual member is abstract (cannot be instantiated) }
      IsAbs := False;
      for J := 0 to C.Methods.Count - 1 do
        if TSdSym(C.Methods[J]).IsAbstract then begin IsAbs := True; Break; end;
      if IsAbs then
        Cls := DexFile.AddClass(C.Sym.Desc, C.BaseDesc, ACC_PUBLIC or ACC_ABSTRACT)
      else
        Cls := DexFile.AddClass(C.Sym.Desc, C.BaseDesc, ACC_PUBLIC);
      Cls.SourceFile := SrcFile;
      for J := 0 to C.Fields.Count - 1 do
      begin
        Field := TSdSym(C.Fields[J]);
        Cls.AddField(Field.JvmName, Field.Desc, ACC_PUBLIC);
      end;
    end;
    { the methods, into their owner class }
    for I := 0 to Prog.Methods.Count - 1 do
    begin
      Method := TSdIrMethod(Prog.Methods[I]);
      if Method.Sym = nil then Continue;
      Owner := DexFile.FindClass(Method.Sym.Owner);
      if Owner = nil then Owner := DexFile.FindClass(UnitDesc);
      { a pure-virtual member: declare it abstract (no code body) }
      if Method.Sym.IsAbstract then
      begin
        if Method.Sym.IsStatic then
          Owner.AddMethod(Method.Sym.JvmName, Method.Sym.Proto, ACC_PUBLIC or ACC_STATIC or ACC_ABSTRACT)
        else
          Owner.AddMethod(Method.Sym.JvmName, Method.Sym.Proto, ACC_PUBLIC or ACC_ABSTRACT);
        Continue;
      end;
      if Method.Sym.IsStatic then
        Code := Owner.AddMethod(Method.Sym.JvmName, Method.Sym.Proto, ACC_PUBLIC or ACC_STATIC).Code
      else
        Code := Owner.AddMethod(Method.Sym.JvmName, Method.Sym.Proto, ACC_PUBLIC).Code;
      G := TDroidMethodGen.Create(Code, Method.Sym);
      try
        for J := 0 to Method.Params.Count - 1 do
          G.AddParam(TSdSym(Method.Params[J]));
        { the parameters' debug info: the declared parameters go in the DEX parameter-name list (a debugger shows them
          by name); the implicit 'this' of an instance method is not a declared parameter, so it gets a named local }
        for J := 0 to Method.Params.Count - 1 do
        begin
          PSym := TSdSym(Method.Params[J]);
          if PSym.Name = '' then Continue;
          if SameText(PSym.Name, 'this') then
          begin
            if PSym.Desc <> '' then G.FCode.StartLocal(PSym.Reg, PSym.Name, PSym.Desc);
          end
          else
            G.FCode.ParamNames.Add(PSym.Name);
        end;
        { a constructor first initialises its base, the Pascal way. Always: the base's allocator <init>()V on 'this'. Then,
          when the C++ constructor's own parameters mirror a Create of the base (a form's TForm, a control's TButton),
          that Create runs too - it is the base's real initialisation (and _DfmLoad). A base without a matching Create (a
          plain TObject descendant with its own ctor parameters) gets only the allocator. The constructor's arguments are
          not forwarded to an unmatched base constructor (a base-class initializer list is out of this first subset). }
        if Method.Sym.JvmName = '<init>' then
        begin
          BaseDesc := 'Ljava/lang/Object;';
          if Prog.Sem.FindClassByDesc(Method.Sym.Owner) <> nil then
            BaseDesc := Prog.Sem.FindClassByDesc(Method.Sym.Owner).BaseDesc;
          ThisReg := 'Ljava/lang/Object;';
          BaseCtor := nil;
          if (BaseDesc <> '') and (BaseDesc <> 'Ljava/lang/Object;') and (Method.Params.Count > 1) then
            BaseCtor := Prog.Sem.FindExternalMethod(BaseDesc, 'Create', Method.Params.Count - 1);
          BaseRegs := nil;
          for J := 0 to Method.Params.Count - 1 do
          begin
            R := TSdSym(Method.Params[J]).Reg;
            SetLength(BaseRegs, Length(BaseRegs) + 1);
            BaseRegs[High(BaseRegs)] := R;
            if SdIsWide(TSdSym(Method.Params[J]).Desc) then
            begin
              SetLength(BaseRegs, Length(BaseRegs) + 1);
              BaseRegs[High(BaseRegs)] := R + 1;
            end;
          end;
          if BaseCtor <> nil then
          begin
            G.FCode.Invoke(OP_INVOKE_DIRECT, BaseDesc + '-><init>()V', [ArgBase]);
            G.FCode.Invoke(OP_INVOKE_VIRTUAL, BaseCtor.MethodRef, BaseRegs);
          end
          else
            { no matching Create: just the base allocator (a class extending Object needs it too) }
            G.FCode.Invoke(OP_INVOKE_DIRECT, BaseDesc + '-><init>()V', [ArgBase]);
        end;
        G.EmitBlock(Method.Body);
        if Method.Sym.Desc = 'V' then
          G.FCode.I10x(OP_RETURN_VOID);
        G.Finish;
        for J := 0 to G.Errors.Count - 1 do
          GenErrors.Add(G.Errors[J]);
      finally
        G.Free;
      end;
      if ThisReg = '' then ; { referenced to avoid an unused hint }
    end;
    { the Activity: <package>.Main extends android.app.Activity; onCreate calls the program's main() and shows its
      int result in a TextView. It is self-contained (java.lang and Android framework only) - the C++ program's DEX
      holds no Pascal runtime, so the Activity cannot call System._SetActivity. }
    if PackageName <> '' then
    begin
      ThisReg := 'L' + StringReplace(PackageName, '.', '/', [rfReplaceAll]) + '/Main;';
      Cls := DexFile.AddClass(ThisReg, 'Landroid/app/Activity;', ACC_PUBLIC);
      { <init>(): Activity() }
      Code := Cls.AddMethod('<init>', '()V', ACC_PUBLIC or ACC_CONSTRUCTOR).Code;
      Code.Registers := 1;
      Code.Invoke(OP_INVOKE_DIRECT, 'Landroid/app/Activity;-><init>()V', [0]);
      Code.I10x(OP_RETURN_VOID);
      { onCreate(Bundle): Activity.onCreate(b); r = Program.main(); show it. In Dalvik the arguments are the frame's
        last registers, so 'this' is v6 and the bundle v7; v0..v5 are scratch. }
      Code := Cls.AddMethod('onCreate', '(Landroid/os/Bundle;)V', ACC_PUBLIC).Code;
      Code.Registers := 8;    { this v6, bundle v7; r v0, str v1, tv v2, flag v3 }
      Code.Invoke(OP_INVOKE_SUPER, 'Landroid/app/Activity;->onCreate(Landroid/os/Bundle;)V', [6, 7]);
      Code.Invoke(OP_INVOKE_STATIC, UnitDesc + '->main()I', []);
      Code.I11x(OP_MOVE_RESULT, 0);
      Code.Invoke(OP_INVOKE_STATIC, 'Ljava/lang/String;->valueOf(I)Ljava/lang/String;', [0]);
      Code.I11x(OP_MOVE_RESULT_OBJECT, 1);
      Code.I21c(OP_NEW_INSTANCE, 2, drType, 'Landroid/widget/TextView;');
      Code.Invoke(OP_INVOKE_DIRECT, 'Landroid/widget/TextView;-><init>(Landroid/content/Context;)V', [2, 6]);
      Code.Invoke(OP_INVOKE_VIRTUAL, 'Landroid/widget/TextView;->setText(Ljava/lang/CharSequence;)V', [2, 1]);
      Code.I11n(OP_CONST_4, 3, 1);
      Code.Invoke(OP_INVOKE_VIRTUAL, 'Landroid/widget/TextView;->setTextIsSelectable(Z)V', [2, 3]);
      Code.Invoke(OP_INVOKE_VIRTUAL, 'Landroid/app/Activity;->setContentView(Landroid/view/View;)V', [6, 2]);
      Code.I10x(OP_RETURN_VOID);
    end;
  end;
end;

function SdDroidEmitDex(Prog: TSdIrProgram; out Dex: string; out DexSize: Integer; out GenErrors: TStrings;
  const PackageName: string): Boolean;
var
  DexFile: TDexFile;
begin
  Dex := '';
  DexSize := 0;
  DexFile := TDexFile.Create;
  try
    SdDroidEmitInto(DexFile, Prog, GenErrors, PackageName);
    if GenErrors.Count = 0 then
    begin
      Dex := DexFile.Build;
      DexSize := Length(Dex);
    end;
    Result := (GenErrors.Count = 0) and (DexSize > 0);
  finally
    DexFile.Free;
  end;
end;

end.
