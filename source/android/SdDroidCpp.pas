unit SdDroidCpp;
{ C++ front end for Android programs, F3: the driver and the AST -> SdDroidIr lowering. It runs SdCppPrep2,
  SdCppLex2, SdCppParse and SdCppSem over a translation unit, then lowers each function (and method) body to the
  typed IR that SdDroidGen turns into Dalvik.

  This increment lowers the core subset: free functions with int/char/bool/double parameters and local variables,
  arithmetic / comparison / logical / unary expressions, calls to free functions, return, if/else, while, do,
  break, continue and expression statements. Class fields, new/delete, strings and try/throw follow in the next
  increment; a construct outside the subset is reported, never a crash.

  SdCppLowerToIr is the whole pipeline; SdIrDump prints a lowered body so a test can check the IR without a
  device or a DEX emitter. }

interface

uses
  SysUtils, Classes, SdCppLex2, SdCppPrep2, SdCppParse, SdCppSem, SdDroidIr, SdDroidGen, SdApk;

type
  TSdCppCompile = class
  private
    FSem: TSdCppSem;
    FProg: TSdIrProgram;
    FErrors: TStrings;
    FRoot: TSdAstNode;
    FScope: TList;             // TSdSym locals/params of the function being lowered
    FRaII: TList;              // TSdSym of the RAII locals (by-value class objects with a destructor) live now
    FRetN: Integer;            // a counter for the temps that hold return values across destructions
    FCurMethod: TSdIrMethod;
    FCurOwner: string;         // the descriptor of the class being lowered ('' at file scope)
    procedure LowerUnit;
    procedure LowerFunction(Node: TSdAstNode; Owner: string);
    function LowerParams(FuncNode: TSdAstNode): string;   // returns the proto's parameter part, '(' .. ')'
    function LowerStmt(Node: TSdAstNode): TSdIrNode;
    function LowerBlock(Node: TSdAstNode): TSdIrNode;
    function LowerExpr(Node: TSdAstNode): TSdIrNode;
    function MakeDtorCall(Local: TSdSym): TSdIrNode;   // 'Local.$dtor()' as a statement
    function LowerMethodPtr(const Name: string): TSdIrNode;   // a member function of the form as a TMethod, or nil
    function LowerCreateForm(Node: TSdAstNode): TSdIrNode;   // Application->CreateForm(__classid(T), &Y) as the main form
    function FindScope(const Name: string): TSdSym;
    procedure DeclareLocal(Sym: TSdSym);
    function StripMember(const Text: string): string;
    function TypeDesc(const Specs: string): string;
    function IsByValueClass(const Specs: string): Boolean;   // Specs names a program class with no * or & (a copy)
    { a struct or union: its values are copied - on a declaration, an assignment, a by-value parameter and a return }
    function IsValueDesc(const Desc: string): Boolean;
    function IsValueSpecs(const Specs: string): Boolean;
    { the field of the class Desc or of one of its program bases, nil when there is none }
    function FindClassField(const Desc, Name: string): TSdSym;
    { 'Sym' or 'Sym.F1.F2...' as a fresh IR access (a new tree each call) }
    function MakeSymPath(Sym: TSdSym; Path: TList; Line, Col: Integer): TSdIrNode;
    { the value of an IR access that is a symbol or a field path: its symbol and path; False for anything else }
    function IrSymPath(Node: TSdIrNode; out Sym: TSdSym; out Path: TList): Boolean;
    procedure AddCopyPath(Out: TSdIrNode; DestSym, SrcSym: TSdSym; DestPath, SrcPath: TList;
      Cls: TSdCppClass; Line, Col: Integer);
    { the class's struct/union fields made ('this.f = new F'), at the start of its constructors }
    procedure AddFieldInits(Cls: TSdCppClass; ThisSym: TSdSym; Out: TSdIrNode);
    { a constructor for every class that declares none: the JVM needs one, and a struct/union field is made there }
    procedure SynthesizeCtors;
    { a struct/union parameter by value is a copy: the copied object is made at the function's entry }
    procedure AddParamCopies(Out: TSdIrNode);
    function BinNode(const Op: string; A, B: TSdIrNode; const Desc: string): TSdIrNode;
    function UnNode(const Op: string; A: TSdIrNode; const Desc: string): TSdIrNode;
    function IntNode(Value: Integer): TSdIrNode;
    function SetOp(Node: TSdAstNode; Left, Right: TSdIrNode): TSdIrNode;
    procedure Error(const Msg: string; Node: TSdAstNode);
  public
    constructor Create(Root: TSdAstNode; Sem: TSdCppSem);
    destructor Destroy; override;
    function Lower: TSdIrProgram;    // owns the result
    property Errors: TStrings read FErrors;
  end;

{ the whole pipeline: source -> lowered IR. False on a front-end error (Errors says why). }
function SdCppLowerToIr(const Source, FileName, UnitName: string;
  out Prog: TSdIrProgram; out Errors: TStrings): Boolean;

{ as SdCppLowerToIr, but first importing the RTL: ExtClasses items are 'Name=Descriptor' (so a C++ class may extend
  one), ExtFuncs items are 'Name=Owner|JvmName|Proto|RetDesc' (free routines in the shared DEX the C++ code may call),
  ExtModel items are TDroidCompiler.DumpModel lines (imported classes and their methods, so C++ can new an RTL class and
  call its methods). Any may be nil. }
function SdCppLowerToIrExt(const Source, FileName, UnitName: string; ExtClasses, ExtFuncs, ExtModel: TStrings;
  out Prog: TSdIrProgram; out Errors: TStrings): Boolean;

{ the whole C++ -> .apk pipeline: source -> IR -> DEX (with an Activity <package>.Main) -> a signed .apk. False on a
  front-end or codegen error. DebugKey is the file of D6 Studio's debug key (made when missing) that signs it. }
function SdCppBuildApk(const Source, FileName, UnitName, PackageName, OutApk, DebugKey: string;
  out Errors: TStrings): Boolean;

{ a readable dump of an IR node tree, for tests and diagnostics }
function SdIrDump(Node: TSdIrNode; Level: Integer): string;

implementation

function SdIrKindName(K: TSdIrKind): string;
const
  Names: array[TSdIrKind] of string = (
    'Block','VarDecl','Local','Assign','Call','If','While','Do','Repeat','For','Case','Switch',
    'Try','Raise','Return','Break','Continue','Goto','Label','ExprStmt','Throw',
    'Ident','Field','Index','Deref','Addr','Int','Long','Float','Double',
    'Str','Null','Bool','Bin','Un','Cast','New','Delete','CallExpr','This','NewArray',
    'ArrayLen','Resize','MethodPtr');
begin
  Result := Names[K];
end;

function SdIrDump(Node: TSdIrNode; Level: Integer): string;
var
  I: Integer;
  Pad, Head: string;
begin
  Result := '';
  if Node = nil then Exit;
  Pad := StringOfChar(' ', Level * 2);
  Head := SdIrKindName(Node.Kind);
  if Node.Text <> '' then Head := Head + '(' + Node.Text + ')';
  if Node.Desc <> '' then Head := Head + ':' + Node.Desc;
  if (Node.Kind = ikConstInt) or (Node.Kind = ikBool) then Head := Head + '=' + IntToStr(Node.IntValue);
  if Node.Kind = ikConstStr then Head := Head + '="' + Node.StrValue + '"';
  Result := Pad + Head + #13#10;
  for I := 0 to Node.Count - 1 do
    Result := Result + SdIrDump(Node.Kid(I), Level + 1);
end;

{ TSdCppCompile }

constructor TSdCppCompile.Create(Root: TSdAstNode; Sem: TSdCppSem);
begin
  inherited Create;
  FRoot := Root;
  FSem := Sem;
  FErrors := TStringList.Create;
  FScope := TList.Create;
  FRaII := TList.Create;
end;

destructor TSdCppCompile.Destroy;
begin
  FRaII.Free;
  FScope.Free;
  FErrors.Free;
  inherited Destroy;
end;

procedure TSdCppCompile.Error(const Msg: string; Node: TSdAstNode);
var
  L, C: Integer;
begin
  if Node <> nil then begin L := Node.Line; C := Node.Col; end else begin L := 0; C := 0; end;
  FErrors.Add(Format('(%d,%d): %s', [L, C, Msg]));
end;

function TSdCppCompile.TypeDesc(const Specs: string): string;
begin
  Result := FSem.TypeDescOf(Specs);
end;

{ True when Specs names one of the program's classes with no pointer or reference - i.e. the value would be a copy of an
  object, which the classes (each a single object reference) cannot do. 'Foo', 'const Foo' -> True; 'Foo *', 'Foo &' ->
  False; 'int', 'TStrings' (an imported class) -> False. }
function TSdCppCompile.IsByValueClass(const Specs: string): Boolean;
var
  S, W: string;
  I: Integer;
begin
  Result := False;
  if (Pos('*', Specs) > 0) or (Pos('&', Specs) > 0) then Exit;
  S := Specs;
  for I := 1 to Length(S) do
    if not (S[I] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) then S[I] := ' ';
  { any word that is one of the program's class names makes this a by-value class type }
  W := '';
  for I := 1 to Length(S) + 1 do
    if (I <= Length(S)) and not (S[I] = ' ') then W := W + S[I]
    else
    begin
      if (W <> '') and not SameText(W, 'const') and not SameText(W, 'volatile') and not SameText(W, 'struct') and
         not SameText(W, 'class') and (FSem.FindClass(W) <> nil) then
      begin
        Result := True;
        Exit;
      end;
      W := '';
    end;
end;

{ the struct/union the descriptor names, or nil: a struct's and a union's values are copied, a class's are references }
function TSdCppCompile.IsValueDesc(const Desc: string): Boolean;
var
  C: TSdCppClass;
begin
  Result := False;
  if (Desc = '') or not SdIsRef(Desc) or (Desc[1] = '[') then Exit;
  C := FSem.FindClassByDesc(Desc);
  Result := (C <> nil) and C.IsValue;
end;

function TSdCppCompile.IsValueSpecs(const Specs: string): Boolean;
begin
  Result := IsValueDesc(TypeDesc(Specs));
end;

{ a field is the receiver's own - two classes may both have an 'x' - or a program base's }
function TSdCppCompile.FindClassField(const Desc, Name: string): TSdSym;
var
  C: TSdCppClass;
begin
  Result := nil;
  C := FSem.FindClassByDesc(Desc);
  while C <> nil do
  begin
    Result := C.FindField(Name);
    if Result <> nil then Exit;
    if (C.BaseDesc <> '') and (C.BaseDesc <> 'Ljava/lang/Object;') then
      C := FSem.FindClassByDesc(C.BaseDesc)
    else
      C := nil;
  end;
end;

{ 'Sym' or 'Sym.F1.F2' - a new tree every call, so a copy may name it once per field }
function TSdCppCompile.MakeSymPath(Sym: TSdSym; Path: TList; Line, Col: Integer): TSdIrNode;
var
  I: Integer;
  F: TSdSym;
  N: TSdIrNode;
begin
  Result := TSdIrNode.Create(ikIdent);
  Result.Line := Line; Result.Col := Col;
  Result.Sym := Sym; Result.Text := Sym.Name; Result.Desc := Sym.Desc;
  if Path = nil then Exit;
  for I := 0 to Path.Count - 1 do
  begin
    F := TSdSym(Path[I]);
    N := TSdIrNode.Create(ikField);
    N.Line := Line; N.Col := Col;
    N.Sym := F; N.Text := F.Name; N.Desc := F.Desc;
    N.AddNode(Result);
    Result := N;
  end;
end;

function TSdCppCompile.IrSymPath(Node: TSdIrNode; out Sym: TSdSym; out Path: TList): Boolean;
var
  P: TList;
  N: TSdIrNode;
begin
  Result := False;
  Sym := nil;
  Path := nil;
  if Node = nil then Exit;
  P := TList.Create;
  N := Node;
  while (N <> nil) and (N.Kind = ikField) do
  begin
    P.Insert(0, N.Sym);
    N := N.Kid(0);
  end;
  if (N <> nil) and (N.Kind = ikIdent) and (N.Sym <> nil) then
  begin
    Sym := N.Sym;
    if P.Count > 0 then Path := P else P.Free;
    Result := True;
  end
  else
    P.Free;
end;

{ the fields of Cls copied from Src into Dest (a struct/union's value): each field assigned, a struct/union field's own
  fields copied - so no object is shared between the two }
procedure TSdCppCompile.AddCopyPath(Out: TSdIrNode; DestSym, SrcSym: TSdSym; DestPath, SrcPath: TList;
  Cls: TSdCppClass; Line, Col: Integer);
var
  I: Integer;
  F: TSdSym;
  Sub: TSdCppClass;
  A: TSdIrNode;
begin
  for I := 0 to Cls.Fields.Count - 1 do
  begin
    F := TSdSym(Cls.Fields[I]);
    Sub := FSem.FindClassByDesc(F.Desc);
    if (Sub <> nil) and Sub.IsValue and not SameText(Sub.Sym.Desc, Cls.Sym.Desc) then
    begin
      DestPath.Add(F);
      SrcPath.Add(F);
      try
        AddCopyPath(Out, DestSym, SrcSym, DestPath, SrcPath, Sub, Line, Col);
      finally
        DestPath.Delete(DestPath.Count - 1);
        SrcPath.Delete(SrcPath.Count - 1);
      end;
    end
    else
    begin
      DestPath.Add(F);
      SrcPath.Add(F);
      try
        A := TSdIrNode.Create(ikAssign);
        A.Line := Line; A.Col := Col;
        A.Text := '=';
        A.AddNode(MakeSymPath(DestSym, DestPath, Line, Col));
        A.AddNode(MakeSymPath(SrcSym, SrcPath, Line, Col));
        Out.AddNode(A);
      finally
        DestPath.Delete(DestPath.Count - 1);
        SrcPath.Delete(SrcPath.Count - 1);
      end;
    end;
  end;
  { a struct with a base: the base's fields first }
  if (Cls.BaseDesc <> '') and (Cls.BaseDesc <> 'Ljava/lang/Object;') and (FSem.FindClassByDesc(Cls.BaseDesc) <> nil) and
     (FSem.FindClassByDesc(Cls.BaseDesc) <> Cls) then
    AddCopyPath(Out, DestSym, SrcSym, DestPath, SrcPath, FSem.FindClassByDesc(Cls.BaseDesc), Line, Col);
end;

{ a struct/union field of Cls is an object of its own: made when the class's constructor runs (this.f = new F) }
procedure TSdCppCompile.AddFieldInits(Cls: TSdCppClass; ThisSym: TSdSym; Out: TSdIrNode);
var
  I: Integer;
  F: TSdSym;
  Sub: TSdCppClass;
  Path: TList;
  A, N: TSdIrNode;
begin
  if (Cls = nil) or (ThisSym = nil) then Exit;
  for I := 0 to Cls.Fields.Count - 1 do
  begin
    F := TSdSym(Cls.Fields[I]);
    Sub := FSem.FindClassByDesc(F.Desc);
    if (Sub = nil) or not Sub.IsValue then Continue;
    Path := TList.Create;
    try
      Path.Add(F);
      A := TSdIrNode.Create(ikAssign);
      A.Line := 0; A.Col := 0;
      A.Text := '=';
      A.AddNode(MakeSymPath(ThisSym, Path, 0, 0));
      N := TSdIrNode.Create(ikNew);
      N.Text := Sub.Sym.Name;
      N.Desc := Sub.Sym.Desc;
      N.Sym := Sub.Sym;
      A.AddNode(N);
      Out.AddNode(A);
    finally
      Path.Free;
    end;
  end;
end;

{ the JVM wants a constructor: a class that declares none gets '<init>()V' - with its struct/union fields made - and
  the classes that declare one get those fields made at its start (LowerFunction) }
procedure TSdCppCompile.SynthesizeCtors;
var
  I: Integer;
  C: TSdCppClass;
  S: TSdSym;
  ThisSym: TSdSym;
  M: TSdIrMethod;
  Body: TSdIrNode;
begin
  for I := 0 to FSem.Classes.Count - 1 do
  begin
    C := TSdCppClass(FSem.Classes[I]);
    if C.FindCtor <> nil then Continue;
    S := TSdSym.Create(skMethod, C.Sym.Name, 'V');
    S.JvmName := '<init>';
    S.Owner := C.Sym.Desc;
    S.IsStatic := False;
    S.Proto := '()V';
    S.Desc := 'V';
    C.Methods.Add(S);
    Body := TSdIrNode.Create(ikBlock);
    M := FProg.AddMethod(S, Body);
    ThisSym := TSdSym.Create(skParam, 'this', C.Sym.Desc);
    M.AddParam(ThisSym);
    AddFieldInits(C, ThisSym, Body);
  end;
end;

{ a struct/union parameter by value: the object the function works on is a copy of the caller's, made at the entry }
procedure TSdCppCompile.AddParamCopies(Out: TSdIrNode);
var
  I: Integer;
  P, Tmp: TSdSym;
  C: TSdCppClass;
  N, A: TSdIrNode;
  DestPath, SrcPath: TList;
begin
  if FCurMethod = nil then Exit;
  for I := 0 to FCurMethod.Params.Count - 1 do
  begin
    P := TSdSym(FCurMethod.Params[I]);
    if not IsValueDesc(P.Desc) then Continue;
    C := FSem.FindClassByDesc(P.Desc);
    if C = nil then Continue;
    Inc(FRetN);
    Tmp := TSdSym.Create(skLocal, '$parg' + IntToStr(FRetN), P.Desc);
    DeclareLocal(Tmp);
    N := TSdIrNode.Create(ikLocal);
    N.Sym := Tmp; N.Text := Tmp.Name; N.Desc := Tmp.Desc;
    A := TSdIrNode.Create(ikNew);
    A.Text := C.Sym.Name;
    A.Desc := C.Sym.Desc;
    A.Sym := C.Sym;
    N.AddNode(A);
    Out.AddNode(N);
    DestPath := TList.Create;
    SrcPath := TList.Create;
    try
      AddCopyPath(Out, Tmp, P, DestPath, SrcPath, C, 0, 0);
    finally
      DestPath.Free;
      SrcPath.Free;
    end;
    { the parameter itself holds the copy from here on }
    A := TSdIrNode.Create(ikAssign);
    A.Text := '=';
    A.AddNode(MakeSymPath(P, nil, 0, 0));
    A.AddNode(MakeSymPath(Tmp, nil, 0, 0));
    Out.AddNode(A);
  end;
end;

function TSdCppCompile.BinNode(const Op: string; A, B: TSdIrNode; const Desc: string): TSdIrNode;
begin
  Result := TSdIrNode.Create(ikBin);
  Result.Text := Op;
  Result.Desc := Desc;
  Result.AddNode(A);
  Result.AddNode(B);
end;

function TSdCppCompile.UnNode(const Op: string; A: TSdIrNode; const Desc: string): TSdIrNode;
begin
  Result := TSdIrNode.Create(ikUn);
  Result.Text := Op;
  Result.Desc := Desc;
  Result.AddNode(A);
end;

function TSdCppCompile.IntNode(Value: Integer): TSdIrNode;
begin
  Result := TSdIrNode.Create(ikConstInt);
  Result.IntValue := Value;
  Result.Desc := 'I';
end;

{ a Set<T>'s operators, on the int holding its bits: '<<' lists an element, '>>' removes it, '+' is the union, '-' the
  difference and '*' the intersection: an element is the bit (1 << it) }
function TSdCppCompile.SetOp(Node: TSdAstNode; Left, Right: TSdIrNode): TSdIrNode;
begin
  Result := nil;
  if Node.Text = '<<' then
    Result := BinNode('|', Left, BinNode('<<', IntNode(1), Right, 'I'), 'I')
  else if Node.Text = '>>' then
    Result := BinNode('&', Left, UnNode('~', BinNode('<<', IntNode(1), Right, 'I'), 'I'), 'I')
  else if Node.Text = '+' then
    Result := BinNode('|', Left, Right, 'I')
  else if Node.Text = '-' then
    Result := BinNode('&', Left, UnNode('~', Right, 'I'), 'I')
  else if Node.Text = '*' then
    Result := BinNode('&', Left, Right, 'I');
end;

procedure TSdCppCompile.DeclareLocal(Sym: TSdSym);begin
  if Sym <> nil then FScope.Add(Sym);
end;

function TSdCppCompile.FindScope(const Name: string): TSdSym;
var
  I: Integer;
begin
  Result := nil;
  for I := FScope.Count - 1 downto 0 do
    if TSdSym(FScope[I]).Name = Name then begin Result := TSdSym(FScope[I]); Exit; end;
end;

function TSdCppCompile.StripMember(const Text: string): string;
begin
  if Copy(Text, 1, 2) = '->' then Result := Copy(Text, 3, MaxInt)
  else if (Text <> '') and (Text[1] = '.') then Result := Copy(Text, 2, MaxInt)
  else Result := Text;
end;

{ a bare member-function name used as an event handler: an ikMethodPtr whose receiver is the form ('this'). nil when
  Name is not a method of the class being lowered. }
function TSdCppCompile.LowerMethodPtr(const Name: string): TSdIrNode;
var
  C: TSdCppClass;
  M: TSdSym;
  ThisNode: TSdIrNode;
begin
  Result := nil;
  if FCurOwner = '' then Exit;
  C := FSem.FindClassByDesc(FCurOwner);
  if C = nil then Exit;
  M := C.FindMethod(Name);
  if M = nil then Exit;
  Result := TSdIrNode.Create(ikMethodPtr);
  Result.Sym := M;
  ThisNode := TSdIrNode.Create(ikThis);
  ThisNode.Sym := FindScope('this');
  ThisNode.Desc := FCurOwner;
  Result.AddNode(ThisNode);
end;

function TSdCppCompile.LowerParams(FuncNode: TSdAstNode): string;
var
  Params, P: TSdAstNode;
  I: Integer;
  Sym: TSdSym;
  Part: string;
begin
  Part := '';
  Params := nil;
  for I := 0 to FuncNode.Count - 1 do
    if FuncNode.Kid(I).Kind = aExprList then Params := FuncNode.Kid(I);
  if Params <> nil then
    for I := 0 to Params.Count - 1 do
    begin
      P := Params.Kid(I);
      if P.Kind <> aParam then Continue;
      { a class by value would be a reference, not a copy: refuse it - but an operator's operand (e.g. 'int operator+(Num o)')
        is fine, it only reads the operand, and a struct/union by value IS a copy (the entry copies it) }
      if (Copy(FuncNode.Text, 1, 8) <> 'operator') and IsByValueClass(P.StrValue) and not IsValueSpecs(P.StrValue) then
        Error('A class cannot be passed by value on Android: use a pointer (a struct or a union can)', P);
      Sym := TSdSym.Create(skParam, P.Text, TypeDesc(P.StrValue));
      Sym.IsSet := SameText(Copy(Trim(P.StrValue), 1, 4), 'Set<');
      if Sym.Name = '' then Sym.Name := 'arg' + IntToStr(I);
      FCurMethod.AddParam(Sym);
      DeclareLocal(Sym);
      Part := Part + Sym.Desc;
    end;
  Result := '(' + Part + ')';
end;

procedure TSdCppCompile.LowerFunction(Node: TSdAstNode; Owner: string);
var
  Sym: TSdSym;
  Proto, RetDesc: string;
  Body, BlockNode: TSdAstNode;
  IrBody, Prefix: TSdIrNode;
  I: Integer;
  ThisSym: TSdSym;
begin
  if Owner = '' then
    Sym := FSem.FindFunc(Node.Text)
  else
  begin
    if FSem.FindClassByDesc(Owner) <> nil then
      Sym := FSem.FindClassByDesc(Owner).FindMethodConst(Node.Text, (Node.IntValue and 1) <> 0)
    else
      Sym := nil;
  end;
  if Sym = nil then
  begin
    Error('no symbol for function ' + Node.Text, Node);
    Exit;
  end;
  FScope.Clear;
  FRaII.Clear;
  FRetN := 0;
  FCurOwner := Owner;   { unqualified names may resolve to this class's fields }
  { a constructor is a JVM <init> and must return void regardless of what the declaration's type text holds; a
    destructor likewise returns void }
  if (Sym.JvmName = '<init>') or (Sym.JvmName = '$dtor') then
    RetDesc := 'V'
  else
  begin
    RetDesc := TypeDesc(Node.StrValue);
    if RetDesc = '' then RetDesc := 'V';
  end;
  { a function returning one of the program's structs or unions by value returns a copy (made at the return); a class
    returns its reference }
  FCurMethod := FProg.AddMethod(Sym, nil);
  { an instance method's implicit 'this' is its first argument (v0 at ArgBase) }
  if not Sym.IsStatic then
  begin
    ThisSym := TSdSym.Create(skParam, 'this', Sym.Owner);
    FCurMethod.AddParam(ThisSym);
    DeclareLocal(ThisSym);
  end;
  Proto := LowerParams(Node) + RetDesc;
  Sym.Proto := Proto;
  Sym.Desc := RetDesc;
  { the body block }
  BlockNode := nil;
  for I := 0 to Node.Count - 1 do
    if Node.Kid(I).Kind = aBlock then BlockNode := Node.Kid(I);
  if BlockNode <> nil then
    IrBody := LowerBlock(BlockNode)
  else
  begin
    IrBody := TSdIrNode.Create(ikBlock);
    IrBody.Line := Node.Line;
    IrBody.Col := Node.Col;
  end;
  { the entry: a struct/union parameter's own copy, and a constructor's struct/union fields made }
  Prefix := TSdIrNode.Create(ikBlock);
  Prefix.Line := Node.Line;
  Prefix.Col := Node.Col;
  if (Owner <> '') and (Sym.JvmName = '<init>') then
    AddFieldInits(FSem.FindClassByDesc(Owner), ThisSym, Prefix);
  AddParamCopies(Prefix);
  if Prefix.Count > 0 then
  begin
    Prefix.AddNode(IrBody);
    IrBody := Prefix;
  end
  else
    Prefix.Free;
  FCurMethod.Body := IrBody;
  FCurMethod := nil;
  FCurOwner := '';
end;

{ Application->CreateForm(__classid(TForm1), &Form1) as the VCL main form: make the form and show it - the same
  result the RTL's Application.CreateForm gives for the first form, but directly, because the RTL makes it through
  Java reflection (a no-arg constructor), which a C++ class is not shaped for }
function TSdCppCompile.LowerCreateForm(Node: TSdAstNode): TSdIrNode;
var
  Args, ClassNode, VarNode: TSdAstNode;
  Cls: TSdCppClass;
  VarSym: TSdSym;
  Assign, NewN, CastN, Zero, Recv, ShowCall, Stmt: TSdIrNode;
  ClassName, VarName: string;
begin
  Result := nil;
  Args := nil;
  if Node.Count > 1 then Args := Node.Kid(1);
  ClassNode := nil; VarNode := nil;
  if (Args <> nil) and (Args.Count > 0) then ClassNode := Args.Kid(0);
  if (Args <> nil) and (Args.Count > 1) then VarNode := Args.Kid(1);
  ClassName := '';
  if (ClassNode <> nil) and (ClassNode.Kind = aIdent) and (ClassNode.StrValue = '__classid') then
    ClassName := ClassNode.Text;
  VarName := '';
  if (VarNode <> nil) and (VarNode.Kind = aUnary) and (VarNode.Text = '&') and (VarNode.Kid(0) <> nil) and
     (VarNode.Kid(0).Kind = aIdent) then VarName := VarNode.Kid(0).Text
  else if (VarNode <> nil) and (VarNode.Kind = aIdent) then VarName := VarNode.Text;
  Cls := FSem.FindClass(ClassName);
  VarSym := FSem.FindGlobal(VarName);
  if (Cls = nil) or (VarSym = nil) then
  begin
    Error('Application->CreateForm needs __classid(<a form class>) and &<its global>', Node);
    Result := TSdIrNode.Create(ikBlock);
    Exit;
  end;
  Result := TSdIrNode.Create(ikBlock);
  Result.Line := Node.Line; Result.Col := Node.Col;
  { Y = new T((TComponent *)0) }
  Assign := TSdIrNode.Create(ikAssign);
  Assign.Text := '=';
  Assign.Line := Node.Line; Assign.Col := Node.Col;
  Recv := TSdIrNode.Create(ikIdent);
  Recv.Text := VarName; Recv.Sym := VarSym; Recv.Desc := VarSym.Desc;
  NewN := TSdIrNode.Create(ikNew);
  NewN.Text := ClassName; NewN.Desc := Cls.Sym.Desc; NewN.Sym := Cls.Sym;
  CastN := TSdIrNode.Create(ikCast); CastN.Desc := TypeDesc('TComponent *');
  Zero := TSdIrNode.Create(ikConstInt); Zero.IntValue := 0; Zero.Desc := 'I';
  CastN.AddNode(Zero);
  NewN.AddNode(CastN);
  Assign.AddNode(Recv); Assign.AddNode(NewN);
  Result.AddNode(Assign);
  { Y->Show() }
  ShowCall := TSdIrNode.Create(ikCallExpr);
  ShowCall.Text := 'Show';
  Recv := TSdIrNode.Create(ikIdent);
  Recv.Text := VarName; Recv.Sym := VarSym; Recv.Desc := VarSym.Desc;
  ShowCall.AddNode(Recv);
  ShowCall.Sym := FSem.FindExternalMethod(VarSym.Desc, 'Show', 0);
  if ShowCall.Sym = nil then ShowCall.Sym := FSem.FindMethodByName('Show');
  if ShowCall.Sym = nil then
    Error('the form class has no Show method', Node)
  else
    ShowCall.Desc := ShowCall.Sym.Desc;
  Stmt := TSdIrNode.Create(ikExprStmt);
  Stmt.AddNode(ShowCall);
  Result.AddNode(Stmt);
end;

procedure TSdCppCompile.LowerUnit;
var
  I, J, K, BaseCount: Integer;
  N, M: TSdAstNode;
  HasBody: Boolean;
begin
  SynthesizeCtors;
  for I := 0 to FRoot.Count - 1 do
  begin
    N := FRoot.Kid(I);
    if N.Kind = aFunc then
    begin
      { an out-of-class definition TForm1::Button1Click: lowered as that class's method }
      if N.OwnerName <> '' then
      begin
        if FSem.FindClass(N.OwnerName) <> nil then
          LowerFunction(N, FSem.FindClass(N.OwnerName).Sym.Desc)
        else
          Error('an out-of-class definition of an unknown class: ' + N.OwnerName, N);
      end
      else
        LowerFunction(N, '');
    end
    else if N.Kind = aClass then
    begin
      { only single inheritance is lowered (the classes have one base descriptor): a second base would be silently
        dropped, so refuse it here, where the error is reported, instead of miscompiling }
      BaseCount := 0;
      for J := 0 to N.Count - 1 do
        if (N.Kid(J).Kind = aClass) and (Copy(N.Kid(J).Text, 1, 5) = 'base:') then Inc(BaseCount);
      if BaseCount > 1 then
        Error('Only one base class is supported on Android yet (multiple inheritance, even of interfaces, is not)', N);
      for J := 0 to N.Count - 1 do
      begin
        M := N.Kid(J);
        if (M.Kind = aFunc) then
        begin
          { a member with a body (an inline definition), or an abstract one (a pure virtual '= 0', which has no
            body but must be in the class - its vtable), is lowered here. A plain prototype (the .h) with a body
            elsewhere (the .cpp's out-of-class definition) is not - that definition is lowered above. }
          HasBody := False;
          for K := 0 to M.Count - 1 do
            if M.Kid(K).Kind = aBlock then HasBody := True;
          if HasBody or ((M.IntValue and 2) <> 0) then
            LowerFunction(M, FSem.FindClass(N.Text).Sym.Desc);
        end;
      end;
    end;
  end;
end;

function TSdCppCompile.Lower: TSdIrProgram;
begin
  FProg := TSdIrProgram.Create(FSem);
  try
    LowerUnit;
    Result := FProg;
  except
    FProg.Free;
    raise;
  end;
end;

function TSdCppCompile.LowerBlock(Node: TSdAstNode): TSdIrNode;
var
  I, OldCount: Integer;
  S: TSdIrNode;
  Terminated: Boolean;
begin
  Result := TSdIrNode.Create(ikBlock);
  Result.Line := Node.Line;
  Result.Col := Node.Col;
  OldCount := FRaII.Count;
  Terminated := False;
  for I := 0 to Node.Count - 1 do
  begin
    S := LowerStmt(Node.Kid(I));
    Result.AddNode(S);
    { a direct return ends this block: what follows is dead code. It already destroyed the live RAII locals, so the
      block-end destructors below are skipped (and no dead code is emitted). }
    if (S <> nil) and ((S.Kind = ikReturn) or ((S.Kind = ikBlock) and (S.Count > 0) and (S.Kid(S.Count - 1).Kind = ikReturn))) then
    begin
      Terminated := True;
      Break;
    end;
  end;
  { scope exit: destroy this block's RAII locals, most recent first }
  if not Terminated then
    for I := FRaII.Count - 1 downto OldCount do
      Result.AddNode(MakeDtorCall(TSdSym(FRaII[I])));
  while FRaII.Count > OldCount do FRaII.Delete(FRaII.Count - 1);
end;

function TSdCppCompile.MakeDtorCall(Local: TSdSym): TSdIrNode;
var
  Recv: TSdIrNode;
  Dtor: TSdSym;
begin
  Dtor := nil;
  if FSem.FindClassByDesc(Local.Desc) <> nil then Dtor := FSem.FindClassByDesc(Local.Desc).FindDestructor;
  Result := TSdIrNode.Create(ikExprStmt);
  if Dtor <> nil then
  begin
    Recv := TSdIrNode.Create(ikIdent);
    Recv.Text := Local.Name; Recv.Sym := Local; Recv.Desc := Local.Desc;
    Result.AddNode(TSdIrNode.Create(ikCallExpr));
    Result.Kid(0).Text := '$dtor';
    Result.Kid(0).Sym := Dtor;
    Result.Kid(0).Desc := 'V';
    Result.Kid(0).AddNode(Recv);
  end;
end;

function TSdCppCompile.LowerStmt(Node: TSdAstNode): TSdIrNode;
var
  E, S, Cond: TSdIrNode;
  Local: TSdSym;
  CatchBlk, Inner: TSdIrNode;
  CatchSym: TSdSym;
  AssignExpr: TSdAstNode;
  ExprNode: TSdAstNode;
  Recv, Fld, MP, Idx: TSdIrNode;
  Name, DeclOwner, Jvm, Sig, GJ, GP, PJ, PP: string;
  I: Integer;
  Cls: TSdCppClass;
  IsPtr: Boolean;
  NewNode, ArgNode: TSdIrNode;
  RetNode: TSdIrNode;
  TmpSym: TSdSym;
  Blk: TSdIrNode;
  DPath, SPath: TList;
  AsgSym, RetSym: TSdSym;
  Desc: string;
  IsVal: Boolean;
  Nw: TSdIrNode;
begin
  Result := nil;
  if Node = nil then Exit;
  { a C++Builder VCL program's Application calls: Initialize/Run do nothing on Android (the Activity drives the
    program); CreateForm is the main form made and shown directly - not through the RTL's Java-reflection
    CreateForm, which a C++ class is not shaped for }
  if Node.Kind = aExprStmt then
  begin
    ExprNode := Node.Kid(0);
    if (ExprNode <> nil) and (ExprNode.Kind = aCall) and (ExprNode.Kid(0) <> nil) and
       (ExprNode.Kid(0).Kind = aMember) and (ExprNode.Kid(0).Kid(0) <> nil) and
       (ExprNode.Kid(0).Kid(0).Kind = aIdent) and
       SameText(ExprNode.Kid(0).Kid(0).Text, 'Application') then
    begin
      Name := StripMember(ExprNode.Kid(0).Text);
      if SameText(Name, 'Initialize') or SameText(Name, 'Run') or SameText(Name, 'ProcessMessages') or
         SameText(Name, 'Terminate') then
      begin
        Result := TSdIrNode.Create(ikBlock);
        Result.Line := Node.Line; Result.Col := Node.Col;
        Exit;
      end;
      if SameText(Name, 'CreateForm') then
      begin
        Result := LowerCreateForm(ExprNode);
        Exit;
      end;
    end;
  end;
  case Node.Kind of
    aEmpty: begin Result := nil; Exit; end;
    aBlock: begin Result := LowerBlock(Node); Exit; end;
    aLocalDecl:
      begin
        Local := TSdSym.Create(skLocal, Node.Text, TypeDesc(Node.StrValue));
        Local.IsSet := SameText(Copy(Trim(Node.StrValue), 1, 4), 'Set<');
        DeclareLocal(Local);
        Result := TSdIrNode.Create(ikLocal);
        Result.Line := Node.Line; Result.Col := Node.Col;
        Result.Sym := Local;
        Result.Text := Local.Name;
        Result.Desc := Local.Desc;
        { a by-value class object ('Foo f;' / 'Foo f(args);'): construct it (new + ctor); a pointer ('Foo *p') is not
          - it is assigned. A constructed object with a destructor is a RAII local: destroyed at scope exit / return. }
        IsPtr := (Pos('*', Node.StrValue) > 0) or (Pos('&', Node.StrValue) > 0);
        Cls := nil;
        if (not IsPtr) and (Local.Desc <> '') and SdIsRef(Local.Desc) then Cls := FSem.FindClassByDesc(Local.Desc);
        { 'Foo f = expr;' (a single initializer expression, e.g. '= new Foo()') is an assignment, not a construction -
          unless Foo is a struct/union: its value is a copy, made here }
        if (Cls <> nil) and (Node.Count > 0) and (Node.Kid(0).Kind <> aExprList) and not Cls.IsValue then Cls := nil;
        if Cls <> nil then
        begin
          NewNode := TSdIrNode.Create(ikNew);
          NewNode.Text := Cls.Sym.Name;
          NewNode.Desc := Local.Desc;
          NewNode.Sym := Cls.Sym;
          if (Node.Count > 0) and (Node.Kid(0).Kind = aExprList) then
            for I := 0 to Node.Kid(0).Count - 1 do
              NewNode.AddNode(LowerExpr(Node.Kid(0).Kid(I)));
          Result.AddNode(NewNode);
          if (Node.Count > 0) and (Node.Kid(0).Kind <> aExprList) then
          begin
            { a struct/union copied from an expression: the value first (a temp), then its fields into the new object }
            Blk := TSdIrNode.Create(ikBlock);
            Blk.Line := Node.Line; Blk.Col := Node.Col;
            Blk.AddNode(Result);
            Inc(FRetN);
            TmpSym := TSdSym.Create(skLocal, '$ini' + IntToStr(FRetN), Local.Desc);
            DeclareLocal(TmpSym);
            RetNode := TSdIrNode.Create(ikLocal);
            RetNode.Sym := TmpSym; RetNode.Text := TmpSym.Name; RetNode.Desc := TmpSym.Desc;
            RetNode.AddNode(LowerExpr(Node.Kid(0)));
            Blk.AddNode(RetNode);
            DPath := TList.Create;
            SPath := TList.Create;
            try
              AddCopyPath(Blk, Local, TmpSym, DPath, SPath, Cls, Node.Line, Node.Col);
            finally
              DPath.Free;
              SPath.Free;
            end;
            Result := Blk;
          end;
          if Cls.FindDestructor <> nil then FRaII.Add(Local);
        end
        else if Node.Count > 0 then
          Result.AddNode(LowerExpr(Node.Kid(0)))
        else if Local.IsSet then
          Result.AddNode(IntNode(0))
        else if (Local.Desc <> '') and (Local.Desc[1] = '[') then
        begin
          Nw := TSdIrNode.Create(ikConstNull);
          Nw.Desc := Local.Desc;
          Result.AddNode(Nw);
        end;
        Exit;
        Exit;
      end;
    aExprStmt:
      begin
        if (Node.Count > 0) and (Node.Kid(0).Kind = aAssign) then
        begin
          AssignExpr := Node.Kid(0);
          Recv := nil;
          Name := '';
          { obj[i] = v: an imported class's default array property (Items[i], Strings[i]) - a setter call Put(i, v) }
          if (AssignExpr.Kid(0) <> nil) and (AssignExpr.Kid(0).Kind = aIndex) then
          begin
            Recv := LowerExpr(AssignExpr.Kid(0).Kid(0));
            Idx := LowerExpr(AssignExpr.Kid(0).Kid(1));
            { a DynamicArray<T>: a Java array - APUT }
            if (Recv <> nil) and (Recv.Desc <> '') and (Recv.Desc[1] = '[') then
            begin
              Fld := TSdIrNode.Create(ikIndex);
              Fld.Text := '[]';
              Fld.Desc := Copy(Recv.Desc, 2, MaxInt);
              Fld.AddNode(Recv);
              Fld.AddNode(Idx);
              Result := TSdIrNode.Create(ikAssign);
              Result.Line := Node.Line; Result.Col := Node.Col;
              Result.Text := '=';
              Result.AddNode(Fld);
              Result.AddNode(LowerExpr(AssignExpr.Kid(1)));
              Exit;
            end;
            if (Recv <> nil) and FSem.FindExternalDefaultProp(Recv.Desc, GJ, GP, PJ, PP) and (PJ <> '') then
            begin
              Fld := TSdIrNode.Create(ikCallExpr);
              Fld.Text := '[]=';
              Fld.Sym := FSem.MakeExtMethod(Recv.Desc, PJ, PP);
              Fld.Desc := 'V';
              Fld.AddNode(Recv);
              Fld.AddNode(Idx);
              Fld.AddNode(LowerExpr(AssignExpr.Kid(1)));
              Result := TSdIrNode.Create(ikExprStmt);
              Result.Line := Node.Line; Result.Col := Node.Col;
              Result.AddNode(Fld);
              Exit;
            end;
            if Recv <> nil then Recv.Free;
            if Idx <> nil then Idx.Free;
          end;
          { a DynamicArray<T>'s Length = n: a new array of n, the old elements copied up to n }
          if (AssignExpr.Kid(0) <> nil) and (AssignExpr.Kid(0).Kind = aMember) and
             SameText(StripMember(AssignExpr.Kid(0).Text), 'Length') and
             (AssignExpr.Kid(0).Kid(0) <> nil) then
          begin
            { a DynamicArray<T>'s Length = n: a new array of n, the old elements copied up to n }
            Recv := LowerExpr(AssignExpr.Kid(0).Kid(0));
            if (Recv <> nil) and (Recv.Desc <> '') and (Recv.Desc[1] = '[') then
            begin
              Result := TSdIrNode.Create(ikResize);
              Result.Line := Node.Line; Result.Col := Node.Col;
              Result.Desc := Recv.Desc;
              Result.AddNode(Recv);
              Result.AddNode(LowerExpr(AssignExpr.Kid(1)));
              Exit;
            end;
            if Recv <> nil then Recv.Free;
            Recv := nil;
          end;
          { a property write on an imported RTL class: obj.Prop = v, or an unqualified Prop = v of the form itself }
          if (AssignExpr.Kid(0) <> nil) and (AssignExpr.Kid(0).Kind = aMember) and
             (FSem.FindField(StripMember(AssignExpr.Kid(0).Text)) = nil) then
          begin
            Recv := LowerExpr(AssignExpr.Kid(0).Kid(0));
            Name := StripMember(AssignExpr.Kid(0).Text);
          end
          else if (AssignExpr.Kid(0) <> nil) and (AssignExpr.Kid(0).Kind = aIdent) and
                  (FindScope(AssignExpr.Kid(0).Text) = nil) and (FSem.FindGlobal(AssignExpr.Kid(0).Text) = nil) and
                  not ((FCurOwner <> '') and (FSem.FindClassByDesc(FCurOwner) <> nil) and
                       (FSem.FindClassByDesc(FCurOwner).FindField(AssignExpr.Kid(0).Text) <> nil)) then
          begin
            { an unqualified property of the form: this.Prop = v }
            Name := AssignExpr.Kid(0).Text;
            if FCurOwner <> '' then
            begin
              Recv := TSdIrNode.Create(ikThis);
              Recv.Sym := FindScope('this');
              Recv.Desc := FCurOwner;
            end;
          end;
          if (Recv <> nil) and (Name <> '') and
             FSem.FindExternalProp(Recv.Desc, Name, False, DeclOwner, Jvm, Sig) then
          begin
            if (Sig <> '') and (Sig[1] = '(') then
            begin
              { Prop = v -> SetProp(v), as a statement }
              Fld := TSdIrNode.Create(ikCallExpr);
              Fld.Text := Name;
              Fld.Sym := FSem.MakeExtMethod(DeclOwner, Jvm, Sig);
              Fld.Desc := 'V';
              Fld.AddNode(Recv);
              { an event (OnClick ...): its setter takes a TMethod; a bare C++ member function name becomes one }
              if (Pos('Lsystem/TMethod;', Sig) > 0) and (AssignExpr.Kid(1) <> nil) and
                 (AssignExpr.Kid(1).Kind = aIdent) then
              begin
                MP := LowerMethodPtr(AssignExpr.Kid(1).Text);
                if MP <> nil then Fld.AddNode(MP) else Fld.AddNode(LowerExpr(AssignExpr.Kid(1)));
              end
              else
                Fld.AddNode(LowerExpr(AssignExpr.Kid(1)));
              Result := TSdIrNode.Create(ikExprStmt);
              Result.Line := Node.Line; Result.Col := Node.Col;
              Result.AddNode(Fld);
            end
            else
            begin
              Result := TSdIrNode.Create(ikAssign);      { Prop = v -> Prop(field) = v }
              Result.Line := Node.Line; Result.Col := Node.Col;
              Result.Text := '=';
              Fld := TSdIrNode.Create(ikField);
              Fld.Sym := FSem.MakeExtField(DeclOwner, Jvm, Sig);
              Fld.Desc := Sig;
              Fld.AddNode(Recv);
              Result.AddNode(Fld);
              Result.AddNode(LowerExpr(AssignExpr.Kid(1)));
            end;
            Exit;
          end;
          if Recv <> nil then Recv.Free;   { not a property: fall back to a plain assignment (lowered again below) }
          { a struct/union assigned from another: its value is copied field by field (an object is not shared) }
          if (Node.Kid(0).Text = '=') then
          begin
            Recv := LowerExpr(Node.Kid(0).Kid(0));
            if IsValueDesc(Recv.Desc) and IrSymPath(Recv, AsgSym, DPath) then
            begin
              Desc := Recv.Desc;
              Recv.Free;
              if DPath = nil then DPath := TList.Create;
              Blk := TSdIrNode.Create(ikBlock);
              Blk.Line := Node.Line; Blk.Col := Node.Col;
              Inc(FRetN);
              TmpSym := TSdSym.Create(skLocal, '$asg' + IntToStr(FRetN), Desc);
              DeclareLocal(TmpSym);
              RetNode := TSdIrNode.Create(ikLocal);
              RetNode.Sym := TmpSym; RetNode.Text := TmpSym.Name; RetNode.Desc := TmpSym.Desc;
              RetNode.AddNode(LowerExpr(Node.Kid(0).Kid(1)));
              Blk.AddNode(RetNode);
              SPath := TList.Create;
              try
                AddCopyPath(Blk, AsgSym, TmpSym, DPath, SPath, FSem.FindClassByDesc(Desc), Node.Line, Node.Col);
              finally
                SPath.Free;
                DPath.Free;
              end;
              Result := Blk;
              Exit;
            end;
            Recv.Free;
            Recv := nil;
          end;
          Result := TSdIrNode.Create(ikAssign);
          Result.Line := Node.Line; Result.Col := Node.Col;
          Result.Text := Node.Kid(0).Text;
          Result.AddNode(LowerExpr(Node.Kid(0).Kid(0)));
          Result.AddNode(LowerExpr(Node.Kid(0).Kid(1)));
        end
        else
        begin
          { 's << x;' / 's >> x;' on a Set<T> inserts/removes the element in s itself (its operators return the set) }
          if (Node.Count > 0) and (Node.Kid(0).Kind = aBinary) and
             ((Node.Kid(0).Text = '<<') or (Node.Kid(0).Text = '>>')) and
             (Node.Kid(0).Kid(0) <> nil) and (Node.Kid(0).Kid(0).Kind = aIdent) then
          begin
            AsgSym := FindScope(Node.Kid(0).Kid(0).Text);
            if (AsgSym = nil) or not AsgSym.IsSet then AsgSym := FSem.FindGlobal(Node.Kid(0).Kid(0).Text);
            if (AsgSym <> nil) and AsgSym.IsSet then
            begin
              Result := TSdIrNode.Create(ikAssign);
              Result.Line := Node.Line; Result.Col := Node.Col;
              Result.Text := '=';
              Result.AddNode(MakeSymPath(AsgSym, nil, Node.Line, Node.Col));
              Result.AddNode(LowerExpr(Node.Kid(0)));
              Exit;
            end;
          end;
          Result := TSdIrNode.Create(ikExprStmt);
          Result.Line := Node.Line; Result.Col := Node.Col;
          if Node.Count > 0 then Result.AddNode(LowerExpr(Node.Kid(0)));
        end;
        Exit;
      end;
    aReturn:
      begin
        { C++ evaluates the return value first, then destroys the scope's RAII locals, then returns: so capture the
          value in a temp, run the destructors, and return the temp. A struct/union returned by value is a copy in an
          object of its own: the value goes to a temp, a new object is made and the value copied into it }
        E := nil;
        if Node.Count > 0 then E := LowerExpr(Node.Kid(0));
        IsVal := (E <> nil) and IsValueDesc(E.Desc);
        if not IsVal and (FRaII.Count = 0) then
        begin
          RetNode := TSdIrNode.Create(ikReturn);
          RetNode.Line := Node.Line; RetNode.Col := Node.Col;
          if E <> nil then RetNode.AddNode(E);
          Result := RetNode;
          Exit;
        end;
        Result := TSdIrNode.Create(ikBlock);
        Result.Line := Node.Line; Result.Col := Node.Col;
        TmpSym := nil;
        RetSym := nil;
        if E <> nil then
        begin
          Inc(FRetN);
          TmpSym := TSdSym.Create(skLocal, '$ret' + IntToStr(FRetN), E.Desc);
          DeclareLocal(TmpSym);
          RetNode := TSdIrNode.Create(ikLocal);
          RetNode.Sym := TmpSym; RetNode.Text := TmpSym.Name; RetNode.Desc := TmpSym.Desc;
          RetNode.AddNode(E);
          Result.AddNode(RetNode);
          if IsVal then
          begin
            Inc(FRetN);
            RetSym := TSdSym.Create(skLocal, '$retv' + IntToStr(FRetN), TmpSym.Desc);
            DeclareLocal(RetSym);
            RetNode := TSdIrNode.Create(ikLocal);
            RetNode.Sym := RetSym; RetNode.Text := RetSym.Name; RetNode.Desc := RetSym.Desc;
            Nw := TSdIrNode.Create(ikNew);
            Nw.Text := FSem.FindClassByDesc(RetSym.Desc).Sym.Name;
            Nw.Desc := RetSym.Desc;
            Nw.Sym := FSem.FindClassByDesc(RetSym.Desc).Sym;
            RetNode.AddNode(Nw);
            Result.AddNode(RetNode);
            DPath := TList.Create;
            SPath := TList.Create;
            try
              AddCopyPath(Result, RetSym, TmpSym, DPath, SPath, FSem.FindClassByDesc(RetSym.Desc), Node.Line, Node.Col);
            finally
              DPath.Free;
              SPath.Free;
            end;
          end;
        end;
        for I := FRaII.Count - 1 downto 0 do Result.AddNode(MakeDtorCall(TSdSym(FRaII[I])));
        RetNode := TSdIrNode.Create(ikReturn);
        RetNode.Line := Node.Line; RetNode.Col := Node.Col;
        if IsVal and (RetSym <> nil) then
        begin
          Fld := TSdIrNode.Create(ikIdent);
          Fld.Sym := RetSym; Fld.Text := RetSym.Name; Fld.Desc := RetSym.Desc;
          RetNode.AddNode(Fld);
        end
        else if TmpSym <> nil then
        begin
          Fld := TSdIrNode.Create(ikIdent);
          Fld.Sym := TmpSym; Fld.Text := TmpSym.Name; Fld.Desc := TmpSym.Desc;
          RetNode.AddNode(Fld);
        end;
        Result.AddNode(RetNode);
        Exit;
      end;
    aIf:
      begin
        Result := TSdIrNode.Create(ikIf);
        Result.Line := Node.Line; Result.Col := Node.Col;
        Result.AddNode(LowerExpr(Node.Kid(0)));
        Result.AddNode(LowerStmt(Node.Kid(1)));
        if Node.Count > 2 then Result.AddNode(LowerStmt(Node.Kid(2)));
        Exit;
      end;
    aWhile:
      begin
        Result := TSdIrNode.Create(ikWhile);
        Result.Line := Node.Line; Result.Col := Node.Col;
        Result.AddNode(LowerExpr(Node.Kid(0)));
        Result.AddNode(LowerStmt(Node.Kid(1)));
        Exit;
      end;
    aDo:
      begin
        Result := TSdIrNode.Create(ikDo);
        Result.Line := Node.Line; Result.Col := Node.Col;
        Result.AddNode(LowerStmt(Node.Kid(0)));
        Result.AddNode(LowerExpr(Node.Kid(1)));
        Exit;
      end;
    aBreak: begin Result := TSdIrNode.Create(ikBreak); Result.Line := Node.Line; Result.Col := Node.Col; Exit; end;
    aContinue: begin Result := TSdIrNode.Create(ikContinue); Result.Line := Node.Line; Result.Col := Node.Col; Exit; end;
    aThrow:
      begin
        Result := TSdIrNode.Create(ikThrow);
        Result.Line := Node.Line; Result.Col := Node.Col;
        if Node.Count > 0 then Result.AddNode(LowerExpr(Node.Kid(0)));
        Exit;
      end;
    aTry:
      begin
        Result := TSdIrNode.Create(ikTry);
        Result.Line := Node.Line; Result.Col := Node.Col;
        Result.AddNode(LowerBlock(Node.Kid(0)));     { the try body }
        for I := 1 to Node.Count - 1 do
          if Node.Kid(I).Kind = aCatch then
          begin
            CatchBlk := TSdIrNode.Create(ikBlock);
            CatchSym := TSdSym.Create(skLocal, Node.Kid(I).Text, TypeDesc(Node.Kid(I).StrValue));
            DeclareLocal(CatchSym);
            CatchBlk.Sym := CatchSym;
            CatchBlk.Text := CatchSym.Name;
            CatchBlk.Desc := CatchSym.Desc;
            { the catch's block body }
            if Node.Kid(I).Count > 0 then
            begin
              Inner := LowerBlock(Node.Kid(I).Kid(0));
              while Inner.Count > 0 do
              begin
                CatchBlk.AddNode(Inner.Kid(0));
                Inner.Kids.Delete(0);   { move ownership }
              end;
              Inner.Free;
            end;
            Result.AddNode(CatchBlk);
          end;
        Exit;
      end;
  else
    { an ordinary expression used as a statement }
    E := LowerExpr(Node);
    Result := TSdIrNode.Create(ikExprStmt);
    Result.Line := Node.Line; Result.Col := Node.Col;
    Result.AddNode(E);
  end;
end;

function TSdCppCompile.LowerExpr(Node: TSdAstNode): TSdIrNode;
var
  R: TSdIrNode;
  Sym: TSdSym;
  Callee: TSdAstNode;
  Args, A: TSdAstNode;
  I, ArgN: Integer;
  CV: Int64;
  Name, DeclOwner, Jvm, Sig, GJ, GP, PJ, PP: string;
  ThisNode, Recv, Idx: TSdIrNode;
  Left, Right: TSdIrNode;
  OpSym: string;
begin
  Result := nil;
  if Node = nil then Exit;
  case Node.Kind of
    aInt:
      begin Result := TSdIrNode.Create(ikConstInt); Result.IntValue := Node.IntValue; Result.Desc := 'I'; end;
    aBool:
      begin Result := TSdIrNode.Create(ikBool); Result.IntValue := Node.IntValue; Result.Desc := 'Z'; end;
    aChar:
      begin Result := TSdIrNode.Create(ikConstInt); Result.IntValue := Ord(Node.Text[1]); Result.Desc := 'C'; end;
    aFloat:
      begin Result := TSdIrNode.Create(ikConstDouble); Result.FloatValue := Node.FloatValue; Result.Desc := 'D'; end;
    aString:
      begin Result := TSdIrNode.Create(ikConstStr); Result.StrValue := Node.Text; Result.Desc := 'Ljava/lang/String;'; end;
    aIdent:
      begin
        Sym := FindScope(Node.Text);
        if Sym = nil then Sym := FSem.FindGlobal(Node.Text);
        if (Sym = nil) and (FCurOwner <> '') and (FSem.FindClassByDesc(FCurOwner) <> nil) then
          Sym := FSem.FindClassByDesc(FCurOwner).FindField(Node.Text);
        if (Sym <> nil) and (Sym.Kind = skField) then
        begin
          { an unqualified member field: obj is the implicit 'this' }
          Result := TSdIrNode.Create(ikField);
          Result.Text := Node.Text;
          Result.Sym := Sym;
          Result.Desc := Sym.Desc;
          ThisNode := TSdIrNode.Create(ikThis);
          ThisNode.Sym := FindScope('this');
          ThisNode.Desc := 'Ljava/lang/Object;';
          Result.AddNode(ThisNode);
        end
        else if (Sym = nil) and (FSem.FindPredefConst(Node.Text, CV) or FSem.FindConst(Node.Text, CV)) then
        begin
          { a constant - the RTL declares (a color, ...), or one of the program's own enum values - only when no local,
            global or field has that name (the tables compare names case-insensitively, so a local 'c' must win over an
            enum value 'C') }
          Result := TSdIrNode.Create(ikConstInt);
          Result.IntValue := CV;
          Result.Desc := 'I';
        end
        else if (Sym = nil) and (FCurOwner <> '') and FSem.FindExternalProp(FCurOwner, Node.Text, True, DeclOwner, Jvm, Sig) then
        begin
          { an unqualified property of the form itself: this.Prop -> this.GetProp() or a field read }
          ThisNode := TSdIrNode.Create(ikThis);
          ThisNode.Sym := FindScope('this');
          ThisNode.Desc := FCurOwner;
          if (Sig <> '') and (Sig[1] = '(') then
          begin
            Result := TSdIrNode.Create(ikCallExpr);
            Result.Text := Node.Text;
            Result.Sym := FSem.MakeExtMethod(DeclOwner, Jvm, Sig);
            Result.Desc := Result.Sym.Desc;
            Result.AddNode(ThisNode);
          end
          else
          begin
            Result := TSdIrNode.Create(ikField);
            Result.Text := Node.Text;
            Result.Sym := FSem.MakeExtField(DeclOwner, Jvm, Sig);
            Result.Desc := Sig;
            Result.AddNode(ThisNode);
          end;
        end
        else
        begin
          Result := TSdIrNode.Create(ikIdent);
          Result.Text := Node.Text;
          Result.Sym := Sym;
          if Sym <> nil then Result.Desc := Sym.Desc;
        end;
      end;
    aThis:
      begin
        Result := TSdIrNode.Create(ikThis);
        Result.Sym := FindScope('this');
        if FCurOwner <> '' then Result.Desc := FCurOwner else Result.Desc := 'Ljava/lang/Object;';
      end;
    aMember:
      begin
        { obj.Prop: a C++ field, or an imported RTL property (a getter call or a field read) }
        Recv := LowerExpr(Node.Kid(0));
        Name := StripMember(Node.Text);
        if (Recv <> nil) and (Recv.Desc <> '') and (Recv.Desc[1] = '[') then
        begin
          { a DynamicArray<T>: its Length, High (Length - 1) and Low (0) }
          if SameText(Name, 'Length') then
          begin
            Result := TSdIrNode.Create(ikArrayLen);
            Result.Desc := 'I';
            Result.AddNode(Recv);
            Exit;
          end;
          if SameText(Name, 'High') then
          begin
            Result := TSdIrNode.Create(ikArrayLen);
            Result.Desc := 'I';
            Result.AddNode(Recv);
            Result := BinNode('-', Result, IntNode(1), 'I');
            Exit;
          end;
          if SameText(Name, 'Low') then
          begin
            Recv.Free;
            Result := IntNode(0);
            Exit;
          end;
        end;
        if (Recv <> nil) and (Recv.Desc <> '') and (FSem.FindClassByDesc(Recv.Desc) <> nil) then
          Sym := FindClassField(Recv.Desc, Name)
        else
          Sym := FSem.FindField(Name);
        if Sym <> nil then
        begin
          Result := TSdIrNode.Create(ikField);
          Result.Text := Name;
          Result.Sym := Sym;
          Result.Desc := Sym.Desc;
          Result.AddNode(Recv);
        end
        else if (Recv <> nil) and FSem.FindExternalProp(Recv.Desc, Name, True, DeclOwner, Jvm, Sig) then
        begin
          if (Sig <> '') and (Sig[1] = '(') then
          begin
            Result := TSdIrNode.Create(ikCallExpr);   { a getter method: this.Prop -> this.GetProp() }
            Result.Text := Name;
            Result.Sym := FSem.MakeExtMethod(DeclOwner, Jvm, Sig);
            Result.Desc := Result.Sym.Desc;
            Result.AddNode(Recv);
          end
          else
          begin
            Result := TSdIrNode.Create(ikField);       { a field-backed property: read the field }
            Result.Text := Name;
            Result.Sym := FSem.MakeExtField(DeclOwner, Jvm, Sig);
            Result.Desc := Sig;
            Result.AddNode(Recv);
          end;
        end
        else
        begin
          Result := TSdIrNode.Create(ikField);
          Result.Text := Name;
          Result.Sym := nil;
          Result.AddNode(Recv);
        end;
      end;
    aIndex:
      begin
        { obj[i]: a user class's member operator[] (a call to $index), or an imported class's default array property
          (Items[i], Strings[i]) - a getter call Get(i); a DynamicArray<T> is a Java array: AGET }
        Recv := LowerExpr(Node.Kid(0));
        Idx := LowerExpr(Node.Kid(1));
        if (Recv <> nil) and (Recv.Desc <> '') and (Recv.Desc[1] = '[') then
        begin
          Result := TSdIrNode.Create(ikIndex);
          Result.Text := '[]';
          Result.Desc := Copy(Recv.Desc, 2, MaxInt);
          Result.AddNode(Recv);
          Result.AddNode(Idx);
          Exit;
        end;
        if (Recv <> nil) and (FSem.FindClassByDesc(Recv.Desc) <> nil) and
           (FSem.FindClassByDesc(Recv.Desc).FindOperator('[]') <> nil) then
        begin
          Result := TSdIrNode.Create(ikCallExpr);
          Result.Text := 'operator[]';
          Result.Sym := FSem.FindClassByDesc(Recv.Desc).FindOperator('[]');
          Result.Desc := Result.Sym.Desc;
          Result.AddNode(Recv);
          Result.AddNode(Idx);
        end
        else if (Recv <> nil) and FSem.FindExternalDefaultProp(Recv.Desc, GJ, GP, PJ, PP) then
        begin
          Result := TSdIrNode.Create(ikCallExpr);
          Result.Text := '[]';
          Result.Sym := FSem.MakeExtMethod(Recv.Desc, GJ, GP);
          Result.Desc := Result.Sym.Desc;
          Result.AddNode(Recv);
          Result.AddNode(Idx);
        end
        else
        begin
          Result := TSdIrNode.Create(ikConstInt);
          Result.IntValue := 0;
          Result.Desc := 'I';
          Error('array indexing is supported for a class''s operator[] or default array property (Items[i], Strings[i]) only', Node);
        end;
      end;
    aNew:
      begin
        Result := TSdIrNode.Create(ikNew);
        Result.Text := Node.Text;
        ArgN := 0;
        if (Node.Count > 0) and (Node.Kid(0).Kind = aExprList) then ArgN := Node.Kid(0).Count;
        if FSem.FindClass(Node.Text) <> nil then
        begin
          Result.Desc := ClassDescOf(Node.Text);
          Result.Sym := FSem.FindClass(Node.Text).Sym;
        end
        else
        begin
          { an imported RTL class: its descriptor comes from the imported model. A Pascal class is made with an
            allocator (<init>()V) then its Create constructor, so find that Create; a Java class is made with <init>. }
          Result.Desc := FSem.ResolveClassDesc(Node.Text);
          Result.Sym := FSem.FindExternalMethod(Result.Desc, 'Create', ArgN);
          if Result.Sym = nil then Result.Sym := FSem.ExternalClassSym(Node.Text);
          if Result.Sym = nil then Error('new of an unknown class: ' + Node.Text, Node);
        end;
        if (Node.Count > 0) and (Node.Kid(0).Kind = aExprList) then
          for I := 0 to Node.Kid(0).Count - 1 do
            Result.AddNode(LowerExpr(Node.Kid(0).Kid(I)));
      end;
    aDelete:
      begin
        { `delete p`: on a program class with a destructor, call p.$dtor() first, then the GC reclaims it. On anything
          else it stays the no-op it was. }
        R := LowerExpr(Node.Kid(0));
        if (R <> nil) and SdIsRef(R.Desc) and (FSem.FindClassByDesc(R.Desc) <> nil) and
           (FSem.FindClassByDesc(R.Desc).FindDestructor <> nil) then
        begin
          Result := TSdIrNode.Create(ikCallExpr);
          Result.Text := 'delete';
          Result.Sym := FSem.FindClassByDesc(R.Desc).FindDestructor;
          Result.Desc := 'V';
          Result.AddNode(R);
        end
        else
        begin
          Result := TSdIrNode.Create(ikDelete);
          Result.AddNode(R);
        end;
      end;
    aUnary:
      begin
        if (Node.Text = '*') or (Node.Text = '&') then
        begin
          { in this first C++ subset a class pointer/reference IS the object reference, so *p (the object) and &x (a
            pointer to it) are both that reference: the identity. A raw pointer (TPtr, char* ...) or a value that is not
            a reference is reported, never mis-compiled (the old code turned *p into !p). }
          Result := LowerExpr(Node.Kid(0));
          if (Result = nil) or (Result.Desc = '') or not SdIsRef(Result.Desc) then
            Error('the dereference / address-of operator (* and &) is supported for class pointers only', Node);
          Exit;
        end;
        Result := TSdIrNode.Create(ikUn);
        Result.Text := Node.Text;
        Result.AddNode(LowerExpr(Node.Kid(0)));
        if (Node.Text = '-') and (Result.Kid(0).Desc = 'D') then Result.Desc := 'D'
        else Result.Desc := 'I';
      end;
    aPostfix:
      begin
        { x++ / x-- as a value: lower as (x) and leave the update to the statement form (documented limit) }
        Result := LowerExpr(Node.Kid(0));
      end;
    aBinary:
      begin
        Left := LowerExpr(Node.Kid(0));
        Right := LowerExpr(Node.Kid(1));
        { a Set<T>: '<<' and '>>' list/remove an element, '+' is the union, '-' the difference, '*' the intersection }
        if (Left <> nil) and (Left.Sym <> nil) and Left.Sym.IsSet then
        begin
          Result := SetOp(Node, Left, Right);
          if Result <> nil then Exit;
        end;
        { a member operator overload: if the left operand is a program class that declares the operator, rewrite
          'a OP b' into the member call 'a.$op(b)' }
        OpSym := Node.Text;
        if (Left <> nil) and SdIsRef(Left.Desc) and (FSem.FindClassByDesc(Left.Desc) <> nil) and
           ((OpSym = '+') or (OpSym = '-') or (OpSym = '*') or (OpSym = '/') or (OpSym = '%') or
            (OpSym = '==') or (OpSym = '!=') or (OpSym = '<') or (OpSym = '>') or
            (OpSym = '<=') or (OpSym = '>=')) then
        begin
          Sym := FSem.FindClassByDesc(Left.Desc).FindOperator(OpSym);
          if Sym <> nil then
          begin
            Result := TSdIrNode.Create(ikCallExpr);
            Result.Text := 'operator' + OpSym;
            Result.Sym := Sym;
            Result.Desc := Sym.Desc;
            Result.AddNode(Left);
            Result.AddNode(Right);
            Left := nil; Right := nil;
          end;
        end;
        if Result = nil then
        begin
          Result := TSdIrNode.Create(ikBin);
          Result.Text := Node.Text;
          if Left <> nil then Result.AddNode(Left) else Result.AddNode(LowerExpr(Node.Kid(0)));
          if Right <> nil then Result.AddNode(Right) else Result.AddNode(LowerExpr(Node.Kid(1)));
          { the result type: a comparison yields int (0/1); a string operand makes '+' a String concat; otherwise a
            double operand makes the arithmetic double, and everything else is int }
          if (Node.Text = '<') or (Node.Text = '>') or (Node.Text = '<=') or (Node.Text = '>=') or
             (Node.Text = '==') or (Node.Text = '!=') then
            Result.Desc := 'I'
          else if (Result.Kid(0).Desc = 'Ljava/lang/String;') or (Result.Kid(1).Desc = 'Ljava/lang/String;') then
            Result.Desc := 'Ljava/lang/String;'
          else if (Result.Kid(0).Desc = 'D') or (Result.Kid(1).Desc = 'D') then
            Result.Desc := 'D'
          else
            Result.Desc := 'I';
        end;
      end;
    aCast:
      begin
        Result := TSdIrNode.Create(ikCast);
        Result.Desc := TypeDesc(Node.Text);
        Result.AddNode(LowerExpr(Node.Kid(0)));
      end;
    aCall:
      begin
        Result := TSdIrNode.Create(ikCallExpr);
        Callee := Node.Kid(0);
        if Callee.Kind = aIdent then
        begin
          Name := Callee.Text;
          Sym := FSem.FindFunc(Name);
          if Sym = nil then Sym := FSem.FindExternalFunc(Name);   { a routine imported from the RTL/Pascal side }
          Result.Sym := Sym;
          Result.Text := Name;
          if Sym <> nil then Result.Desc := Sym.Desc;
        end
        else if Callee.Kind = aMember then
        begin
          { obj.method(args): an instance call; the receiver is the first lowered child }
          Result.Text := StripMember(Callee.Text);
          Recv := LowerExpr(Callee.Kid(0));
          { a Set<T>'s Contains(x): the bit (1 << x) is set - ((s >> x) & 1) != 0 }
          if (Recv <> nil) and (Recv.Sym <> nil) and Recv.Sym.IsSet and
             SameText(Result.Text, 'Contains') and (Node.Count > 1) and (Node.Kid(1).Count = 1) then
          begin
            Result.Free;
            R := BinNode('>>', Recv, LowerExpr(Node.Kid(1).Kid(0)), 'I');
            R := BinNode('&', R, IntNode(1), 'I');
            Result := BinNode('!=', R, IntNode(0), 'I');
            Exit;
          end;
          Result.AddNode(Recv);
          Result.Sym := FSem.FindMethodByName(Result.Text);
          if (Result.Sym = nil) and (Recv <> nil) then
          begin
            { an imported RTL class: resolve the method by the receiver's class descriptor }
            Args := nil;
            if Node.Count > 1 then Args := Node.Kid(1);
            if Args <> nil then ArgN := Args.Count else ArgN := 0;
            Result.Sym := FSem.FindExternalMethod(Recv.Desc, Result.Text, ArgN);
          end;
          if Result.Sym <> nil then Result.Desc := Result.Sym.Desc;
        end;
        Args := nil;
        if Node.Count > 1 then Args := Node.Kid(1);
        if Args <> nil then
          for I := 0 to Args.Count - 1 do
            Result.AddNode(LowerExpr(Args.Kid(I)));
      end;
    aTernary:
      begin
        { a ? b : c: report and lower the condition's value as a placeholder }
        Error('the conditional operator is not lowered yet', Node);
        Result := LowerExpr(Node.Kid(0));
      end;
  else
    Error('expression not lowered yet: ' + SdAstDescribe(Node), Node);
    Result := TSdIrNode.Create(ikConstInt);
    Result.IntValue := 0;
    Result.Desc := 'I';
  end;
  if (Result <> nil) then
  begin
    Result.Line := Node.Line;
    Result.Col := Node.Col;
  end;
end;

{ pipeline }

function SdCppLowerToIr(const Source, FileName, UnitName: string;
  out Prog: TSdIrProgram; out Errors: TStrings): Boolean;
begin
  Result := SdCppLowerToIrExt(Source, FileName, UnitName, nil, nil, nil, Prog, Errors);
end;

function SdCppLowerToIrExt(const Source, FileName, UnitName: string; ExtClasses, ExtFuncs, ExtModel: TStrings;
  out Prog: TSdIrProgram; out Errors: TStrings): Boolean;
var
  PP: TSdCppPreprocessor;
  Toks: TSdCppTokenArray;
  Stream: TSdCppTokenStream;
  Parser: TSdCppParser;
  Sem: TSdCppSem;
  Lowerer: TSdCppCompile;
  Root: TSdAstNode;
  ExtAll: TStringList;
  I, P: Integer;
  L, Nm, Ds: string;
begin
  Result := False;
  Prog := nil;
  Errors := TStringList.Create;
  { the model's classes must be known before the sem resolves a C++ class's base (in its constructor), so a
    TForm1 : public TForm resolves TForm to the imported RTL descriptor, not to a bare class name }
  ExtAll := TStringList.Create;
  if ExtClasses <> nil then ExtAll.AddStrings(ExtClasses);
  if ExtModel <> nil then
    for I := 0 to ExtModel.Count - 1 do
    begin
      L := ExtModel[I];
      if Copy(L, 1, 2) = 'C|' then
      begin
        Delete(L, 1, 2);                       { Name|Desc|Super }
        P := Pos('|', L);
        if P > 0 then Nm := Copy(L, 1, P - 1) else Nm := '';
        Delete(L, 1, P);
        P := Pos('|', L);
        if P > 0 then Ds := Copy(L, 1, P - 1) else Ds := L;
        if (Nm <> '') and (Ds <> '') and (ExtAll.IndexOfName(Nm) < 0) then ExtAll.Add(Nm + '=' + Ds);
      end;
    end;
  PP := TSdCppPreprocessor.Create;
  try
    PP.Define('ANDROID', '1');
    PP.Define('__ANDROID__', '1');
    { a C++Builder VCL program shell's words, so a Project1.cpp/Unit1.h written as C++Builder's templates parse:
      WinMain's WINAPI/HINSTANCE/LPSTR (Android has no Windows handle type) and the PACKAGE export macro. WINAPI on
      WinMain (the only place the template uses it) is int __stdcall, which the parser's return type + skipped
      calling convention take }
    PP.Define('WINAPI', 'int __stdcall');
    PP.Define('PACKAGE', '');
    PP.Define('HINSTANCE', 'int');
    PP.Define('LPSTR', 'char*');
    if not PP.Process(Source, FileName, Toks) then
    begin
      for I := 0 to PP.Errors.Count - 1 do Errors.Add(PP.Errors[I]);
      ExtAll.Free;
      Exit;
    end;
  finally
    PP.Free;
  end;
  Stream := TSdCppTokenStream.Create(Toks);
  try
    Parser := TSdCppParser.Create(Stream, FileName);
    try
      Root := Parser.ParseUnitRoot;
      try
        for I := 0 to Parser.Errors.Count - 1 do Errors.Add(Parser.Errors[I]);
        Sem := TSdCppSem.Create(Root, UnitName, ExtAll);
        Sem.SourceFile := ExtractFileName(FileName);
        Sem.ImportExternalFuncs(ExtFuncs);
        Sem.ImportExternalModel(ExtModel);
        ExtAll.Free;   { the sem has its own copy }
        try
          Lowerer := TSdCppCompile.Create(Root, Sem);
          try
            Prog := Lowerer.Lower;
            for I := 0 to Lowerer.Errors.Count - 1 do Errors.Add(Lowerer.Errors[I]);
            Result := (Errors.Count = 0) and (Prog <> nil);
          finally
            Lowerer.Free;
          end;
        finally
          { the program references the sem's symbols; keep it alive with the program }
          if not Result then Sem.Free;
        end;
      finally
        Root.Free;
      end;
    finally
      Parser.Free;
    end;
  finally
    Stream.Free;
  end;
end;

function SdCppBuildApk(const Source, FileName, UnitName, PackageName, OutApk, DebugKey: string;
  out Errors: TStrings): Boolean;
var
  Prog: TSdIrProgram;
  Sem: TSdCppSem;
  Dex: string;
  DexSize: Integer;
  GenErrs: TStrings;
  M: TApkManifest;
  Root: TAxmlNode;
  Entries: TApkEntries;
  Signer: TApkSigner;
  Apk: string;
  F: TFileStream;
  I: Integer;
begin
  Result := False;
  Errors := TStringList.Create;
  Prog := nil;
  if not SdCppLowerToIr(Source, FileName, UnitName, Prog, Errors) then Exit;
  try
    Sem := Prog.Sem;
    GenErrs := nil;
    if not SdDroidEmitDex(Prog, Dex, DexSize, GenErrs, PackageName) then
    begin
      for I := 0 to GenErrs.Count - 1 do Errors.Add(GenErrs[I]);
      GenErrs.Free;
      Exit;
    end;
    GenErrs.Free;
    M.Package := PackageName;
    M.VersionCode := 1;
    M.VersionName := '1.0';
    M.AppLabel := UnitName;
    M.MinSdk := 24;
    M.TargetSdk := 35;
    M.Debuggable := True;
    M.Activity := PackageName + '.Main';
    M.Permissions := '';
    M.Icon := False;
    Entries := nil;
    Root := ApkManifest(M);
    try
      AddApkEntry(Entries, 'AndroidManifest.xml', AxmlDocument(Root));
    finally
      Root.Free;
    end;
    AddApkEntry(Entries, 'classes.dex', Dex);
    Signer := ApkDebugSigner(DebugKey);
    try
      Apk := ApkBuild(Entries, Signer);
    finally
      Signer.Free;
    end;
    ForceDirectories(ExtractFileDir(ExpandFileName(OutApk)));
    F := TFileStream.Create(OutApk, fmCreate);
    try
      if Length(Apk) > 0 then F.WriteBuffer(Apk[1], Length(Apk));
    finally
      F.Free;
    end;
    Result := True;
  finally
    if Prog <> nil then
    begin
      Prog.Free;
      Sem.Free;
    end;
  end;
end;

end.
