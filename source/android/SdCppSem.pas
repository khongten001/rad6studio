unit SdCppSem;
{ C++ front end for Android programs, F3: semantic model over SdCppParse's tree. It maps C++Builder 6 type
  names to JVM descriptors, and collects the unit's classes (with their fields and methods), free functions and
  global variables into TSdSym symbols. SdDroidCpp lowers with these; SdDroidGen sees only SdDroidIr.

  Scope here is the subset the Android compiler accepts: int/long/float/double/bool/char, String/AnsiString,
  pointers and references (System.TPtr), class types (LClassName;), arrays. name mangling for overloads and
  const methods is minimal (a suffixed name) so methods stay distinct in the DEX. }

interface

uses
  SysUtils, Classes, SdCppParse, SdDroidIr;

type
  TSdCppScope = class
  private
    FNames: TStringList;   // item = Name, Objects[i] = its TSdSym
  public
    constructor Create;
    destructor Destroy; override;
    procedure Declare(Sym: TSdSym);
    function Find(const Name: string): TSdSym;
  end;

  TSdCppClass = class
  public
    Sym: TSdSym;           // the class itself (skClass)
    Fields: TList;         // TSdSym skField, in declaration order
    Methods: TList;        // TSdSym skMethod
    BaseDesc: string;      // the first base class's descriptor ('' -> java/lang/Object)
    IsValue: Boolean;      // struct/union: its values are copied on assignment, passing and returning
    constructor Create;
    destructor Destroy; override;
    function FindField(const Name: string): TSdSym;
    function FindMethod(const Name: string): TSdSym;
    { the method of this class with the given name and const-qualification (so a `f()` and a `f() const` lower to
      their own bodies); falls back to FindMethod when no exact match is found }
    function FindMethodConst(const Name: string; IsConst: Boolean): TSdSym;
    { the member operator for an operator symbol ('+', '==', '[]' ...), or nil }
    function FindOperator(const OpSym: string): TSdSym;
    { the destructor (~T -> $dtor), or nil }
    function FindDestructor: TSdSym;
    { the constructor (<init>), synthesised by the front end when the class has none - nil when the semantic pass
      has not run yet }
    function FindCtor: TSdSym;
  end;

  TSdCppSem = class
  private
    FRoot: TSdAstNode;
    FUnitName: string;
    FSourceFile: string;   // the source file's base name, for the DEX debug info (class SourceFile)
    FClasses: TList;       // TSdCppClass
    FFuncs: TList;         // TSdSym skMethod (free functions, and 'main')
    FGlobals: TList;       // TSdSym skStaticField (file-scope variables)
    FErrors: TStrings;
    FAnon: Integer;
    FExtDesc: TStringList;  // imported (RTL) classes: Name=Descriptor, so a C++ class can extend one
    FExtFuncs: TStringList; // imported routines: Name=Owner|JvmName|Proto|RetDesc
    FExtMethods: TStringList; // imported class methods: one 'OwnerDesc|JvmName|Proto' line each
    FExtSuper: TStringList;   // imported class ancestors: Desc=Super
    FExtGetters: TStringList; // imported properties' getters: 'OwnerDesc|Prop|Jvm|ProtoOrFieldDesc'
    FExtSetters: TStringList; // imported properties' setters: same shape
    FExtDefaults: TStringList; // imported default array properties: 'OwnerDesc|GetJvm|GetProto|PutJvm|PutProto'
    FPredefs: TStringList;    // predefined integer constants the RTL declares (colors, ...): Name=IntValue
    FConsts: TStringList;     // the program's own enum values: Name=IntValue
    FEnumTypes: TStringList;  // the program's enumeration type names (an enum-typed value is an int)
    FExtFuncSyms: TList;    // TSdSym made for external routines (freed with the sem)
    procedure Collect;
    procedure CollectClass(Node: TSdAstNode);
    procedure CollectEnum(Node: TSdAstNode);
    procedure CollectFunc(Node: TSdAstNode);
    procedure CollectGlobal(Node: TSdAstNode);
    function MangledName(const Name, Proto: string; IsConst: Boolean): string;
  public
    { ExtClasses (may be nil): 'Name=Descriptor' pairs of imported RTL classes, registered before the class bodies are
      collected so a C++ class can extend one }
    constructor Create(Root: TSdAstNode; const UnitName: string; ExtClasses: TStrings = nil);
    destructor Destroy; override;
    { the source file's base name (the DEX classes' SourceFile, for the debugger) }
    property SourceFile: string read FSourceFile write FSourceFile;
    { the descriptor of a C++ type given as declarator specs text (e.g. "int", "TForm1 *", "String") }
    function TypeDescOf(const Specs: string): string;
    function TypeKindOf(const Specs: string): TSdTypeKind;
    function FindClass(const Name: string): TSdCppClass;
    function FindClassByDesc(const Desc: string): TSdCppClass;
    function FindFunc(const Name: string): TSdSym;
    function FindGlobal(const Name: string): TSdSym;
    function FindField(const Name: string): TSdSym;        // across all classes
    function FindMethodByName(const Name: string): TSdSym; // across all classes
    { a class the C++ program imports from the RTL (already in the shared DEX): its C++ name and DEX descriptor }
    procedure RegisterExternalClass(const Name, Desc: string);
    function IsExternalClass(const Name: string): Boolean;
    { a routine the C++ program imports from the RTL/Pascal side (already in the shared DEX): its class descriptor,
      JVM name, prototype '(...)R' and return descriptor }
    procedure RegisterExternalFunc(const Name, Owner, JvmName, Proto, RetDesc: string);
    { add "Name=Owner|JvmName|Proto|RetDesc" lines (nil: none) }
    procedure ImportExternalFuncs(List: TStrings);
    function FindExternalFunc(const Name: string): TSdSym;
    { imported class methods from DumpModel lines (M|OwnerDesc|JvmName|Proto|Static) }
    procedure ImportExternalModel(Model: TStrings);
    { an imported class's method by owner descriptor and name with ArgCount parameters, or nil }
    function FindExternalMethod(const OwnerDesc, Name: string; ArgCount: Integer): TSdSym;
  { the Pascal class name of an imported class descriptor ('' when it is not one) }
  function ExternalClassPascalName(const Desc: string): string;
    { a symbol for an imported class (so 'new T' has a class), or nil if TypeName is not imported }
    function ExternalClassSym(const TypeName: string): TSdSym;
    { an imported class's property accessor (walking ancestors): the declaring class's descriptor, the accessor's JVM
      name and its proto '(...)R' (a routine) or field descriptor (a field). False when the property or that accessor is
      missing. }
    function FindExternalProp(const OwnerDesc, Prop: string; WantRead: Boolean;
      out DeclOwner, Jvm, Sig: string): Boolean;
    { a method symbol for an imported method (for a property's routine accessor) }
    function MakeExtMethod(const OwnerDesc, Jvm, Proto: string): TSdSym;
    { a field symbol for an imported field (for a property's field accessor) }
    function MakeExtField(const OwnerDesc, Jvm, Desc: string): TSdSym;
    { an imported class's default array property (Items[i], Strings[i]): its getter/setter JVM names and protos,
      walking ancestors. False when the class has none. }
    function FindExternalDefaultProp(const OwnerDesc: string;
      out GetJvm, GetProto, PutJvm, PutProto: string): Boolean;
    { an integer value the RTL declares as a constant (clBtnFace, ...), e.g. a .dfm's Color = clBtnFace; False if not one }
    function FindPredefConst(const Name: string; out Value: Int64): Boolean;
    // a value the program's own enumerations declare (enum A, B=5, C;), as an int constant; False if not one
    function FindConst(const Name: string; out Value: Int64): Boolean;
    { the descriptor for a class name: an imported (RTL) class's, else the standard 'L<name>;' }
    function ResolveClassDesc(const Name: string): string;
    { the program's class descriptor: the DEX name of the unit }
    function UnitClassDesc: string;
    property Errors: TStrings read FErrors;
    property Classes: TList read FClasses;
    property Funcs: TList read FFuncs;
    property Globals: TList read FGlobals;
  end;

{ the DEX descriptor of a simple C++ class name (no namespaces for now): 'TForm1' -> 'LTForm1;' }
function ClassDescOf(const Name: string): string;

implementation

function ClassDescOf(const Name: string): string;
begin
  if (Name <> '') and (Name[1] = 'L') and (Name[Length(Name)] = ';') then
    Result := Name
  else
    Result := 'L' + StringReplace(Name, '::', '/', [rfReplaceAll]) + ';';
end;

{ TSdCppScope }

constructor TSdCppScope.Create;
begin
  inherited Create;
  FNames := TStringList.Create;
  FNames.Sorted := True;
  FNames.Duplicates := dupIgnore;
  FNames.CaseSensitive := True;
end;

destructor TSdCppScope.Destroy;
begin
  FNames.Free;
  inherited Destroy;
end;

procedure TSdCppScope.Declare(Sym: TSdSym);
var
  I: Integer;
begin
  I := FNames.IndexOf(Sym.Name);
  if I >= 0 then
    FNames.Objects[I] := Sym
  else
  begin
    I := FNames.Add(Sym.Name);
    FNames.Objects[I] := Sym;
  end;
end;

function TSdCppScope.Find(const Name: string): TSdSym;
var
  I: Integer;
begin
  Result := nil;
  I := FNames.IndexOf(Name);
  if I >= 0 then
    Result := TSdSym(FNames.Objects[I]);
end;

{ TSdCppClass }

constructor TSdCppClass.Create;
begin
  inherited Create;
  Fields := TList.Create;
  Methods := TList.Create;
end;

destructor TSdCppClass.Destroy;
begin
  Fields.Free;
  Methods.Free;
  inherited Destroy;
end;

function TSdCppClass.FindField(const Name: string): TSdSym;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Fields.Count - 1 do
    if TSdSym(Fields[I]).Name = Name then begin Result := TSdSym(Fields[I]); Exit; end;
end;

function TSdCppClass.FindMethod(const Name: string): TSdSym;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Methods.Count - 1 do
    if TSdSym(Methods[I]).Name = Name then begin Result := TSdSym(Methods[I]); Exit; end;
end;

function TSdCppClass.FindMethodConst(const Name: string; IsConst: Boolean): TSdSym;
var
  I: Integer;
begin
  { prefer the exact const-qualification; a const sibling shares the name but carries IsConst }
  for I := 0 to Methods.Count - 1 do
    if (TSdSym(Methods[I]).Name = Name) and (TSdSym(Methods[I]).IsConst = IsConst) then
    begin Result := TSdSym(Methods[I]); Exit; end;
  Result := FindMethod(Name);
end;

function TSdCppClass.FindOperator(const OpSym: string): TSdSym;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Methods.Count - 1 do
    if SameText(TSdSym(Methods[I]).Name, 'operator' + OpSym) then
    begin Result := TSdSym(Methods[I]); Exit; end;
end;

function TSdCppClass.FindDestructor: TSdSym;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Methods.Count - 1 do
    if TSdSym(Methods[I]).JvmName = '$dtor' then begin Result := TSdSym(Methods[I]); Exit; end;
end;

function TSdCppClass.FindCtor: TSdSym;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Methods.Count - 1 do
    if TSdSym(Methods[I]).JvmName = '<init>' then begin Result := TSdSym(Methods[I]); Exit; end;
end;

{ TSdCppSem }

constructor TSdCppSem.Create(Root: TSdAstNode; const UnitName: string; ExtClasses: TStrings);
var
  I: Integer;
begin
  inherited Create;
  FRoot := Root;
  FUnitName := UnitName;
  FClasses := TList.Create;
  FFuncs := TList.Create;
  FGlobals := TList.Create;
  FErrors := TStringList.Create;
  FExtDesc := TStringList.Create;
  FExtFuncs := TStringList.Create;
  FExtMethods := TStringList.Create;
  FExtSuper := TStringList.Create;
  FExtGetters := TStringList.Create;
  FExtSetters := TStringList.Create;
  FExtDefaults := TStringList.Create;
  FPredefs := TStringList.Create;
  FConsts := TStringList.Create;
  FEnumTypes := TStringList.Create;
  { the color constants Graphics declares, which a .dfm's Color may name }
  FPredefs.Add('clBlack=0');
  FPredefs.Add('clMaroon=128');
  FPredefs.Add('clGreen=32768');
  FPredefs.Add('clOlive=32896');
  FPredefs.Add('clNavy=8388608');
  FPredefs.Add('clPurple=8388736');
  FPredefs.Add('clTeal=8421376');
  FPredefs.Add('clGray=8421504');
  FPredefs.Add('clSilver=12632256');
  FPredefs.Add('clRed=255');
  FPredefs.Add('clLime=65280');
  FPredefs.Add('clYellow=65535');
  FPredefs.Add('clBlue=16711680');
  FPredefs.Add('clFuchsia=16711935');
  FPredefs.Add('clAqua=16776960');
  FPredefs.Add('clWhite=16777215');
  FPredefs.Add('clNone=536870911');
  FPredefs.Add('clDefault=536870912');
  FPredefs.Add('clScrollBar=-16777216');
  FPredefs.Add('clBackground=-16777215');
  FPredefs.Add('clWindow=-16777211');
  FPredefs.Add('clWindowText=-16777208');
  FPredefs.Add('clBtnFace=-16777201');
  FPredefs.Add('clBtnText=-16777198');
  FPredefs.Add('clHighlight=-16777203');
  FPredefs.Add('clHighlightText=-16777202');
  FPredefs.Add('clGrayText=-16777199');
  FExtFuncSyms := TList.Create;
  if ExtClasses <> nil then
    for I := 0 to ExtClasses.Count - 1 do
      FExtDesc.Add(ExtClasses[I]);   { 'Name=Descriptor' - registered before Collect resolves bases }
  FAnon := 0;
  Collect;
end;

destructor TSdCppSem.Destroy;
var
  I: Integer;
begin
  for I := 0 to FClasses.Count - 1 do
  begin
    { the class's syms are freed here; field/method syms too }
    FreeAndNil(TSdCppClass(FClasses[I]).Sym);
    while TSdCppClass(FClasses[I]).Fields.Count > 0 do
    begin
      TSdSym(TSdCppClass(FClasses[I]).Fields[0]).Free;
      TSdCppClass(FClasses[I]).Fields.Delete(0);
    end;
    while TSdCppClass(FClasses[I]).Methods.Count > 0 do
    begin
      TSdSym(TSdCppClass(FClasses[I]).Methods[0]).Free;
      TSdCppClass(FClasses[I]).Methods.Delete(0);
    end;
    TSdCppClass(FClasses[I]).Free;
  end;
  while FFuncs.Count > 0 do begin TSdSym(FFuncs[0]).Free; FFuncs.Delete(0); end;
  while FGlobals.Count > 0 do begin TSdSym(FGlobals[0]).Free; FGlobals.Delete(0); end;
  FClasses.Free;
  FFuncs.Free;
  FGlobals.Free;
  FErrors.Free;
  FExtDesc.Free;
  FExtFuncs.Free;
  FExtMethods.Free;
  FExtSuper.Free;
  FExtGetters.Free;
  FExtSetters.Free;
  FExtDefaults.Free;
  FPredefs.Free;
  FConsts.Free;
  FEnumTypes.Free;
  for I := 0 to FExtFuncSyms.Count - 1 do TSdSym(FExtFuncSyms[I]).Free;
  FExtFuncSyms.Free;
  inherited Destroy;
end;

function TSdCppSem.UnitClassDesc: string;
begin
  Result := ClassDescOf(FUnitName);
end;

procedure TSdCppSem.RegisterExternalClass(const Name, Desc: string);
begin
  FExtDesc.Values[Name] := Desc;
end;

function TSdCppSem.IsExternalClass(const Name: string): Boolean;
begin
  Result := FExtDesc.IndexOfName(Name) >= 0;
end;

procedure TSdCppSem.RegisterExternalFunc(const Name, Owner, JvmName, Proto, RetDesc: string);
begin
  FExtFuncs.Values[Name] := Owner + '|' + JvmName + '|' + Proto + '|' + RetDesc;
end;

procedure TSdCppSem.ImportExternalFuncs(List: TStrings);
var
  I: Integer;
begin
  if List = nil then Exit;
  for I := 0 to List.Count - 1 do
    if Trim(List[I]) <> '' then FExtFuncs.Add(Trim(List[I]));
end;

procedure SplitAll(const S: string; Parts: TStrings);
var
  P: Integer;
  W: string;
begin
  Parts.Clear;
  W := S;
  while True do
  begin
    P := Pos('|', W);
    if P = 0 then begin Parts.Add(W); Break; end;
    Parts.Add(Copy(W, 1, P - 1));
    Delete(W, 1, P);
  end;
end;

{ the parameters of a proto '(...)R', as JVM descriptors }
procedure ProtoParams(const Proto: string; Into: TStrings);
var
  I: Integer;
  D: string;
begin
  Into.Clear;
  if (Proto = '') or (Proto[1] <> '(') then Exit;
  I := 2;
  while (I <= Length(Proto)) and (Proto[I] <> ')') do
  begin
    case Proto[I] of
      'L': begin D := 'L'; Inc(I); while (I <= Length(Proto)) and (Proto[I] <> ';') do begin D := D + Proto[I]; Inc(I); end; D := D + ';'; Inc(I); end;
      '[': begin D := '['; Inc(I); if (I <= Length(Proto)) and (Proto[I] = 'L') then begin D := D + 'L'; Inc(I); while (I <= Length(Proto)) and (Proto[I] <> ';') do begin D := D + Proto[I]; Inc(I); end; D := D + ';'; Inc(I); end else begin D := D + Proto[I]; Inc(I); end; end;
    else
      D := Proto[I]; Inc(I);
    end;
    Into.Add(D);
  end;
end;

procedure TSdCppSem.ImportExternalModel(Model: TStrings);
var
  I: Integer;
  Line, Kind, Name, Desc, Super, Jvm, Proto: string;
  Parts: TStringList;
begin
  if Model = nil then Exit;
  Parts := TStringList.Create;
  try
    for I := 0 to Model.Count - 1 do
    begin
      Line := Trim(Model[I]);
      if Line = '' then Continue;
      Kind := Copy(Line, 1, Pos('|', Line) - 1);
      if Kind = 'C' then
      begin
        { C|Name|Desc|Super }
        Parts.Clear;
        SplitAll(Line, Parts);
        if Parts.Count >= 3 then RegisterExternalClass(Parts[1], Parts[2]);
        if Parts.Count >= 4 then FExtSuper.Values[Parts[2]] := Parts[3];
      end
      else if Kind = 'M' then
      begin
        { M|OwnerDesc|JvmName|Proto|Static }
        Parts.Clear;
        SplitAll(Line, Parts);
        if Parts.Count >= 4 then FExtMethods.Add(Parts[1] + '|' + Parts[2] + '|' + Parts[3]);
      end
      else if Kind = 'G' then
      begin
        { G|OwnerDesc|Prop|PropDesc|Jvm|ProtoOrFieldDesc }
        Parts.Clear;
        SplitAll(Line, Parts);
        if Parts.Count >= 6 then FExtGetters.Add(Parts[1] + '|' + Parts[2] + '|' + Parts[4] + '|' + Parts[5]);
      end
      else if Kind = 'S' then
      begin
        { S|OwnerDesc|Prop|PropDesc|Jvm|ProtoOrFieldDesc }
        Parts.Clear;
        SplitAll(Line, Parts);
        if Parts.Count >= 6 then FExtSetters.Add(Parts[1] + '|' + Parts[2] + '|' + Parts[4] + '|' + Parts[5]);
      end
      else if Kind = 'D' then
      begin
        { D|OwnerDesc|GetJvm|GetProto|PutJvm|PutProto (the last two may be empty) }
        Parts.Clear;
        SplitAll(Line, Parts);
        if Parts.Count >= 4 then
        begin
          while Parts.Count < 6 do Parts.Add('');
          FExtDefaults.Add(Parts[1] + '|' + Parts[2] + '|' + Parts[3] + '|' + Parts[4] + '|' + Parts[5]);
        end;
      end;
    end;
  finally
    Parts.Free;
  end;
end;

function TSdCppSem.ExternalClassPascalName(const Desc: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to FExtDesc.Count - 1 do
    if SameText(FExtDesc.Values[FExtDesc.Names[I]], Desc) then
    begin
      Result := FExtDesc.Names[I];
      Exit;
    end;
end;

function TSdCppSem.FindExternalMethod(const OwnerDesc, Name: string; ArgCount: Integer): TSdSym;
var
  I: Integer;
  Line, Owner, Jvm, Proto, Ret, Cur, DeclOwner, MatchedJvm: string;
  P: Integer;
  Params: TStringList;
  Matched: string;
  Found: Boolean;
begin
  Result := nil;
  Matched := '';
  MatchedJvm := '';
  DeclOwner := '';
  Params := TStringList.Create;
  try
    { walk the class and its imported ancestors: a C++ class starts at its (imported) base }
    Cur := OwnerDesc;
    if (Cur <> '') and (FindClassByDesc(Cur) <> nil) then
      Cur := FindClassByDesc(Cur).BaseDesc;
    while Cur <> '' do
    begin
      Found := False;
      for I := 0 to FExtMethods.Count - 1 do
      begin
        Line := FExtMethods[I];
        P := Pos('|', Line);
        Owner := Copy(Line, 1, P - 1);
        if Owner <> Cur then Continue;
        Delete(Line, 1, P);
        P := Pos('|', Line);
        Jvm := Copy(Line, 1, P - 1);
        Proto := Copy(Line, P + 1, MaxInt);
        if not SameText(Jvm, Name) then
        begin
          { a method a descendant declares again without 'override' is mangled with that class's name -
            'Show$TCustomForm' - and the C++ call by its name binds to it, as the Pascal compiler's does
            (a call to the ancestor's Show()V would run the ancestor's code instead) }
          if not SameText(Jvm, Name + '$' + ExternalClassPascalName(Cur)) then Continue;
        end;
        ProtoParams(Proto, Params);
        if Params.Count <> ArgCount then Continue;
        Matched := Proto;
        MatchedJvm := Jvm;
        DeclOwner := Cur;
        Found := True;
        Break;
      end;
      if Found then Break;
      if FExtSuper.IndexOfName(Cur) >= 0 then Cur := FExtSuper.Values[Cur] else Cur := '';
    end;
  finally
    Params.Free;
  end;
  if Matched = '' then Exit;
  Ret := '';
  P := Pos(')', Matched);
  if P > 0 then Ret := Copy(Matched, P + 1, MaxInt);
  Result := TSdSym.Create(skMethod, Name, Ret);
  Result.Owner := DeclOwner;
  Result.JvmName := MatchedJvm;
  Result.Proto := Matched;
  Result.IsStatic := False;
  FExtFuncSyms.Add(Result);
end;

function TSdCppSem.ExternalClassSym(const TypeName: string): TSdSym;
begin
  Result := nil;
  if FExtDesc.IndexOfName(TypeName) < 0 then Exit;
  Result := TSdSym.Create(skClass, TypeName, FExtDesc.Values[TypeName]);
  FExtFuncSyms.Add(Result);
end;

function RetOf(const Proto: string): string;
var P: Integer;
begin
  P := Pos(')', Proto);
  if P > 0 then Result := Copy(Proto, P + 1, MaxInt) else Result := '';
end;

function TSdCppSem.MakeExtMethod(const OwnerDesc, Jvm, Proto: string): TSdSym;
begin
  Result := TSdSym.Create(skMethod, Jvm, RetOf(Proto));
  Result.Owner := OwnerDesc;
  Result.JvmName := Jvm;
  Result.Proto := Proto;
  Result.IsStatic := False;
  FExtFuncSyms.Add(Result);
end;

function TSdCppSem.MakeExtField(const OwnerDesc, Jvm, Desc: string): TSdSym;
begin
  Result := TSdSym.Create(skField, Jvm, Desc);
  Result.Owner := OwnerDesc;
  Result.JvmName := Jvm;
  Result.IsStatic := False;
  FExtFuncSyms.Add(Result);
end;

function TSdCppSem.FindExternalDefaultProp(const OwnerDesc: string;
  out GetJvm, GetProto, PutJvm, PutProto: string): Boolean;
var
  Cur: string;
  I, P: Integer;
  Line, Owner, A, B, C, D: string;
begin
  Result := False;
  GetJvm := ''; GetProto := ''; PutJvm := ''; PutProto := '';
  Cur := OwnerDesc;
  { a C++ class of the program: start from its imported base }
  if (Cur <> '') and (FindClassByDesc(Cur) <> nil) then Cur := FindClassByDesc(Cur).BaseDesc;
  while Cur <> '' do
  begin
    for I := 0 to FExtDefaults.Count - 1 do
    begin
      Line := FExtDefaults[I];
      P := Pos('|', Line); Owner := Copy(Line, 1, P - 1);
      if Owner <> Cur then Continue;
      Delete(Line, 1, P);                       { GetJvm|GetProto|PutJvm|PutProto }
      P := Pos('|', Line); A := Copy(Line, 1, P - 1); Delete(Line, 1, P);   { GetJvm }
      P := Pos('|', Line); B := Copy(Line, 1, P - 1); Delete(Line, 1, P);   { GetProto }
      P := Pos('|', Line); C := Copy(Line, 1, P - 1); Delete(Line, 1, P);   { PutJvm }
      D := Line;                                                            { PutProto }
      GetJvm := A; GetProto := B; PutJvm := C; PutProto := D;
      Result := True;
      Exit;
    end;
    if FExtSuper.IndexOfName(Cur) >= 0 then Cur := FExtSuper.Values[Cur] else Cur := '';
  end;
end;

function TSdCppSem.FindPredefConst(const Name: string; out Value: Int64): Boolean;
var
  I, P: Integer;
  S: string;
begin
  Result := False;
  Value := 0;
  I := FPredefs.IndexOfName(Name);
  if I >= 0 then
  begin
    S := FPredefs[I];
    P := Pos('=', S);
    if P > 0 then Value := StrToInt64Def(Copy(S, P + 1, MaxInt), 0);
    Result := True;
  end;
end;

function TSdCppSem.FindConst(const Name: string; out Value: Int64): Boolean;
var
  I, P: Integer;
  S: string;
begin
  Result := False;
  Value := 0;
  I := FConsts.IndexOfName(Name);
  if I >= 0 then
  begin
    S := FConsts[I];
    P := Pos('=', S);
    if P > 0 then Value := StrToInt64Def(Copy(S, P + 1, MaxInt), 0);
    Result := True;
  end;
end;

function TSdCppSem.FindExternalProp(const OwnerDesc, Prop: string; WantRead: Boolean;
  out DeclOwner, Jvm, Sig: string): Boolean;
var
  Cur: string;
  List: TStringList;
  I, P: Integer;
  Line, O, Pr: string;
begin
  Result := False;
  DeclOwner := ''; Jvm := ''; Sig := '';
  if WantRead then List := FExtGetters else List := FExtSetters;
  Cur := OwnerDesc;
  { a C++ class of the program has no properties of its own here: start from its (imported) base }
  if (Cur <> '') and (FindClassByDesc(Cur) <> nil) then
    Cur := FindClassByDesc(Cur).BaseDesc;
  while (Cur <> '') do
  begin
    for I := 0 to List.Count - 1 do
    begin
      Line := List[I];
      P := Pos('|', Line); O := Copy(Line, 1, P - 1);
      if O <> Cur then Continue;
      Delete(Line, 1, P);
      P := Pos('|', Line); Pr := Copy(Line, 1, P - 1);
      if not SameText(Pr, Prop) then Continue;
      Delete(Line, 1, P);
      P := Pos('|', Line); Jvm := Copy(Line, 1, P - 1); Sig := Copy(Line, P + 1, MaxInt);
      DeclOwner := Cur;
      Result := True;
      Exit;
    end;
    if FExtSuper.IndexOfName(Cur) >= 0 then Cur := FExtSuper.Values[Cur] else Cur := '';
  end;
end;

procedure SplitBar(const S: string; out A, B, C, D: string);
var
  W: string;
  P: Integer;
begin
  W := S;
  P := Pos('|', W); A := Copy(W, 1, P - 1); Delete(W, 1, P);
  P := Pos('|', W); B := Copy(W, 1, P - 1); Delete(W, 1, P);
  P := Pos('|', W); C := Copy(W, 1, P - 1); Delete(W, 1, P);
  D := W;
end;

function TSdCppSem.FindExternalFunc(const Name: string): TSdSym;
var
  Owner, Jvm, Proto, Ret: string;
begin
  Result := nil;
  if FExtFuncs.IndexOfName(Name) < 0 then Exit;
  SplitBar(FExtFuncs.Values[Name], Owner, Jvm, Proto, Ret);
  Result := TSdSym.Create(skMethod, Name, Ret);
  Result.Owner := Owner;
  Result.JvmName := Jvm;
  Result.Proto := Proto;
  Result.IsStatic := True;
  FExtFuncSyms.Add(Result);
end;

function TSdCppSem.ResolveClassDesc(const Name: string): string;
begin
  if FExtDesc.IndexOfName(Name) >= 0 then Result := FExtDesc.Values[Name]
  else Result := ClassDescOf(Name);
end;

function TSdCppSem.TypeKindOf(const Specs: string): TSdTypeKind;
var
  S, Word, Rest, Acc: string;
  P: Integer;
begin
  S := LowerCase(Trim(Specs));
  { drop declaration qualifiers that are not part of the type, e.g. 'virtual int', 'static int', 'const char' }
  Acc := '';
  Rest := S;
  while Rest <> '' do
  begin
    P := Pos(' ', Rest);
    if P = 0 then begin Word := Rest; Rest := ''; end
    else begin Word := Copy(Rest, 1, P - 1); Delete(Rest, 1, P); end;
    if Word = '' then Continue;
    if (Word = 'virtual') or (Word = 'static') or (Word = 'inline') or (Word = 'explicit') or
       (Word = 'friend') or (Word = 'extern') or (Word = 'mutable') or (Word = 'register') or
       (Word = 'volatile') or (Word = 'const') then Continue;
    if Acc = '' then Acc := Word else Acc := Acc + ' ' + Word;
  end;
  S := Acc;
  if (Pos('*', S) > 0) or (Pos('&', S) > 0) or (Pos('ptr', S) > 0) then begin Result := tyPointer; Exit; end;
  if (S = 'int') or (S = 'unsigned') or (S = 'unsigned int') or (S = 'signed') or (S = 'signed int') or
     (S = 'long') or (S = 'long int') or (S = 'unsigned long') or (S = 'short') or (S = 'unsigned short') then
    Result := tyInt
  else if (S = 'char') or (S = 'unsigned char') or (S = 'signed char') or (S = 'wchar_t') then Result := tyChar
  else if S = 'bool' then Result := tyBool
  else if (S = 'double') or (S = 'long double') then Result := tyDouble
  { the runtime's date/time types are a Double (System.pas: TDateTime = type Double) }
  else if (S = 'tdatetime') or (S = 'tdate') or (S = 'ttime') then Result := tyDouble
  else if (S = 'float') then Result := tyFloat
  else if (S = '__int64') or (S = 'long long') or (S = 'unsigned __int64') then Result := tyLong
  else if (S = 'void') then Result := tyVoid
  else if (S = 'string') or (S = 'ansistring') or (S = 'unicodestring') or (S = 'widestring') then Result := tyString
  else if (S = 'tobject') or (S = 'tcomponent') then Result := tyObject
  else if FEnumTypes.IndexOf(Trim(S)) >= 0 then Result := tyInt   { an enumeration-typed value is an int }
  else Result := tyObject; { a class type }
end;

function TSdCppSem.TypeDescOf(const Specs: string): string;
var
  K: TSdTypeKind;
  S, Inner: string;
  P: Integer;
begin
  { a container: Set<E> is a set kept in an int (an element is a bit, as the Pascal side's small sets are a long);
    DynamicArray<E> is a Java array }
  S := Trim(Specs);
  if SameText(Copy(S, 1, 4), 'Set<') then
  begin
    Result := 'I';
    Exit;
  end;
  if SameText(Copy(S, 1, 13), 'DynamicArray<') then
  begin
    Inner := Trim(Copy(S, 14, MaxInt));
    P := Length(Inner);
    while (P > 0) and (Inner[P] <> '>') do Dec(P);
    if P > 0 then Inner := Trim(Copy(Inner, 1, P - 1));
    Result := '[' + TypeDescOf(Inner);
    Exit;
  end;
  K := TypeKindOf(Specs);
  case K of
    tyInt: Result := 'I';
    tyChar: Result := 'C';
    tyBool: Result := 'Z';
    tyDouble: Result := 'D';
    tyFloat: Result := 'F';
    tyLong: Result := 'J';
    tyVoid: Result := 'V';
    tyString: Result := 'Ljava/lang/String;';
    tyPointer:
      begin
        { a pointer/reference to a user class is that class's reference (so a thrown exception keeps its class);
          any other pointer is the generic TPtr }
        S := Trim(Specs);
        while (S <> '') and (S[Length(S)] in ['*', '&', ' ']) do Delete(S, Length(S), 1);
        if (S <> '') and ((FindClass(S) <> nil) or IsExternalClass(S)) then Result := ResolveClassDesc(S)
        else Result := 'Lsystem/TPtr;';
      end;
  else
    begin
      { an object type: its class descriptor, if the specs name a class; else Object }
      S := Trim(Specs);
      while (S <> '') and (S[Length(S)] in ['*', '&', ' ']) do Delete(S, Length(S), 1);
      if (S <> '') and IsExternalClass(S) then Result := ResolveClassDesc(S)
      else if S <> '' then Result := ClassDescOf(S)
      else Result := 'Ljava/lang/Object;';
    end;
  end;
end;

function TSdCppSem.FindClass(const Name: string): TSdCppClass;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FClasses.Count - 1 do
    if SameText(TSdCppClass(FClasses[I]).Sym.Name, Name) then begin Result := TSdCppClass(FClasses[I]); Exit; end;
end;

function TSdCppSem.FindClassByDesc(const Desc: string): TSdCppClass;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FClasses.Count - 1 do
    if TSdCppClass(FClasses[I]).Sym.Desc = Desc then begin Result := TSdCppClass(FClasses[I]); Exit; end;
end;

function TSdCppSem.FindFunc(const Name: string): TSdSym;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FFuncs.Count - 1 do
    if TSdSym(FFuncs[I]).Name = Name then begin Result := TSdSym(FFuncs[I]); Exit; end;
end;

function TSdCppSem.FindGlobal(const Name: string): TSdSym;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FGlobals.Count - 1 do
    if TSdSym(FGlobals[I]).Name = Name then begin Result := TSdSym(FGlobals[I]); Exit; end;
end;

function TSdCppSem.FindField(const Name: string): TSdSym;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FClasses.Count - 1 do
  begin
    Result := TSdCppClass(FClasses[I]).FindField(Name);
    if Result <> nil then Exit;
  end;
end;

function TSdCppSem.FindMethodByName(const Name: string): TSdSym;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FClasses.Count - 1 do
  begin
    Result := TSdCppClass(FClasses[I]).FindMethod(Name);
    if Result <> nil then Exit;
  end;
end;

function TSdCppSem.MangledName(const Name, Proto: string; IsConst: Boolean): string;
begin
  Result := Name;
  if IsConst then Result := Result + '$c';
end;

{ the DEX name of a member operator, from its source name 'operator<sym>' (a fixed set) }
function OperatorJvm(const Name: string): string;
begin
  Result := Name;
  if SameText(Name, 'operator+') then Result := '$add'
  else if SameText(Name, 'operator-') then Result := '$sub'
  else if SameText(Name, 'operator*') then Result := '$mul'
  else if SameText(Name, 'operator/') then Result := '$div'
  else if SameText(Name, 'operator%') then Result := '$mod'
  else if SameText(Name, 'operator==') then Result := '$eq'
  else if SameText(Name, 'operator!=') then Result := '$ne'
  else if SameText(Name, 'operator<') then Result := '$lt'
  else if SameText(Name, 'operator>') then Result := '$gt'
  else if SameText(Name, 'operator<=') then Result := '$le'
  else if SameText(Name, 'operator>=') then Result := '$ge'
  else if SameText(Name, 'operator[]') then Result := '$index'
  else if SameText(Name, 'operator()') then Result := '$call';
end;

procedure TSdCppSem.Collect;
var
  I: Integer;
  N: TSdAstNode;
begin
  for I := 0 to FRoot.Count - 1 do
  begin
    N := FRoot.Kid(I);
    case N.Kind of
      aClass: CollectClass(N);
      aFunc: CollectFunc(N);
      aVarDecl: CollectGlobal(N);
      aEnum: CollectEnum(N);
    end;
  end;
end;

{ an enumeration's values as int constants: the first 0, then each the previous + 1, or the value an explicit '= expr'
  gives when it is a plain integer literal. A class-scoped enum's values go to the same table (their class scope is not
  modelled). }
procedure TSdCppSem.CollectEnum(Node: TSdAstNode);
var
  I: Integer;
  V: TSdAstNode;
  Next: Int64;
begin
  if (Node.Text <> '') and (FEnumTypes.IndexOf(Node.Text) < 0) then FEnumTypes.Add(Node.Text);
  Next := 0;
  for I := 0 to Node.Count - 1 do
  begin
    V := Node.Kid(I);
    if V.Kind <> aEnumValue then Continue;
    if (V.Count > 0) and (V.Kid(0) <> nil) and (V.Kid(0).Kind = aInt) then
      Next := V.Kid(0).IntValue;
    if FConsts.IndexOfName(V.Text) < 0 then
      FConsts.Add(V.Text + '=' + IntToStr(Next));
    Inc(Next);
  end;
end;

procedure TSdCppSem.CollectClass(Node: TSdAstNode);
var
  C: TSdCppClass;
  I, J: Integer;
  M: TSdAstNode;
  Sym: TSdSym;
  S, BaseName: string;
begin
  C := TSdCppClass.Create;
  C.Sym := TSdSym.Create(skClass, Node.Text, ClassDescOf(Node.Text));
  C.BaseDesc := 'Ljava/lang/Object;';
  C.IsValue := SameText(Node.StrValue, 'struct') or SameText(Node.StrValue, 'union');
  { registered before its members are collected, so a member's own type that names this class (TNode *Next in TNode)
    resolves to the class's descriptor, not to a generic TPtr }
  FClasses.Add(C);
  for I := 0 to Node.Count - 1 do
  begin
    M := Node.Kid(I);
    if M.Kind = aClass then
    begin
      { a base marker node: Text 'base:access:Name' }
      S := M.Text;
      if (Length(S) > 5) and (Copy(S, 1, 5) = 'base:') then
      begin
        Delete(S, 1, 5);                       { access:Name }
        BaseName := S;
        if Pos(':', S) > 0 then Delete(BaseName, 1, Pos(':', S));
        if BaseName <> '' then C.BaseDesc := ResolveClassDesc(BaseName);
      end;
    end
    else if (M.Kind = aField) and (M.Text <> 'property') then
    begin
      Sym := TSdSym.Create(skField, M.Text, TypeDescOf(M.StrValue));
      Sym.IsSet := SameText(Copy(Trim(M.StrValue), 1, 4), 'Set<');
      Sym.Owner := C.Sym.Desc;
      Sym.Slot := C.Fields.Count;
      C.Fields.Add(Sym);
    end
    else if M.Kind = aEnum then
      CollectEnum(M)   { a class-scoped enum: its values are int constants }
    else if M.Kind = aFunc then
    begin
      Sym := TSdSym.Create(skMethod, M.Text, 'V');
      Sym.Owner := C.Sym.Desc;
      Sym.IsConst := (M.IntValue and 1) <> 0;
      Sym.IsAbstract := (M.IntValue and 2) <> 0;
      if SameText(M.Text, Node.Text) and not Sym.IsConst then
      begin
        { a constructor: <init>, returns void }
        Sym.JvmName := '<init>';
        Sym.Desc := 'V';
        Sym.IsStatic := False;
      end
      else
      begin
        Sym.IsStatic := False;
        if (Length(M.Text) > 1) and (Copy(M.Text, 1, 1) = '~') then
        begin
          { a destructor returns void (its type text is empty, which TypeDescOf would otherwise read as Object) }
          Sym.JvmName := '$dtor';
          Sym.Desc := 'V';
        end
        else
        begin
          if (Length(M.Text) > 8) and (Copy(M.Text, 1, 8) = 'operator') then
            Sym.JvmName := OperatorJvm(M.Text)
          else
            Sym.JvmName := M.Text;
          Sym.Desc := TypeDescOf(M.StrValue);
          if Sym.Desc = '' then Sym.Desc := 'V';
        end;
      end;
      C.Methods.Add(Sym);
    end;
  end;
  { a const member function whose name is also used by a non-const one is mangled to name$c, so the two JVM methods do
    not collide; a const method with no non-const sibling keeps its plain name and so stays callable }
  for I := 0 to C.Methods.Count - 1 do
  begin
    Sym := TSdSym(C.Methods[I]);
    if Sym.IsConst and (Sym.JvmName <> '<init>') then
    begin
      J := 0;
      while (J < C.Methods.Count) and
            not ((J <> I) and (TSdSym(C.Methods[J]).Name = Sym.Name) and not TSdSym(C.Methods[J]).IsConst) do
        Inc(J);
      if J < C.Methods.Count then Sym.JvmName := MangledName(Sym.Name, Sym.Proto, True);
    end;
  end;
end;

procedure TSdCppSem.CollectFunc(Node: TSdAstNode);
var
  Sym: TSdSym;
  C: TSdCppClass;
begin
  if Node.OwnerName <> '' then
  begin
    { an out-of-class definition (TForm1::TForm1, TForm1::Button1Click): its method symbol is the header class
      declaration's; the definition's body is lowered onto it (LowerUnit). Add the method only if the class has no
      declaration of it, so a single .h/.cpp pair names each method once. }
    C := FindClass(Node.OwnerName);
    if (C <> nil) and (C.FindMethod(Node.Text) = nil) then
    begin
      Sym := TSdSym.Create(skMethod, Node.Text, TypeDescOf(Node.StrValue));
      if Sym.Desc = '' then Sym.Desc := 'V';
      Sym.Owner := C.Sym.Desc;
      Sym.IsStatic := False;
      if SameText(Node.Text, C.Sym.Name) then Sym.JvmName := '<init>' else Sym.JvmName := Node.Text;
      Sym.Slot := -1;
      C.Methods.Add(Sym);
    end;
    Exit;
  end;
  Sym := TSdSym.Create(skMethod, Node.Text, TypeDescOf(Node.StrValue));
  if Sym.Desc = '' then Sym.Desc := 'V';
  Sym.Owner := UnitClassDesc;
  Sym.JvmName := Node.Text;
  Sym.IsStatic := True;
  Sym.Slot := -1;
  FFuncs.Add(Sym);
end;

procedure TSdCppSem.CollectGlobal(Node: TSdAstNode);
var
  Sym: TSdSym;
  I: Integer;
begin
  { an extern declaration and the definition (a merged translation unit) name one global: the first collected wins }
  for I := 0 to FGlobals.Count - 1 do
    if SameText(TSdSym(FGlobals[I]).Name, Node.Text) then Exit;
  Sym := TSdSym.Create(skStaticField, Node.Text, TypeDescOf(Node.StrValue));
  Sym.Owner := UnitClassDesc;
  Sym.Slot := FGlobals.Count;
  Sym.IsSet := SameText(Copy(Trim(Node.StrValue), 1, 4), 'Set<');
  FGlobals.Add(Sym);
end;

end.
