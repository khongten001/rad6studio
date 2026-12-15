{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit SdAar;

{ D6 Studio - an Android library (.aar) of a Delphi library, written without Android's tools, for the apps Android
  Studio builds. An .aar holds Java's bytecode (classes.jar), which Android Studio turns into DEX with the app's own:
  the library's DEX goes into classes.jar as a resource (d7/<package>.d7dex - D8 refuses a class archive with a .dex), beside a class of Java bytecode written here,
  <package>.<Library>, whose static methods are the library's exports. Its first call reads the resource, loads it with
  Android's InMemoryDexClassLoader (Android 8 and later), runs the library's initialization once (D7Exports.init) and
  then calls each export by reflection - its arguments boxed, its result unboxed, an exception the export raises thrown
  on as it is. The class file is of Java 5 (version 49): no stack maps, which Android Studio's D8 does not need for it. }

interface

uses
  SysUtils, Classes, SdCompat;

const
  { InMemoryDexClassLoader came with Android 8.0 }
  AarMinSdk = 26;

type
  TAarLibrary = record
    Package: string;               // org.example.mathlib: the Java package of the library's class and the manifest's
    ClassName: string;             // MathLib: the library's name, its Java class
    Dex: string;                   // the library's DEX
    ExportsClass: string;          // the DEX's class of the exports, Java's name (mathlib.D7Exports)
    ExportList: TStrings;          // Name=its prototype '(..)R' (the DEX's), one each
    MinSdk: Integer;
    Permissions: string;           // android.permission.X, one a line
  end;

{ the .aar: AndroidManifest.xml (text), classes.jar (the class and the DEX), R.txt, proguard.txt }
function AarBuild(const L: TAarLibrary): string;
{ the class file of the library's class; DexResource the DEX's name in the jar ('/d7/x.d7dex') }
function AarClassFile(const L: TAarLibrary; const DexResource: string): string;

implementation

uses
  SdApk, SdDex;

type
  { a class file being written: its constant pool, a method's code with its labels }
  TClassWriter = class
  private
    FPool: TStringList;            // the constants' keys, their indexes as objects
    FPoolData: string;
    FCount: Integer;               // the pool's next index
    FCode: string;
    FFixups: TList;                // offsets of the branches to patch, their labels' indexes
    FLabels: array of Integer;
    function Add(const Key, Data: string; Wide: Boolean): Integer;
  public
    constructor Create;
    destructor Destroy; override;
    function Utf8(const S: string): Integer;
    function Cls(const Name: string): Integer;
    function Str(const S: string): Integer;
    function Int(V: Integer): Integer;
    function NameType(const Name, Desc: string): Integer;
    function Member(Tag: Byte; const Owner, Name, Desc: string): Integer;
    function MethodRef(const Owner, Name, Desc: string): Integer;
    function FieldRef(const Owner, Name, Desc: string): Integer;
    { the code of a method }
    procedure Op(B: Byte);
    procedure Op2(B: Byte; Index: Integer);
    procedure OpLdc(Index: Integer);
    procedure PushInt(V: Integer);
    function NewLabel: Integer;
    procedure Mark(L: Integer);
    procedure Branch(B: Byte; L: Integer);
    { the code written into a method_info, Excs its exception table (already as bytes), the code cleared }
    function MethodInfo(Access: Word; const Name, Desc: string; MaxStack, MaxLocals: Integer;
      const Excs: string; ExcCount: Integer): string;
    function LabelAt(L: Integer): Integer;
  end;

function U1(V: Integer): string;
begin
  Result := Chr(V and $FF);
end;

function U2(V: Integer): string;
begin
  Result := Chr((V shr 8) and $FF) + Chr(V and $FF);
end;

function U4(V: Cardinal): string;
begin
  Result := Chr((V shr 24) and $FF) + Chr((V shr 16) and $FF) + Chr((V shr 8) and $FF) + Chr(V and $FF);
end;

{ ---- TClassWriter ---- }

constructor TClassWriter.Create;
begin
  inherited Create;
  FPool := TStringList.Create;
  FPool.Sorted := True;
  FPool.CaseSensitive := True;
  FFixups := TList.Create;
  FCount := 1;
end;

destructor TClassWriter.Destroy;
begin
  FFixups.Free;
  FPool.Free;
  inherited Destroy;
end;

function TClassWriter.Add(const Key, Data: string; Wide: Boolean): Integer;
var
  I: Integer;
begin
  if FPool.Find(Key, I) then
  begin
    Result := Integer(FPool.Objects[I]);
    Exit;
  end;
  Result := FCount;
  FPool.AddObject(Key, TObject(Result));
  FPoolData := FPoolData + Data;
  Inc(FCount);
  if Wide then Inc(FCount);
end;

{ the text as the class file's modified UTF-8 (the IDE's text is UTF-8: names and paths of ASCII) }
function TClassWriter.Utf8(const S: string): Integer;
begin
  Result := Add('U' + S, #1 + U2(Length(S)) + S, False);
end;

function TClassWriter.Cls(const Name: string): Integer;
begin
  Result := Add('C' + Name, #7 + U2(Utf8(Name)), False);
end;

function TClassWriter.Str(const S: string): Integer;
begin
  Result := Add('S' + S, #8 + U2(Utf8(S)), False);
end;

function TClassWriter.Int(V: Integer): Integer;
begin
  Result := Add('I' + IntToStr(V), #3 + U4(Cardinal(V)), False);
end;

function TClassWriter.NameType(const Name, Desc: string): Integer;
begin
  Result := Add('N' + Name + ' ' + Desc, #12 + U2(Utf8(Name)) + U2(Utf8(Desc)), False);
end;

function TClassWriter.Member(Tag: Byte; const Owner, Name, Desc: string): Integer;
begin
  Result := Add(Chr(Tag) + Owner + '.' + Name + Desc, Chr(Tag) + U2(Cls(Owner)) + U2(NameType(Name, Desc)), False);
end;

function TClassWriter.MethodRef(const Owner, Name, Desc: string): Integer;
begin
  Result := Member(10, Owner, Name, Desc);
end;

function TClassWriter.FieldRef(const Owner, Name, Desc: string): Integer;
begin
  Result := Member(9, Owner, Name, Desc);
end;

procedure TClassWriter.Op(B: Byte);
begin
  FCode := FCode + Chr(B);
end;

procedure TClassWriter.Op2(B: Byte; Index: Integer);
begin
  FCode := FCode + Chr(B) + U2(Index);
end;

procedure TClassWriter.OpLdc(Index: Integer);
begin
  Op2($13, Index);                 // ldc_w
end;

procedure TClassWriter.PushInt(V: Integer);
begin
  if (V >= -1) and (V <= 5) then Op($03 + V)
  else if (V >= -128) and (V <= 127) then FCode := FCode + #$10 + U1(V)
  else OpLdc(Int(V));
end;

function TClassWriter.NewLabel: Integer;
begin
  Result := Length(FLabels);
  SetLength(FLabels, Result + 1);
  FLabels[Result] := -1;
end;

procedure TClassWriter.Mark(L: Integer);
begin
  FLabels[L] := Length(FCode);
end;

function TClassWriter.LabelAt(L: Integer): Integer;
begin
  Result := FLabels[L];
end;

procedure TClassWriter.Branch(B: Byte; L: Integer);
begin
  FFixups.Add(Pointer(Length(FCode)));
  FFixups.Add(Pointer(L));
  FCode := FCode + Chr(B) + #0#0;
end;

function TClassWriter.MethodInfo(Access: Word; const Name, Desc: string; MaxStack, MaxLocals: Integer;
  const Excs: string; ExcCount: Integer): string;
var
  I, At, Off: Integer;
  Code: string;
begin
  { the branches' 16-bit offsets, from the branch's own opcode }
  I := 0;
  while I < FFixups.Count do
  begin
    At := Integer(FFixups[I]);
    Off := FLabels[Integer(FFixups[I + 1])] - At;
    FCode[At + 2] := Chr((Off shr 8) and $FF);
    FCode[At + 3] := Chr(Off and $FF);
    Inc(I, 2);
  end;
  Code := U2(MaxStack) + U2(MaxLocals) + U4(Length(FCode)) + FCode + U2(ExcCount) + Excs + U2(0);
  Result := U2(Access) + U2(Utf8(Name)) + U2(Utf8(Desc)) + U2(1) + U2(Utf8('Code')) + U4(Length(Code)) + Code;
  FCode := '';
  FFixups.Clear;
  SetLength(FLabels, 0);
end;

{ ---- the library's class ---- }

type
  TBox = record
    D: Char;
    Box, Unbox: string;
  end;

const
  ACC_PUBLIC = $0001;
  ACC_PRIVATE = $0002;
  ACC_STATIC = $0008;
  ACC_FINAL = $0010;
  ACC_SUPER = $0020;
  ACC_SYNCHRONIZED = $0020;

  { what a primitive descriptor's value is boxed into, and the unboxing method }
  Boxes: array[0..6] of TBox = (
    (D: 'I'; Box: 'java/lang/Integer'; Unbox: 'intValue'),
    (D: 'J'; Box: 'java/lang/Long'; Unbox: 'longValue'),
    (D: 'Z'; Box: 'java/lang/Boolean'; Unbox: 'booleanValue'),
    (D: 'C'; Box: 'java/lang/Character'; Unbox: 'charValue'),
    (D: 'D'; Box: 'java/lang/Double'; Unbox: 'doubleValue'),
    (D: 'F'; Box: 'java/lang/Float'; Unbox: 'floatValue'),
    (D: 'S'; Box: 'java/lang/Short'; Unbox: 'shortValue'));

function BoxOf(D: Char): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Boxes) do
    if Boxes[I].D = D then Result := I;
end;

{ a value's load and return opcodes by its descriptor }
function LoadOp(D: Char): Byte;
begin
  case D of
    'J': Result := $16;            // lload
    'F': Result := $17;            // fload
    'D': Result := $18;            // dload
    'L', '[': Result := $19;       // aload
  else
    Result := $15;                 // iload
  end;
end;

function ReturnOp(D: Char): Byte;
begin
  case D of
    'J': Result := $AD;
    'F': Result := $AE;
    'D': Result := $AF;
    'L', '[': Result := $B0;
    'V': Result := $B1;
  else
    Result := $AC;
  end;
end;

function AarClassFile(const L: TAarLibrary; const DexResource: string): string;
const
  ClassDesc = 'Ljava/lang/Class;';
  CallDesc = '(Ljava/lang/String;[Ljava/lang/Class;[Ljava/lang/Object;)Ljava/lang/Object;';
var
  W: TClassWriter;
  Me, Methods: string;
  MethodCount, I, J, Slot, B: Integer;
  Params: TStringList;
  Proto, Ret: string;
  Done, TryS, TryE, Handler: Integer;
  Excs: string;
begin
  W := TClassWriter.Create;
  try
    Me := StringReplace(L.Package, '.', '/', [rfReplaceAll]) + '/' + L.ClassName;
    Methods := '';
    MethodCount := 0;
    { private static synchronized Class load(): the exports' class, the DEX loaded and initialized the first time }
    Done := W.NewLabel;
    W.Op2($B2, W.FieldRef(Me, 'impl', ClassDesc));                      // getstatic impl
    W.Branch($C7, Done);                                                // ifnonnull
    W.OpLdc(W.Int(Length(L.Dex)));
    W.Op($BC); W.Op(8);                                                 // newarray byte
    W.Op($4B);                                                          // astore_0
    W.Op2($BB, W.Cls('java/io/DataInputStream'));                       // new
    W.Op($59);                                                          // dup
    W.OpLdc(W.Cls(Me));
    W.OpLdc(W.Str(DexResource));
    W.Op2($B6, W.MethodRef('java/lang/Class', 'getResourceAsStream', '(Ljava/lang/String;)Ljava/io/InputStream;'));
    W.Op2($B7, W.MethodRef('java/io/DataInputStream', '<init>', '(Ljava/io/InputStream;)V'));
    W.Op($2A);                                                          // aload_0
    W.Op2($B6, W.MethodRef('java/io/DataInputStream', 'readFully', '([B)V'));
    W.Op2($BB, W.Cls('dalvik/system/InMemoryDexClassLoader'));
    W.Op($59);
    W.Op($2A);
    W.Op2($B8, W.MethodRef('java/nio/ByteBuffer', 'wrap', '([B)Ljava/nio/ByteBuffer;'));
    W.OpLdc(W.Cls(Me));
    W.Op2($B6, W.MethodRef('java/lang/Class', 'getClassLoader', '()Ljava/lang/ClassLoader;'));
    W.Op2($B7, W.MethodRef('dalvik/system/InMemoryDexClassLoader', '<init>',
      '(Ljava/nio/ByteBuffer;Ljava/lang/ClassLoader;)V'));
    W.OpLdc(W.Str(L.ExportsClass));
    W.Op2($B6, W.MethodRef('java/lang/ClassLoader', 'loadClass', '(Ljava/lang/String;)Ljava/lang/Class;'));
    W.Op($4C);                                                          // astore_1
    W.Op($2B);                                                          // aload_1
    W.OpLdc(W.Str('init'));
    W.Op($03);                                                          // iconst_0
    W.Op2($BD, W.Cls('java/lang/Class'));                               // anewarray
    W.Op2($B6, W.MethodRef('java/lang/Class', 'getMethod',
      '(Ljava/lang/String;[Ljava/lang/Class;)Ljava/lang/reflect/Method;'));
    W.Op($01);                                                          // aconst_null
    W.Op($03);
    W.Op2($BD, W.Cls('java/lang/Object'));
    W.Op2($B6, W.MethodRef('java/lang/reflect/Method', 'invoke',
      '(Ljava/lang/Object;[Ljava/lang/Object;)Ljava/lang/Object;'));
    W.Op($57);                                                          // pop
    W.Op($2B);
    W.Op2($B3, W.FieldRef(Me, 'impl', ClassDesc));                      // putstatic impl
    W.Mark(Done);
    W.Op2($B2, W.FieldRef(Me, 'impl', ClassDesc));
    W.Op($B0);                                                          // areturn
    Methods := Methods + W.MethodInfo(ACC_PRIVATE or ACC_STATIC or ACC_SYNCHRONIZED, 'load', '()' + ClassDesc, 6, 2,
      '', 0);
    Inc(MethodCount);
    { private static Object call(String, Class[], Object[]): the export by reflection, the exception it raised thrown
      on as it is }
    TryS := W.NewLabel;
    TryE := W.NewLabel;
    Handler := W.NewLabel;
    W.Mark(TryS);
    W.Op2($B8, W.MethodRef(Me, 'load', '()' + ClassDesc));
    W.Op($2A);
    W.Op($2B);
    W.Op2($B6, W.MethodRef('java/lang/Class', 'getMethod',
      '(Ljava/lang/String;[Ljava/lang/Class;)Ljava/lang/reflect/Method;'));
    W.Op($01);
    W.Op($2C);                                                          // aload_2
    W.Op2($B6, W.MethodRef('java/lang/reflect/Method', 'invoke',
      '(Ljava/lang/Object;[Ljava/lang/Object;)Ljava/lang/Object;'));
    W.Op($B0);
    W.Mark(TryE);
    W.Mark(Handler);
    W.Op2($B6, W.MethodRef('java/lang/reflect/InvocationTargetException', 'getCause', '()Ljava/lang/Throwable;'));
    W.Op($BF);                                                          // athrow
    Excs := U2(W.LabelAt(TryS)) + U2(W.LabelAt(TryE)) + U2(W.LabelAt(Handler)) +
      U2(W.Cls('java/lang/reflect/InvocationTargetException'));
    Methods := Methods + W.MethodInfo(ACC_PRIVATE or ACC_STATIC, 'call', CallDesc, 4, 3, Excs, 1);
    Inc(MethodCount);
    { the exports }
    for I := 0 to L.ExportList.Count - 1 do
    begin
      Proto := ValueFromIndex(L.ExportList, I);
      Ret := DexReturn(Proto);
      Params := DexParams(Proto);
      try
        W.OpLdc(W.Str(L.ExportList.Names[I]));
        { the parameters' classes }
        W.PushInt(Params.Count);
        W.Op2($BD, W.Cls('java/lang/Class'));
        for J := 0 to Params.Count - 1 do
        begin
          W.Op($59);
          W.PushInt(J);
          B := BoxOf(Params[J][1]);
          if B >= 0 then W.Op2($B2, W.FieldRef(Boxes[B].Box, 'TYPE', ClassDesc))
          else W.OpLdc(W.Cls(Copy(Params[J], 2, Length(Params[J]) - 2)));
          W.Op($53);                                                    // aastore
        end;
        { the arguments, boxed }
        W.PushInt(Params.Count);
        W.Op2($BD, W.Cls('java/lang/Object'));
        Slot := 0;
        for J := 0 to Params.Count - 1 do
        begin
          W.Op($59);
          W.PushInt(J);
          W.Op(LoadOp(Params[J][1]));
          W.Op(Slot);
          B := BoxOf(Params[J][1]);
          if B >= 0 then
            W.Op2($B8, W.MethodRef(Boxes[B].Box, 'valueOf', '(' + Boxes[B].D + ')L' + Boxes[B].Box + ';'));
          W.Op($53);
          if DexIsWide(Params[J]) then Inc(Slot, 2) else Inc(Slot);
        end;
        W.Op2($B8, W.MethodRef(Me, 'call', CallDesc));
        { the result, unboxed }
        B := BoxOf(Ret[1]);
        if Ret = 'V' then W.Op($57)
        else if B >= 0 then
        begin
          W.Op2($C0, W.Cls(Boxes[B].Box));                              // checkcast
          W.Op2($B6, W.MethodRef(Boxes[B].Box, Boxes[B].Unbox, '()' + Boxes[B].D));
        end
        else
          W.Op2($C0, W.Cls(Copy(Ret, 2, Length(Ret) - 2)));
        W.Op(ReturnOp(Ret[1]));
        Methods := Methods + W.MethodInfo(ACC_PUBLIC or ACC_STATIC, L.ExportList.Names[I], Proto, 8, Slot, '', 0);
        Inc(MethodCount);
      finally
        Params.Free;
      end;
    end;
    { the class: public final, its field impl, its methods }
    I := W.Cls(Me);
    J := W.Cls('java/lang/Object');
    B := W.Utf8('impl');
    Slot := W.Utf8(ClassDesc);
    Result := U4($CAFEBABE) + U2(0) + U2(49) + U2(W.FCount) + W.FPoolData +
      U2(ACC_PUBLIC or ACC_FINAL or ACC_SUPER) + U2(I) + U2(J) + U2(0) +
      U2(1) + U2(ACC_PRIVATE or ACC_STATIC) + U2(B) + U2(Slot) + U2(0) +
      U2(MethodCount) + Methods + U2(0);
  finally
    W.Free;
  end;
end;

function AarBuild(const L: TAarLibrary): string;
var
  Jar, Aar: TApkEntries;
  Manifest, Res, Perms: string;
  P: TStringList;
  I: Integer;
begin
  { not .dex: D8 takes an archive of class files only, and a .dex file in it for DEX }
  Res := 'd7/' + L.Package + '.d7dex';
  AddApkEntry(Jar, 'META-INF/MANIFEST.MF', 'Manifest-Version: 1.0'#13#10'Created-By: D6 Studio'#13#10#13#10);
  AddApkEntry(Jar, StringReplace(L.Package, '.', '/', [rfReplaceAll]) + '/' + L.ClassName + '.class',
    AarClassFile(L, '/' + Res));
  AddApkEntry(Jar, Res, L.Dex);
  Perms := '';
  P := TStringList.Create;
  try
    P.Text := L.Permissions;
    for I := 0 to P.Count - 1 do
      if Trim(P[I]) <> '' then Perms := Perms + '    <uses-permission android:name="' + Trim(P[I]) + '" />'#10;
  finally
    P.Free;
  end;
  Manifest := '<?xml version="1.0" encoding="utf-8"?>'#10 +
    '<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="' + L.Package + '">'#10 +
    '    <uses-sdk android:minSdkVersion="' + IntToStr(L.MinSdk) + '" />'#10 + Perms + '</manifest>'#10;
  AddApkEntry(Aar, 'AndroidManifest.xml', Manifest);
  AddApkEntry(Aar, 'classes.jar', ApkZip(Jar));
  AddApkEntry(Aar, 'R.txt', '');
  { the library's class is called by name from the app's code: R8 keeps it whole }
  AddApkEntry(Aar, 'proguard.txt', '-keep class ' + L.Package + '.' + L.ClassName + ' { *; }'#10);
  Result := ApkZip(Aar);
end;

end.
