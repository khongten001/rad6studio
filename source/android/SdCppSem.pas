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
    constructor Create;
    destructor Destroy; override;
    function FindField(const Name: string): TSdSym;
    function FindMethod(const Name: string): TSdSym;
  end;

  TSdCppSem = class
  private
    FRoot: TSdAstNode;
    FUnitName: string;
    FClasses: TList;       // TSdCppClass
    FFuncs: TList;         // TSdSym skMethod (free functions, and 'main')
    FGlobals: TList;       // TSdSym skStaticField (file-scope variables)
    FErrors: TStrings;
    FAnon: Integer;
    FExtDesc: TStringList;  // imported (RTL) classes: Name=Descriptor, so a C++ class can extend one
    FExtFuncs: TStringList; // imported routines: Name=Owner|JvmName|Proto|RetDesc
    FExtFuncSyms: TList;    // TSdSym made for external routines (freed with the sem)
    procedure Collect;
    procedure CollectClass(Node: TSdAstNode);
    procedure CollectFunc(Node: TSdAstNode);
    procedure CollectGlobal(Node: TSdAstNode);
    function MangledName(const Name, Proto: string; IsConst: Boolean): string;
  public
    { ExtClasses (may be nil): 'Name=Descriptor' pairs of imported RTL classes, registered before the class bodies are
      collected so a C++ class can extend one }
    constructor Create(Root: TSdAstNode; const UnitName: string; ExtClasses: TStrings = nil);
    destructor Destroy; override;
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
  S: string;
begin
  S := LowerCase(Trim(Specs));
  if (Pos('*', S) > 0) or (Pos('&', S) > 0) or (Pos('ptr', S) > 0) then begin Result := tyPointer; Exit; end;
  if (S = 'int') or (S = 'unsigned') or (S = 'unsigned int') or (S = 'signed') or (S = 'signed int') or
     (S = 'long') or (S = 'long int') or (S = 'unsigned long') or (S = 'short') or (S = 'unsigned short') then
    Result := tyInt
  else if (S = 'char') or (S = 'unsigned char') or (S = 'signed char') then Result := tyChar
  else if S = 'bool' then Result := tyBool
  else if (S = 'double') or (S = 'long double') then Result := tyDouble
  else if (S = 'float') then Result := tyFloat
  else if (S = '__int64') or (S = 'long long') or (S = 'unsigned __int64') then Result := tyLong
  else if (S = 'void') then Result := tyVoid
  else if (S = 'string') or (S = 'ansistring') or (S = 'unicodestring') or (S = 'widestring') then Result := tyString
  else if (S = 'tobject') or (S = 'tcomponent') then Result := tyObject
  else Result := tyObject; { a class type }
end;

function TSdCppSem.TypeDescOf(const Specs: string): string;
var
  K: TSdTypeKind;
  S: string;
begin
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
    end;
  end;
end;

procedure TSdCppSem.CollectClass(Node: TSdAstNode);
var
  C: TSdCppClass;
  I: Integer;
  M: TSdAstNode;
  Sym: TSdSym;
  S, BaseName: string;
begin
  C := TSdCppClass.Create;
  C.Sym := TSdSym.Create(skClass, Node.Text, ClassDescOf(Node.Text));
  C.BaseDesc := 'Ljava/lang/Object;';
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
      Sym.Owner := C.Sym.Desc;
      Sym.Slot := C.Fields.Count;
      C.Fields.Add(Sym);
    end
    else if M.Kind = aFunc then
    begin
      Sym := TSdSym.Create(skMethod, M.Text, 'V');
      Sym.Owner := C.Sym.Desc;
      if SameText(M.Text, Node.Text) then
      begin
        { a constructor: <init>, returns void }
        Sym.JvmName := '<init>';
        Sym.Desc := 'V';
        Sym.IsStatic := False;
      end
      else
      begin
        Sym.JvmName := M.Text;
        Sym.Desc := TypeDescOf(M.StrValue);
        if Sym.Desc = '' then Sym.Desc := 'V';
        Sym.IsStatic := False;
      end;
      C.Methods.Add(Sym);
    end;
  end;
  FClasses.Add(C);
end;

procedure TSdCppSem.CollectFunc(Node: TSdAstNode);
var
  Sym: TSdSym;
begin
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
begin
  Sym := TSdSym.Create(skStaticField, Node.Text, TypeDescOf(Node.StrValue));
  Sym.Owner := UnitClassDesc;
  Sym.Slot := FGlobals.Count;
  FGlobals.Add(Sym);
end;

end.
