unit SdDroidGen;
{ C++ front end for Android programs: the IR -> Dalvik code generator (F3.3, next increment). It will turn the
  SdDroidIr bodies SdDroidCpp lowers into a TDexFile (SdDex), using the same register discipline SdDroidComp's
  TGen uses: v0..v5 scratch, locals/temporaries from 6 upward with a high-water mark, parameters from ArgBase
  moved down onto the frame at Finish (RemapRegisters).

  F3.1/F3.2 (this increment) finish the typed IR and the C++ -> IR lowering in SdDroidCpp, verified by dumping
  the IR. This unit is the scaffold the DEX emitter grows into next. }

interface

uses
  SysUtils, Classes, SdDex, SdDroidIr, SdCppSem;

type
  { one lowered method: its symbol and its IR body (an ikBlock) }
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

{ emit the DEX for a lowered unit (implemented in the next increment) }
function SdDroidEmitDex(Prog: TSdIrProgram; out Dex: string; out DexSize: Integer): Boolean;

implementation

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

function SdDroidEmitDex(Prog: TSdIrProgram; out Dex: string; out DexSize: Integer): Boolean;
begin
  { the DEX emitter is the next increment; until then the lowering is verified by dumping its IR }
  Dex := '';
  DexSize := 0;
  Result := False;
end;

end.
