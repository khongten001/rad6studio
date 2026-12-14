program TestArrayReject;
{$APPTYPE CONSOLE}
// F4 cleanup gate (device-free): the previously silent miscompiles now fail with a clear error.
//   - static array declarations (global / local / class field) -> 'static arrays are not supported on Android yet'
// Set<T> and DynamicArray<T> are supported (F4): a set is an int of bits, a dynamic array a Java array - they lower.
// while ordinary array *indexing* on an RTL default array property still lowers (regression).
//
// Usage: TestArrayReject <RtlDir>   -> "ARRAY REJECT OK" when every case behaves as required.
uses SysUtils, Classes, SdDex, SdDroidComp, SdDroidIr, SdDroidGen, SdDroidCpp;

const
  Pas =
    'program RtlUses;'#13#10 + 'uses Classes;'#13#10 + 'begin'#13#10 + 'end.'#13#10;

var
  RtlDir, TmpDir, PasFile: string;
  SL, Model, Errs: TStringList;
  C: TDroidCompiler;
  Prog: TSdIrProgram;
  Dex: string;

  function Lower(Src: string; out Ok: Boolean; out Joined: string): Boolean;
  var I: Integer; E: TStrings;
  begin
    Prog := nil; E := nil;
    Ok := SdCppLowerToIrExt(Src, 'T.cpp', 'CppUnit', nil, nil, Model, Prog, E);
    Joined := '';
    if E <> nil then for I := 0 to E.Count - 1 do Joined := Joined + ' | ' + E[I];
    if Prog <> nil then Prog.Free;
    if E <> nil then E.Free;
    Result := True;
  end;

  procedure ExpectFail(const Name, Src, Needle: string; var Bad: Boolean);
  var Ok: Boolean; Msg: string;
  begin
    Lower(Src, Ok, Msg);
    if Ok then begin Writeln('FAIL ', Name, ': lowered without error'); Bad := True; end
    else if Pos(Needle, Msg) = 0 then begin Writeln('FAIL ', Name, ': wrong message: ', Msg); Bad := True; end
    else Writeln('ok   ', Name, '  ->  ', Trim(StringReplace(Msg, '|', '', [])));
  end;

  procedure ExpectOk(const Name, Src: string; var Bad: Boolean);
  var Ok: Boolean; Msg: string;
  begin
    Lower(Src, Ok, Msg);
    if not Ok then begin Writeln('FAIL ', Name, ': error: ', Msg); Bad := True; end
    else Writeln('ok   ', Name, '  (lowered)');
  end;

var
  Bad: Boolean;
begin
  RtlDir := ParamStr(1);
  TmpDir := GetEnvironmentVariable('TEMP') + '\cpparrayreject';
  ForceDirectories(TmpDir);
  PasFile := TmpDir + '\RtlUses.pas';
  SL := TStringList.Create;
  try SL.Text := Pas; SL.SaveToFile(PasFile); finally SL.Free; end;

  C := TDroidCompiler.Create;
  Model := TStringList.Create;
  try
    C.AppPackage := 'org.internal.rtl';
    C.SearchPath.Add(RtlDir);
    if not C.CompileProgram(PasFile, Dex) then begin Writeln('pascal FAIL ', C.ErrorText); Halt(1); end;
    C.DumpModel(Model);

    Bad := False;
    { static arrays at each declaration site }
    ExpectFail('local static array',
      'int main() { int a[10]; return 0; }', 'static arrays are not supported', Bad);
    ExpectFail('global static array',
      'int g[4];'#10'int main() { return 0; }', 'static arrays are not supported', Bad);
    ExpectFail('class field static array',
      'class C { public: int f[3]; int x() { return 0; } };'#10'int main() { return 0; }',
      'static arrays are not supported', Bad);
    { the containers are supported now: Set<T> (an int of bits) and DynamicArray<T> (a Java array) }
    ExpectOk('DynamicArray<> type (a Java array)',
      'int main() { DynamicArray<int> d; d.Length = 3; d[0] = 1; return d[0] + d.Length; }', Bad);
    ExpectOk('Set<> type (an int of bits)',
      'enum E { A, B }; int main() { Set<E> s; s << A; s >> B; if (s.Contains(A)) return s * s; return 0; }', Bad);
    { regression: array indexing on an RTL default array property still lowers }
    ExpectOk('TStrings indexing (regression)',
      'int main() { TStringList *sl = new TStringList(); sl[0] = "x"; return sl->IndexOf(sl[0]); }', Bad);

    if Bad then begin Writeln('ARRAY REJECT FAIL'); Halt(1); end;
    Writeln('ARRAY REJECT OK');
  finally
    Model.Free; C.Free;
  end;
end.
