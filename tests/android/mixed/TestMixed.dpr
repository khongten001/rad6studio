program TestMixed;
{$APPTYPE CONSOLE}
{ F6.1 mixed-DEX proof, no device needed: compile a small Pascal program that declares TBase (the Pascal front end
  writes the RTL's classes into one TDexFile), then lower a C++ class TDerived : public TBase and emit it INTO that
  same TDexFile, then Build once. The one DEX must hold both classes and TDerived's super must be TBase.

  Usage: TestMixed <RtlDir>   (RtlDir = source\android\rtl). Prints "MIXED DEX OK" on success. }
uses
  SysUtils, Classes, SdDex, SdDroidComp, SdDroidIr, SdDroidGen, SdDroidCpp;

const
  PascalSrc =
    'program Base;'#13#10 +
    'type'#13#10 +
    '  TBase = class(TObject)'#13#10 +
    '  public'#13#10 +
    '    function Twice(X: Integer): Integer;'#13#10 +
    '  end;'#13#10 +
    'function TBase.Twice(X: Integer): Integer;'#13#10 +
    'begin'#13#10 +
    '  Result := X * 2;'#13#10 +
    'end;'#13#10 +
    'begin'#13#10 +
    'end.'#13#10;
  CppSrc =
    'class TDerived : public TBase {'#10 +
    'public:'#10 +
    '  TDerived() { }'#10 +
    '  int Quad(int x) { return x + x; }'#10 +
    '};'#10;

var
  TmpDir, PasFile, RtlDir: string;
  SL: TStringList;
  Compiler: TDroidCompiler;
  Prog: TSdIrProgram;
  Ext, Errs: TStrings;
  GenErrs: TStrings;
  PascalDex, MergedDex: string;
  I, J: Integer;
  C: TDexClass;
  HasBase, HasDerived, SuperOk: Boolean;

  function FindClassByDesc(const D: string): TDexClass;
  var K: Integer;
  begin
    Result := nil;
    for K := 0 to Compiler.DexFile.ClassCount - 1 do
      if Compiler.DexFile.ClassAt(K).Desc = D then begin Result := Compiler.DexFile.ClassAt(K); Exit; end;
  end;

begin
  RtlDir := ParamStr(1);
  if (RtlDir = '') or not DirectoryExists(RtlDir) then
  begin
    Writeln('usage: TestMixed <RtlDir>');
    Halt(2);
  end;

  TmpDir := GetEnvironmentVariable('TEMP') + '\cppmixed';
  ForceDirectories(TmpDir);
  PasFile := TmpDir + '\Base.pas';
  SL := TStringList.Create;
  try SL.Text := PascalSrc; SL.SaveToFile(PasFile); finally SL.Free; end;

  Compiler := TDroidCompiler.Create;
  try
    Compiler.AppPackage := 'org.test.base';
    Compiler.SearchPath.Add(RtlDir);
    Write('pascal compile ... ');
    if not Compiler.CompileProgram(PasFile, PascalDex) then
    begin
      Writeln('FAILED: ', Compiler.ErrorText, ' @', Compiler.ErrorLine);
      Halt(1);
    end;
    Writeln('ok  dex=', Length(PascalDex), ' bytes, classes=', Compiler.DexFile.ClassCount);

    { the C++ class extends the Pascal class TBase, imported by its descriptor }
    Ext := TStringList.Create;
    Errs := nil;
    Prog := nil;
    try
      Ext.Add('TBase=Lbase/TBase;');
      Write('cpp lower ... ');
      if not SdCppLowerToIrExt(CppSrc, 'CppUnit.cpp', 'CppUnit', Ext, nil, nil, Prog, Errs) then
      begin
        Writeln('FAILED'); for I := 0 to Errs.Count - 1 do Writeln('  ', Errs[I]); Halt(1);
      end;
      Writeln('ok  classes=', Prog.Sem.Classes.Count, ' methods=', Prog.Methods.Count);

      Write('emit into the pascal dex ... ');
      GenErrs := nil;
      SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, '');
      if GenErrs.Count > 0 then
      begin
        Writeln('FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1);
      end;
      Writeln('ok');
      GenErrs.Free;

      MergedDex := Compiler.DexFile.Build;
      Writeln('merged dex=', Length(MergedDex), ' bytes, classes=', Compiler.DexFile.ClassCount);

      HasBase := FindClassByDesc('Lbase/TBase;') <> nil;
      C := FindClassByDesc('LTDerived;');
      HasDerived := C <> nil;
      SuperOk := HasDerived and (C.Super = 'Lbase/TBase;');
      Writeln('has Lbase/TBase; = ', BoolToStr(HasBase, True));
      if HasDerived then Writeln('has LTDerived;   = True  super=', C.Super)
      else Writeln('has LTDerived;   = False');
      Writeln('TDerived : TBase = ', BoolToStr(SuperOk, True));

      if HasDerived then
      begin
        J := 0;
        for I := 0 to C.MethodCount - 1 do if C.Method(I).Name = 'Quad' then Inc(J);
        Writeln('TDerived has Quad = ', BoolToStr(J = 1, True));
      end;

      if (Copy(MergedDex, 1, 4) = 'dex'#10) and HasBase and HasDerived and SuperOk then
      begin
        Writeln('MIXED DEX OK');
        Prog.Free;
      end
      else
      begin
        Writeln('MIXED DEX BAD');
        Prog.Free;
        Halt(1);
      end;
    finally
      Ext.Free;
      Errs.Free;
    end;
  finally
    Compiler.Free;
  end;
end.
