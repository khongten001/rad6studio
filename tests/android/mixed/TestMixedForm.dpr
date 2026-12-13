program TestMixedForm;
{$APPTYPE CONSOLE}
{ F6.2e (device-free): the C++ front end compiles a real form - a C++ class TForm1 : public TForm whose _DfmLoad
  news an RTL TButton(this) and sets its properties (Parent/Caption/Left/Top/Width/Height) through the imported model,
  and whose constructor and Show are the RTL's. Compile a Pascal program that uses Forms and StdCtrls (so the whole
  control RTL is in one TDexFile), dump the class model, lower the C++ form, emit it INTO that DEX, and check the DEX
  holds LTForm1; : Lforms/TForm; with its <init> and _DfmLoad.

  Usage: TestMixedForm <RtlDir>   -> prints "MIXED FORM OK" on success. }
uses
  SysUtils, Classes, SdDex, SdDroidComp, SdDroidIr, SdDroidGen, SdDroidCpp;

const
  PascalSrc =
    'program RtlUses;'#13#10 +
    'uses Forms, StdCtrls;'#13#10 +
    'begin'#13#10 +
    'end.'#13#10;
  CppSrc =
    'class TForm1 : public TForm {'#10 +
    'public:'#10 +
    '  TForm1(TComponent *Owner) { }'#10 +
    '  void _DfmLoad() {'#10 +
    '    TButton *b = new TButton((TComponent *)this);'#10 +
    '    b->Parent = this;'#10 +
    '    b->Caption = "Hi";'#10 +
    '    b->Left = 20;'#10 +
    '    b->Top = 40;'#10 +
    '    b->Width = 120;'#10 +
    '    b->Height = 50;'#10 +
    '  }'#10 +
    '};'#10 +
    'int main() {'#10 +
    '  TForm1 *f = new TForm1((TComponent *)0);'#10 +
    '  f->Caption = "CppForm";'#10 +
    '  f->Show();'#10 +
    '  return 0;'#10 +
    '}'#10;

var
  RtlDir, TmpDir, PasFile: string;
  SL, Model: TStringList;
  Compiler: TDroidCompiler;
  Prog: TSdIrProgram;
  Errs, GenErrs: TStrings;
  PDex, MergedDex: string;
  I, J: Integer;
  C: TDexClass;
  HasForm, SuperOk, HasInit, HasDfm: Boolean;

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
    Writeln('usage: TestMixedForm <RtlDir>');
    Halt(2);
  end;
  TmpDir := GetEnvironmentVariable('TEMP') + '\cppmixedform';
  ForceDirectories(TmpDir);
  PasFile := TmpDir + '\RtlUses.pas';
  SL := TStringList.Create;
  try SL.Text := PascalSrc; SL.SaveToFile(PasFile); finally SL.Free; end;

  Compiler := TDroidCompiler.Create;
  Model := TStringList.Create;
  Prog := nil; Errs := nil;
  try
    Compiler.AppPackage := 'org.internal.rtl';
    Compiler.SearchPath.Add(RtlDir);
    Write('pascal compile ... ');
    if not Compiler.CompileProgram(PasFile, PDex) then
    begin Writeln('FAILED: ', Compiler.ErrorText, ' @', Compiler.ErrorLine); Halt(1); end;
    Writeln('ok  classes=', Compiler.DexFile.ClassCount, ' dex=', Length(PDex));

    Compiler.DumpModel(Model);
    Writeln('model lines=', Model.Count);
    { show the lines that matter: TForm, TButton, TControl with Show / Caption / Parent / Create }
    for I := 0 to Model.Count - 1 do
      if (Copy(Model[I], 1, 1) = 'C') and
         ((Pos('|TForm|', Model[I]) > 0) or (Pos('|TButton|', Model[I]) > 0) or
          (Pos('|TControl|', Model[I]) > 0) or (Pos('|TWinControl|', Model[I]) > 0) or
          (Pos('|TComponent|', Model[I]) > 0) or (Pos('|TCustomForm|', Model[I]) > 0)) then
        Writeln('   ', Model[I]);
    Writeln('--- Show / SetCaption / SetParent / ctor lines ---');
    for I := 0 to Model.Count - 1 do
      if (Pos('|Show|', Model[I]) > 0) or (Pos('|SetCaption|', Model[I]) > 0) or
         (Pos('|SetParent|', Model[I]) > 0) or (Pos('|<init>|', Model[I]) > 0) or
         (Pos('|Caption|', Model[I]) > 0) or (Pos('|Parent|', Model[I]) > 0) then
        Writeln('   ', Model[I]);
    Writeln;

    Write('cpp lower ... ');
    if not SdCppLowerToIrExt(CppSrc, 'CppUnit.cpp', 'CppUnit', nil, nil, Model, Prog, Errs) then
    begin Writeln('FAILED'); for I := 0 to Errs.Count - 1 do Writeln('  ', Errs[I]); Halt(1); end;
    Writeln('ok  classes=', Prog.Sem.Classes.Count, ' methods=', Prog.Methods.Count);

    Write('emit into the pascal dex ... ');
    GenErrs := nil;
    SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, '');
    if GenErrs.Count > 0 then
    begin Writeln('FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1); end;
    Writeln('ok');

    MergedDex := Compiler.DexFile.Build;
    Writeln('merged dex=', Length(MergedDex), ' classes=', Compiler.DexFile.ClassCount);
    C := FindClassByDesc('LTForm1;');
    HasForm := C <> nil;
    SuperOk := HasForm and (C.Super = 'Lforms/TForm;');
    HasInit := False; HasDfm := False;
    if HasForm then
      for J := 0 to C.MethodCount - 1 do
      begin
        if C.Method(J).Name = '<init>' then HasInit := True;
        if C.Method(J).Name = '_DfmLoad' then HasDfm := True;
      end;
    Writeln('has LTForm1;        = ', BoolToStr(HasForm, True));
    if HasForm then Writeln('  super             = ', C.Super);
    Writeln('TForm1 : TForm      = ', BoolToStr(SuperOk, True));
    Writeln('TForm1 has <init>   = ', BoolToStr(HasInit, True));
    Writeln('TForm1 has _DfmLoad = ', BoolToStr(HasDfm, True));

    if (Copy(MergedDex, 1, 4) = 'dex'#10) and HasForm and SuperOk and HasInit and HasDfm then
      Writeln('MIXED FORM OK')
    else
    begin
      Writeln('MIXED FORM BAD');
      Halt(1);
    end;
  finally
    Model.Free;
    Prog.Free;
    Errs.Free;
    Compiler.Free;
  end;
end.
