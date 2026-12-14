unit SdHppGen;
{ D6 Studio - F5: the C++ header generator for the Android RTL. It reads a Pascal unit's *interface* section (only
  declarations - there are never method bodies there) and writes a C++ header describing the same types, fields,
  methods and properties, so the C++ front end can know the RTL's classes.

  The RTL has no conditional compilation; the only directives in its interfaces are JAVA(name) markers before a
  type. The Pascal subset handled: unit/uses, type (class / interface / record / enum / array of / set of /
  class of / method pointer / alias), const, var, and top-level function/procedure declarations; class bodies with
  visibility sections, fields, methods (constructor/destructor/function/procedure, class and virtual/override/abstract/
  overload/dynamic), and properties (including indexed and default-array). }

interface

uses
  SysUtils, Classes;

{ translate one RTL unit's interface into a C++ header. False (and Errors) on a parse problem. }
function GenUnitHeader(const SourceFile, OutFile: string; out Errors: TStrings): Boolean;
{ translate every *.pas in RtlDir into OutDir\<Name>.hpp, and write the umbrella OutDir\Android.hpp. }
function GenAllHeaders(const RtlDir, OutDir: string; out Errors: TStrings): Boolean;

implementation

type
  TTokKind = (tkEof, tkIdent, tkNumber, tkString, tkSymbol, tkDir);
  TTok = record
    Kind: TTokKind;
    Text: string;
    Line: Integer;
  end;
  TTokArray = array of TTok;

{ ---- tokenizer -------------------------------------------------------------------------------------------------- }

function TokList(const S: string): TTokArray;
var
  I, N, Start: Integer;
  Line: Integer;
  C: Char;

  procedure Push(K: TTokKind; const T: string);
  begin
    SetLength(Result, N + 1);
    Result[N].Kind := K;
    Result[N].Text := T;
    Result[N].Line := Line;
    Inc(N);
  end;

begin
  SetLength(Result, 0);
  N := 0;
  I := 1;
  Line := 1;
  while I <= Length(S) do
  begin
    C := S[I];
    if C = #13 then begin Inc(I); if (I <= Length(S)) and (S[I] = #10) then Inc(I); Inc(Line); end
    else if C = #10 then begin Inc(I); Inc(Line); end
    else if (C = ' ') or (C = #9) then Inc(I)
    else if (C = '/') and (I < Length(S)) and (S[I + 1] = '/') then
    begin
      while (I <= Length(S)) and (S[I] <> #10) and (S[I] <> #13) do Inc(I);
    end
    else if C = '{' then
    begin
      Start := I + 1;
      Inc(I);
      while (I <= Length(S)) and (S[I] <> '}') do
      begin
        if S[I] = #10 then Inc(Line);
        Inc(I);
      end;
      { a dollar-brace directive is kept as a token; every other brace block is a comment }
      if (Start <= Length(S)) and (S[Start] = '$') then
        Push(tkDir, Trim(Copy(S, Start + 1, I - Start - 1)));
      Inc(I);   { skip the closing brace }
    end
    else if (C = '(') and (I < Length(S)) and (S[I + 1] = '*') then
    begin
      Inc(I, 2);
      while (I <= Length(S)) and not ((S[I] = '*') and (I < Length(S)) and (S[I + 1] = ')')) do
      begin
        if S[I] = #10 then Inc(Line);
        Inc(I);
      end;
      Inc(I, 2);
    end
    else if (C = '''') then
    begin
      Start := I;
      Inc(I);
      while (I <= Length(S)) do
      begin
        if S[I] = '''' then
        begin
          if (I < Length(S)) and (S[I + 1] = '''') then Inc(I, 2) else begin Inc(I); Break; end;
        end
        else Inc(I);
      end;
      Push(tkString, Copy(S, Start, I - Start));
    end
    else if ((C >= 'A') and (C <= 'Z')) or ((C >= 'a') and (C <= 'z')) or (C = '_') or (C = '&') then
    begin
      Start := I;
      if C = '&' then Inc(I);   { escaped identifier }
      while (I <= Length(S)) and (((S[I] >= 'A') and (S[I] <= 'Z')) or ((S[I] >= 'a') and (S[I] <= 'z')) or
            ((S[I] >= '0') and (S[I] <= '9')) or (S[I] = '_')) do Inc(I);
      Push(tkIdent, Copy(S, Start, I - Start));
    end
    else if (C >= '0') and (C <= '9') then
    begin
      Start := I;
      while (I <= Length(S)) and (((S[I] >= '0') and (S[I] <= '9')) or (S[I] = '.') or (S[I] = '$') or
            ((S[I] >= 'A') and (S[I] <= 'F')) or ((S[I] >= 'a') and (S[I] <= 'f'))) do
      begin
        if (S[I] = '.') and (I < Length(S)) and (S[I + 1] = '.') then Break;   { '..' is a symbol }
        Inc(I);
      end;
      Push(tkNumber, Copy(S, Start, I - Start));
    end
    else if C = '$' then
    begin
      Start := I;
      Inc(I);
      while (I <= Length(S)) and (((S[I] >= '0') and (S[I] <= '9')) or ((S[I] >= 'A') and (S[I] <= 'F')) or
            ((S[I] >= 'a') and (S[I] <= 'f'))) do Inc(I);
      Push(tkNumber, Copy(S, Start, I - Start));
    end
    else
    begin
      { symbols, including the two-character ones Pascal uses }
      if (I < Length(S)) and (((C = ':') and (S[I + 1] = '=')) or ((C = '.') and (S[I + 1] = '.')) or
         ((C = '<') and (S[I + 1] in ['=', '>'])) or ((C = '>') and (S[I + 1] = '='))) then
      begin
        Push(tkSymbol, Copy(S, I, 2)); Inc(I, 2);
      end
      else
      begin
        Push(tkSymbol, C); Inc(I);
      end;
    end;
  end;
  Push(tkEof, '');
end;

{ ---- parser / emitter ------------------------------------------------------------------------------------------- }

type
  THppGen = class
  private
    FT: TTokArray;
    FI: Integer;
    FOut: TStringList;
    FErrs: TStrings;
    FJava: string;          { the pending $JAVA name for the next type }
    FUnit: string;
    FTypeName: string;      { the name of the type being declared }
    FSection: Integer;      { 0 none, 1 type, 2 const, 3 var }
    FHasMembers: Boolean;   { the class/interface being read had member tokens }
    function Cur: TTok;
    function Up(const S: string): string;
    function IsKw(const S: string): Boolean;
    function IsSym(const S: string): Boolean;
    function IsDir(const S: string): Boolean;
    function NextIsSym(const S: string): Boolean;
    function NextIsKw(const S: string): Boolean;
    procedure Adv;
    procedure ExpectSym(const S: string);
    procedure ExpectKw(const S: string);
    procedure Err(const Msg: string);
    function PrimType(const S: string): string;
    function ReadType: string;
    function ReadQualIdent: string;
    function ReadParams: string;
    procedure ReadMethods(IsInterface: Boolean);
    procedure SkipTo(const S: string);
    procedure ParseUses;
    procedure ParseConst;
    procedure ParseVar;
    procedure ParseTypeDecl;
    procedure ParseClassDecl;
    procedure ParseInterfaceDecl;
    procedure ParseRecordDecl;
    procedure ParseEnumDecl;
    procedure ParseRoutineDecl;
    procedure ParseIface;
    procedure Emit(const S: string);
  public
    constructor Create(const Source: string);
    destructor Destroy; override;
    function Run: Boolean;
    property Output: TStringList read FOut;
    property Errors: TStrings read FErrs;
  end;

constructor THppGen.Create(const Source: string);
begin
  inherited Create;
  FT := TokList(Source);
  FI := 0;
  FOut := TStringList.Create;
  FErrs := TStringList.Create;
  FJava := '';
end;

destructor THppGen.Destroy;
begin
  FOut.Free;
  FErrs.Free;
  inherited Destroy;
end;

function THppGen.Cur: TTok;
begin
  Result := FT[FI];
end;

function THppGen.Up(const S: string): string;
begin
  Result := UpperCase(S);
end;

function THppGen.IsKw(const S: string): Boolean;
begin
  Result := (Cur.Kind = tkIdent) and (Up(Cur.Text) = S);
end;

function THppGen.IsSym(const S: string): Boolean;
begin
  Result := (Cur.Kind = tkSymbol) and (Cur.Text = S);
end;

function THppGen.IsDir(const S: string): Boolean;
begin
  Result := (Cur.Kind = tkIdent) and (Up(Cur.Text) = S);
end;

function THppGen.NextIsSym(const S: string): Boolean;
begin
  Result := (FI < High(FT)) and (FT[FI + 1].Kind = tkSymbol) and (FT[FI + 1].Text = S);
end;

function THppGen.NextIsKw(const S: string): Boolean;
begin
  Result := (FI < High(FT)) and (FT[FI + 1].Kind = tkIdent) and (Up(FT[FI + 1].Text) = S);
end;

procedure THppGen.Adv;
begin
  if FI < High(FT) then Inc(FI);
end;

procedure THppGen.Err(const Msg: string);
begin
  FErrs.Add(Format('%s(%d): %s (at "%s")', [FUnit, Cur.Line, Msg, Cur.Text]));
end;

procedure THppGen.Emit(const S: string);
begin
  FOut.Add(S);
end;

procedure THppGen.ExpectSym(const S: string);
begin
  if IsSym(S) then Adv else Err('expected "' + S + '"');
end;

procedure THppGen.ExpectKw(const S: string);
begin
  if IsKw(S) then Adv else Err('expected ' + S);
end;

procedure THppGen.SkipTo(const S: string);
begin
  while (Cur.Kind <> tkEof) and not IsSym(S) do Adv;
  if IsSym(S) then Adv;
end;

function THppGen.PrimType(const S: string): string;
var U: string;
begin
  U := Up(S);
  if (U = 'INTEGER') or (U = 'LONGINT') or (U = 'SMALLINT') or (U = 'SHORTINT') or (U = 'INT') then Result := 'int'
  else if (U = 'CARDINAL') or (U = 'LONGWORD') or (U = 'DWORD') or (U = 'WORD') then Result := 'unsigned'
  else if (U = 'BYTE') then Result := 'unsigned char'
  else if (U = 'INT64') or (U = '__INT64') or (U = 'LARGEINT') then Result := '__int64'
  else if (U = 'SINGLE') then Result := 'float'
  else if (U = 'DOUBLE') or (U = 'REAL') or (U = 'EXTENDED') or (U = 'CURRENCY') then Result := 'double'
  else if (U = 'BOOLEAN') or (U = 'BYTEBOOL') or (U = 'LONGBOOL') then Result := 'bool'
  else if (U = 'CHAR') or (U = 'ANSICHAR') or (U = 'WIDECHAR') then Result := 'char'
  else if (U = 'STRING') or (U = 'ANSISTRING') or (U = 'WIDESTRING') or (U = 'UNICODESTRING') then Result := 'String'
  else if (U = 'SHORTSTRING') then Result := 'String'
  else if (U = 'POINTER') or (U = 'PCHAR') or (U = 'PANSICHAR') or (U = 'PWIDECHAR') then Result := 'void *'
  else if (U = 'VARIANT') or (U = 'OLEVARIANT') then Result := 'Variant'
  else Result := '';
end;

function THppGen.ReadQualIdent: string;
begin
  Result := '';
  if Cur.Kind = tkIdent then
  begin
    Result := Cur.Text;
    Adv;
    while IsSym('.') do
    begin
      Adv;
      if Cur.Kind = tkIdent then begin Result := Result + '::' + Cur.Text; Adv; end;
    end;
  end;
end;

{ reads a Pascal type expression at Cur and returns a C++ type. Consumes its tokens. }
function THppGen.ReadType: string;
var
  P: string;
  Elem, Idx: string;
begin
  Result := '';
  if IsSym('^') then
  begin
    Adv;
    Result := ReadType + ' *';
    Exit;
  end;
  if IsKw('ARRAY') then
  begin
    Adv;
    if IsSym('[') then begin while (Cur.Kind <> tkEof) and not IsSym(']') do Adv; Adv; end;
    if IsKw('OF') then Adv;
    if IsKw('CONST') then begin Adv; Result := 'DynamicArray<Variant>'; Exit; end;
    Result := 'DynamicArray<' + ReadType + '>';
    Exit;
  end;
  if IsKw('SET') then
  begin
    Adv;
    if IsKw('OF') then Adv;
    { "set of (a, b, c)": an anonymous enumeration - a bit set of ints }
    if IsSym('(') then
    begin
      while (Cur.Kind <> tkEof) and not IsSym(')') do Adv;
      if IsSym(')') then Adv;
      Result := 'int';
      Exit;
    end;
    Result := 'Set<' + ReadType + '>';
    Exit;
  end;
  if IsKw('CLASS') then
  begin
    Adv;
    if IsKw('OF') then
    begin
      Adv;
      Result := ReadType + ' *';   { class of T -> a metaclass pointer }
    end
    else Result := 'void *';
    Exit;
  end;
  if IsKw('PROCEDURE') or IsKw('FUNCTION') then
  begin
    Adv;
    if IsSym('(') then
    begin
      { skip the parameter list; emit a closure of the right arity as a generic pointer }
      while (Cur.Kind <> tkEof) and not IsSym(')') do Adv;
      if IsSym(')') then Adv;
    end;
    if IsKw('OF') then begin Adv; if IsKw('OBJECT') then Adv; end;
    Result := 'void (__closure *)()';
    Exit;
  end;
  if IsKw('STRING') and IsSym('[') then
  begin
    while (Cur.Kind <> tkEof) and not IsSym(']') do Adv;
    Adv;
    Result := 'String';
    Exit;
  end;
  { a subrange, "1..4" or "0..MaxInt": its base type is an ordinal one }
  if (Cur.Kind = tkNumber) or IsSym('-') then
  begin
    if IsSym('-') then Adv;
    if Cur.Kind = tkNumber then Adv;
    if IsSym('.') then Adv;
    if IsSym('.') then Adv;
    if IsSym('-') then Adv;
    if (Cur.Kind = tkNumber) or (Cur.Kind = tkIdent) then Adv;
    Result := 'int';
    Exit;
  end;
  { a simple or qualified type name }
  P := ReadQualIdent;
  if P = '' then
  begin
    Err('type expected');
    Result := 'int';
    Exit;
  end;
  { restore map through PrimType on the last segment, else the identifier itself }
  Result := PrimType(P);
  if Result = '' then Result := P;
  { a nested set of type in parens: "type Integer" }
  if IsKw('TYPE') then ;   { not expected here }
end;

function THppGen.ReadParams: string;
var
  Mode, T, Nm, One: string;
  Names: TStringList;
  I: Integer;

  function CppParam(const AName: string): string;
  begin
    if (Mode = 'var') or (Mode = 'out') then Result := T + ' &' + AName
    else if (Mode = 'const') and (T <> 'int') and (T <> 'float') and (T <> 'double') and (T <> 'bool') and
            (T <> 'char') and (T <> '__int64') and (T <> 'unsigned') and (T <> 'unsigned char') then
      Result := 'const ' + T + ' &' + AName
    else
      Result := T + ' ' + AName;
  end;

var
  Guard: Integer;
begin
  Result := '';
  if not IsSym('(') then Exit;
  Adv;
  while (Cur.Kind <> tkEof) and not IsSym(')') do
  begin
    Guard := FI;
    Mode := '';
    if IsKw('CONST') then begin Mode := 'const'; Adv; end
    else if IsKw('VAR') then begin Mode := 'var'; Adv; end
    else if IsKw('OUT') then begin Mode := 'out'; Adv; end;
    Names := TStringList.Create;
    try
      while (Cur.Kind = tkIdent) and not IsKw('CONST') and not IsKw('VAR') and not IsKw('OUT') do
      begin
        Names.Add(Cur.Text);
        Adv;
        if not IsSym(',') then Break;
        Adv;
      end;
      T := 'void *';
      if IsSym(':') then begin Adv; T := ReadType; end;
      { a default value, "= <expr>", is dropped (C++ has no default here) }
      if IsSym('=') then
      begin
        Adv;
        while (Cur.Kind <> tkEof) and not IsSym(';') and not IsSym(')') do Adv;
      end;
      for I := 0 to Names.Count - 1 do
      begin
        if Result <> '' then Result := Result + ', ';
        Result := Result + CppParam(Names[I]);
      end;
    finally
      Names.Free;
    end;
    if IsSym(';') then Adv;
    if FI = Guard then Adv;   { never spin }
  end;
  if IsSym(')') then Adv;
end;

{ reads a member list until 'end', emitting C++ }
procedure THppGen.ReadMethods(IsInterface: Boolean);
var
  Ret: string;
  Nm, Nm2, Params, Vis: string;
  IsClass, IsCtor, IsDestructor, AbstractFlag, IsVirtual: Boolean;

  procedure SetVis(const V: string);
  begin
    if V <> Vis then begin Emit('  ' + V + ':'); Vis := V; end;
  end;

begin
  Vis := '';
  SetVis('public');   { a class's members are public until a visibility specifier says otherwise }
  while (Cur.Kind <> tkEof) and not IsKw('END') do
  begin
    if IsKw('PRIVATE') then begin Adv; if IsSym(';') then Adv; SetVis('private'); Continue; end;
    if IsKw('PROTECTED') then begin Adv; if IsSym(';') then Adv; SetVis('protected'); Continue; end;
    if IsKw('PUBLIC') then begin Adv; if IsSym(';') then Adv; SetVis('public'); Continue; end;
    if IsKw('PUBLISHED') then begin Adv; if IsSym(';') then Adv; SetVis('public'); Continue; end;
    if IsKw('AUTOMATED') then begin Adv; if IsSym(';') then Adv; SetVis('public'); Continue; end;
    if IsSym(';') then begin Adv; Continue; end;
    { a method or property }
    IsClass := False;
    if IsKw('CLASS') then
    begin
      { class function / class procedure }
      Adv;
      if IsKw('FUNCTION') or IsKw('PROCEDURE') then IsClass := True
      else begin Err('member: class without function/procedure'); Continue; end;
    end;
    if IsKw('CONSTRUCTOR') or IsKw('DESTRUCTOR') or IsKw('PROCEDURE') or IsKw('FUNCTION') then
    begin
      IsDestructor := IsKw('DESTRUCTOR');
      IsCtor := IsKw('CONSTRUCTOR') or IsDestructor;
      AbstractFlag := False;
      IsVirtual := False;
      Ret := 'void';
      Params := '';
      if IsKw('FUNCTION') then
      begin
        Adv; Nm := ReadQualIdent;
        if IsSym('(') then Params := ReadParams;
        if IsSym(':') then begin Adv; Ret := ReadType; end;
      end
      else
      begin
        Adv; Nm := ReadQualIdent;
        if IsSym('(') then Params := ReadParams;
        if IsCtor then Ret := '';
      end;
      { directives }
      while IsSym(';') do
      begin
        Adv;
        if IsDir('VIRTUAL') then begin IsVirtual := True; Adv; end
        else if IsDir('OVERRIDE') then begin IsVirtual := True; Adv; end
        else if IsDir('DYNAMIC') then begin IsVirtual := True; Adv; end
        else if IsDir('OVERLOAD') then Adv
        else if IsDir('ABSTRACT') then begin AbstractFlag := True; Adv; end
        else if IsDir('REINTRODUCE') then Adv
        else if IsDir('INLINE') then Adv
        else if IsDir('STATIC') then begin IsClass := True; Adv; end
        else if IsDir('MESSAGE') then begin Adv; if Cur.Kind = tkNumber then Adv; end
        else if IsDir('DISPID') then begin Adv; if (Cur.Kind = tkNumber) or IsKw('DEFAULT') then Adv; end
        else if IsDir('EXTERNAL') then begin Adv; while (Cur.Kind <> tkEof) and not IsSym(';') do Adv; end
        else if IsDir('CDECL') or IsDir('STDCALL') or IsDir('REGISTER') or IsDir('SAFECALL') or
                IsDir('VARARGS') or IsDir('DEPRECATED') or IsDir('PLATFORM') or IsDir('EXPERIMENTAL') or
                IsDir('LIBRARY') or IsDir('FINAL') or IsDir('ASSEMBLER') or IsDir('EXPORT') then Adv
        else Break;
      end;
      { emit: [static] [virtual] Ret Nm(Params)[ = 0];  a constructor is named for the class, a destructor ~class }
      Nm2 := '';
      if IsClass then Nm2 := 'static ';
      if IsVirtual then Nm2 := Nm2 + 'virtual ';
      if IsDestructor then
        Emit('  virtual ~' + FTypeName + '();')
      else if IsCtor then
        Emit('  ' + Nm2 + FTypeName + '(' + Params + ');')
      else if AbstractFlag then
        Emit('  ' + Nm2 + Ret + ' ' + Nm + '(' + Params + ') = 0;')
      else
        Emit('  ' + Nm2 + Ret + ' ' + Nm + '(' + Params + ');');
      Continue;
    end;
    if IsKw('PROPERTY') then
    begin
      Adv;
      Nm := ReadQualIdent;
      if IsSym('[') then
      begin
        { indexed property: skip to the type after the ':' inside the brackets }
        while (Cur.Kind <> tkEof) and not IsSym(']') do Adv;
        if IsSym(']') then Adv;
      end;
      if IsSym(':') then
      begin
        Adv;
        Ret := ReadType;
      end
      else
        Ret := '';   { "property Active;": a redeclaration, nothing to declare here }
      { read/write/index/default ... to ';' }
      while (Cur.Kind <> tkEof) and not IsSym(';') do Adv;
      if IsSym(';') then Adv;
      if Ret <> '' then Emit('  __property ' + Ret + ' ' + Nm + ';');
      Continue;
    end;
    { otherwise a field group: A, B: T; }
    begin
      Nm := '';
      if Cur.Kind = tkIdent then
      begin
        Nm := Cur.Text; Adv;
        while IsSym(',') do
        begin
          Adv;
          if Cur.Kind = tkIdent then begin Nm := Nm + ', ' + Cur.Text; Adv; end;
        end;
        if IsSym(':') then
        begin
          Adv;
          Ret := ReadType;
          if IsSym(';') then Adv;
          Emit('  ' + Ret + ' ' + Nm + ';');
        end
        else
        begin
          if IsSym(';') then Adv;
        end;
      end
      else
        Adv;
    end;
  end;
  if IsKw('END') then Adv;
  if IsSym(';') then Adv;
end;

procedure THppGen.ParseClassDecl;
var
  Bases: string;
begin
  { at 'class' }
  Adv;
  Bases := '';
  if IsSym('(') then
  begin
    Adv;
    while (Cur.Kind <> tkEof) and not IsSym(')') do
    begin
      if Cur.Kind = tkIdent then
      begin
        if Bases <> '' then Bases := Bases + ', public ';
        Bases := Bases + Cur.Text;
        Adv;
      end
      else Adv;
    end;
    if IsSym(')') then Adv;
  end;
  if FJava <> '' then
  begin
    Emit('// $JAVA ' + FJava);
    FJava := '';
  end;
  { 'class;' is a forward declaration; 'class(Base);' is a bodiless subclass }
  if IsSym(';') then
  begin
    Adv;
    if Bases = '' then Emit('class ' + FTypeName + ';')
    else Emit('class ' + FTypeName + ' : public ' + Bases + ' {};');
    Exit;
  end;
  if Bases <> '' then Emit('class ' + FTypeName + ' : public ' + Bases)
  else Emit('class ' + FTypeName);
  Emit('{');
  ReadMethods(False);
  Emit('};');
  Emit('');
end;

procedure THppGen.ParseInterfaceDecl;
var
  Bases: string;
begin
  Adv;
  Bases := '';
  if IsSym('(') then
  begin
    Adv;
    while (Cur.Kind <> tkEof) and not IsSym(')') do
    begin
      if Cur.Kind = tkIdent then
      begin
        if Bases <> '' then Bases := Bases + ', public ';
        Bases := Bases + Cur.Text;
        Adv;
      end
      else Adv;
    end;
    if IsSym(')') then Adv;
  end;
  if Cur.Kind = tkString then Adv;   { an interface GUID }
  if FJava <> '' then
  begin
    Emit('// $JAVA ' + FJava);
    FJava := '';
  end;
  { 'interface;' forward; 'interface(Base);' a bodiless sub-interface }
  if IsSym(';') then
  begin
    Adv;
    if Bases = '' then Emit('class ' + FTypeName + ';')
    else Emit('class ' + FTypeName + ' : public ' + Bases + ' {};');
    Exit;
  end;
  if Bases <> '' then Emit('class ' + FTypeName + ' : public ' + Bases)
  else Emit('class ' + FTypeName);
  Emit('{');
  ReadMethods(True);
  Emit('};');
  Emit('');
end;

procedure THppGen.ParseRecordDecl;
var
  Ret, Nm: string;
begin
  Adv;   { record }
  Emit('struct ' + FTypeName);
  Emit('{');
  while (Cur.Kind <> tkEof) and not IsKw('END') do
  begin
    if IsSym(';') then begin Adv; Continue; end;
    Nm := '';
    if Cur.Kind = tkIdent then
    begin
      Nm := Cur.Text; Adv;
      while IsSym(',') do begin Adv; if Cur.Kind = tkIdent then begin Nm := Nm + ', ' + Cur.Text; Adv; end; end;
      if IsSym(':') then begin Adv; Ret := ReadType; if IsSym(';') then Adv; Emit('  ' + Ret + ' ' + Nm + ';'); end
      else if IsSym(';') then Adv;
    end
    else Adv;
  end;
  if IsKw('END') then Adv;
  if IsSym(';') then Adv;
  Emit('};');
  Emit('');
end;

procedure THppGen.ParseEnumDecl;
var
  S: string;
begin
  { at '(' }
  Adv;
  S := '';
  while (Cur.Kind <> tkEof) and not IsSym(')') do
  begin
    if Cur.Kind = tkIdent then
    begin
      if S <> '' then S := S + ', ';
      S := S + Cur.Text;
      Adv;
    end
    else Adv;
  end;
  if IsSym(')') then Adv;
  if IsSym(';') then Adv;
  Emit('enum ' + FTypeName + ' { ' + S + ' };');
  Emit('');
end;

procedure THppGen.ParseTypeDecl;
var
  Name, T: string;
begin
  Name := Cur.Text;
  FTypeName := Name;
  Adv;
  ExpectSym('=');
  if IsKw('TYPE') then Adv;   { 'X = type Y' }
  if IsKw('CLASS') and not NextIsKw('OF') then ParseClassDecl
  else if IsKw('INTERFACE') then ParseInterfaceDecl
  else if IsKw('RECORD') then ParseRecordDecl
  else if IsSym('(') then ParseEnumDecl
  else
  begin
    { alias / array of / set of / class of / method pointer / simple type }
    T := ReadType;
    if IsSym(';') then Adv;
    if FJava <> '' then
    begin
      Emit('// $JAVA ' + FJava);
      Emit('typedef ' + T + ' ' + Name + ';');
      FJava := '';
    end
    else
      Emit('typedef ' + T + ' ' + Name + ';');
  end;
end;

procedure THppGen.ParseRoutineDecl;
var
  Ret, Nm, Params: string;
begin
  Ret := 'void';
  Params := '';
  if IsKw('FUNCTION') then
  begin
    Adv; Nm := ReadQualIdent;
    if IsSym('(') then Params := ReadParams;
    if IsSym(':') then begin Adv; Ret := ReadType; end;
  end
  else
  begin
    Adv; Nm := ReadQualIdent;
    if IsSym('(') then Params := ReadParams;
  end;
  while (Cur.Kind <> tkEof) and not IsSym(';') do Adv;   { 'overload' etc. }
  if IsSym(';') then Adv;
  Emit(Ret + ' ' + Nm + '(' + Params + ');');
end;

procedure THppGen.ParseUses;
var
  Nm: string;
begin
  Adv;   { uses }
  while (Cur.Kind <> tkEof) and not IsSym(';') do
  begin
    if Cur.Kind = tkIdent then
    begin
      Nm := Cur.Text; Adv;
      if IsKw('IN') then begin Adv; if Cur.Kind = tkString then Adv; end;
    end
    else Adv;
  end;
  if IsSym(';') then Adv;
end;

procedure THppGen.ParseConst;
var
  Nm, V: string;
begin
  { one 'Name = value;' }
  if not ((Cur.Kind = tkIdent) and NextIsSym('=')) then Exit;
  Nm := Cur.Text; Adv; Adv;
  V := '';
  while (Cur.Kind <> tkEof) and not IsSym(';') do
  begin
    V := V + Cur.Text;
    Adv;
  end;
  if IsSym(';') then Adv;
  { Pascal hex literals ($FFFF) become C++ (0xFFFF) }
  V := StringReplace(V, '$', '0x', [rfReplaceAll]);
  { only simple numeric/char/string constants get a declaration }
  if (Length(V) > 0) and (V[1] in ['0'..'9', '''', '-']) then
    Emit('const ' + Nm + ' = ' + V + ';');
end;

procedure THppGen.ParseVar;
var
  Nm, T: string;
begin
  { one field group: Name, Name2 : Type; }
  if not (Cur.Kind = tkIdent) then Exit;
  Nm := Cur.Text;
  Adv;
  while IsSym(',') do begin Adv; if Cur.Kind = tkIdent then begin Nm := Nm + ', ' + Cur.Text; Adv; end; end;
  if IsSym(':') then
  begin
    Adv;
    T := ReadType;
    if IsSym(';') then Adv;
    Emit('extern ' + T + ' ' + Nm + ';');
  end
  else if IsSym(';') then Adv;
end;

procedure THppGen.ParseIface;
var
  Guard: Integer;
begin
  { find 'interface' then walk its sections until 'implementation' }
  while (Cur.Kind <> tkEof) and not IsKw('INTERFACE') do Adv;
  Adv;
  FSection := 0;
  while (Cur.Kind <> tkEof) and not IsKw('IMPLEMENTATION') do
  begin
    Guard := FI;
    if Cur.Kind = tkDir then
    begin
      if Up(Copy(Cur.Text, 1, 4)) = 'JAVA' then
        FJava := Trim(StringReplace(Copy(Cur.Text, 5, MaxInt), '''', '', [rfReplaceAll]));
      Adv;
    end
    else if IsKw('USES') then ParseUses
    else if IsKw('TYPE') then begin Adv; FSection := 1; end
    else if IsKw('CONST') then begin Adv; FSection := 2; end
    else if IsKw('VAR') then begin Adv; FSection := 3; end
    else if IsKw('RESOURCESTRING') or IsKw('THREADVAR') or IsKw('EXPORTS') then begin Adv; FSection := 0; end
    else if IsKw('FUNCTION') or IsKw('PROCEDURE') then ParseRoutineDecl
    else if (FSection = 1) and (Cur.Kind = tkIdent) and NextIsSym('=') then ParseTypeDecl
    else if (FSection = 2) and (Cur.Kind = tkIdent) and NextIsSym('=') then ParseConst
    else if (FSection = 3) and (Cur.Kind = tkIdent) then ParseVar
    else Adv;
    if FI = Guard then Adv;   { never spin: skip an unknown token }
  end;
end;

function THppGen.Run: Boolean;
begin
  Emit('#pragma once');
  Emit('// ' + FUnit + '.hpp - generated by SdHppGen from ' + FUnit + '.pas; do not edit');
  Emit('');
  ParseIface;
  Result := FErrs.Count = 0;
end;

{ ---- public API ------------------------------------------------------------------------------------------------ }

function GenUnitHeader(const SourceFile, OutFile: string; out Errors: TStrings): Boolean;
var
  Src: TStringList;
  G: THppGen;
  I: Integer;
  S: string;
begin
  Errors := TStringList.Create;
  Result := False;
  Src := TStringList.Create;
  try
    Src.LoadFromFile(SourceFile);
    S := Src.Text;
  finally
    Src.Free;
  end;
  G := THppGen.Create(S);
  try
    { the unit name: the file's base name (the RTL keeps them equal) }
    G.FUnit := ChangeFileExt(ExtractFileName(SourceFile), '');
    Result := G.Run;
    for I := 0 to G.Errors.Count - 1 do Errors.Add(G.Errors[I]);
    if G.Errors.Count = 0 then G.Output.SaveToFile(OutFile);
  finally
    G.Free;
  end;
end;

function GenAllHeaders(const RtlDir, OutDir: string; out Errors: TStrings): Boolean;
var
  SR: TSearchRec;
  Names: TStringList;
  Umbrella: TStringList;
  I, Bad: Integer;
  E: TStrings;
  Base, OutFile: string;
begin
  Errors := TStringList.Create;
  Result := False;
  ForceDirectories(OutDir);
  Names := TStringList.Create;
  try
    { collect and sort the unit names for a stable umbrella }
    if FindFirst(IncludeTrailingPathDelimiter(RtlDir) + '*.pas', faAnyFile, SR) = 0 then
    begin
      repeat
        if (SR.Attr and faDirectory) = 0 then
          Names.Add(ChangeFileExt(SR.Name, ''));
      until FindNext(SR) <> 0;
      FindClose(SR);
    end;
    Names.Sort;
    Bad := 0;
    Umbrella := TStringList.Create;
    try
      Umbrella.Add('#pragma once');
      Umbrella.Add('// Android.hpp - the umbrella header of D6 Studio''s Android RTL (generated by SdHppGen)');
      Umbrella.Add('');
      for I := 0 to Names.Count - 1 do
      begin
        Base := Names[I];
        OutFile := IncludeTrailingPathDelimiter(OutDir) + Base + '.hpp';
        E := nil;
        if not GenUnitHeader(IncludeTrailingPathDelimiter(RtlDir) + Base + '.pas', OutFile, E) then
        begin
          Inc(Bad);
          Errors.Add('--- ' + Base + ' ---');
          Errors.AddStrings(E);
        end;
        E.Free;
        Umbrella.Add('#include "' + Base + '.hpp"');
      end;
      Umbrella.SaveToFile(IncludeTrailingPathDelimiter(OutDir) + 'Android.hpp');
    finally
      Umbrella.Free;
    end;
    Result := Bad = 0;
  finally
    Names.Free;
  end;
end;

end.
