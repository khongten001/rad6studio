program TestCppEvalQuery;
{$APPTYPE CONSOLE}
// F7f (device): over a real JDWP session against the running C++ app (TestCppEvalLive's APK, spinning in LCppUnit.work),
// suspend the VM, find the thread whose frame is LCppUnit.work, read work's locals through the JDWP value model, and
// evaluate C++ expressions over them with the real SdDroidCppExpr evaluator - the same evaluator the IDE's C++ debugger
// uses for Evaluate/Modify. Asserts a=4, b=8, x=3, a+b=12. Prints "CPP EVAL LIVE OK".
//
// Usage: TestCppEvalQuery <Port>
uses
  SysUtils, Windows, SdDbgJdwp, SdDroidCppExpr;

type
  { a minimal SdDroidCppExpr environment: only names (the frame's locals) are readable - enough for the expressions here;
    fields/elements fall back to False }
  TQueryEnv = class(TSdCppEvalEnv)
  public
    Names: array of string;
    Vals: array of TJdwpValue;
    Sigs: array of string;
    Slots: array of Integer;
    function Name(const N: string; out V: TJdwpValue; out Sig: string; out Place: TSdCppPlace): Boolean; override;
    function Field(const Recv: TJdwpValue; const RecvSig, N: string; out V: TJdwpValue; out Sig: string;
      out Place: TSdCppPlace): Boolean; override;
    function Element(const Arr: TJdwpValue; const ArrSig: string; Idx: Integer; out V: TJdwpValue; out Sig: string;
      out Place: TSdCppPlace): Boolean; override;
    function MakeString(const S: string): TJdwpValue; override;
    function StringEquals(const A, B: TJdwpValue): Boolean; override;
  end;

function TQueryEnv.Name(const N: string; out V: TJdwpValue; out Sig: string; out Place: TSdCppPlace): Boolean;
var
  I: Integer;
begin
  FillChar(V, SizeOf(V), 0);
  Sig := '';
  FillChar(Place, SizeOf(Place), 0);
  Place.Kind := cpNone;
  Result := False;
  for I := 0 to High(Names) do
    if Names[I] = N then
    begin
      V := Vals[I];
      Sig := Sigs[I];
      Place.Kind := cpSlot;
      Place.Slot := Slots[I];
      Result := True;
      Exit;
    end;
end;

function TQueryEnv.Field(const Recv: TJdwpValue; const RecvSig, N: string; out V: TJdwpValue; out Sig: string;
  out Place: TSdCppPlace): Boolean;
begin
  FillChar(V, SizeOf(V), 0); Sig := ''; FillChar(Place, SizeOf(Place), 0); Place.Kind := cpNone; Result := False;
end;

function TQueryEnv.Element(const Arr: TJdwpValue; const ArrSig: string; Idx: Integer; out V: TJdwpValue; out Sig: string;
  out Place: TSdCppPlace): Boolean;
begin
  FillChar(V, SizeOf(V), 0); Sig := ''; FillChar(Place, SizeOf(Place), 0); Place.Kind := cpNone; Result := False;
end;

function TQueryEnv.MakeString(const S: string): TJdwpValue;
begin
  FillChar(Result, SizeOf(Result), 0); Result.Tag := 's'; Result.Obj := 0;
end;

function TQueryEnv.StringEquals(const A, B: TJdwpValue): Boolean;
begin
  Result := False;
end;

var
  C: TJdwpClient;
  ClassId, WorkM: TJdwpId;
  Members: TJdwpMembers;
  Vars: TJdwpVariables;
  Threads: TJdwpValues;
  Frames: TJdwpFrames;
  Values: TJdwpValues;
  Slots: array of Integer;
  Tags, Line: string;
  I, J, T0: Integer;
  Found: Boolean;
  ThreadId, FrameId: TJdwpId;
  Env: TQueryEnv;
  V: TJdwpValue;
  Sig: string;
  Place: TSdCppPlace;
  Asg: Boolean;
  Err: string;
  Fail: Integer;

  function EvalInt(const Expr: string; out Ok: Boolean): Int64;
  var VV: TJdwpValue; Sg: string; Pl: TSdCppPlace; Assignable: Boolean; Er: string;
  begin
    Result := 0; Ok := False;
    if not SdCppEval(Env, Expr, VV, Sg, Pl, Assignable, Er) then begin Writeln('  eval "', Expr, '" failed: ', Er); Exit; end;
    if (VV.Tag = 'D') or (VV.Tag = 'F') then Result := Trunc(VV.Float) else Result := VV.Int;
    Ok := True;
  end;

  procedure Chk(const Expr: string; Want: Int64);
  var Ok: Boolean; Got: Int64;
  begin
    Got := EvalInt(Expr, Ok);
    if not Ok then begin Inc(Fail); Exit; end;
    if Got <> Want then
    begin Writeln('  FAIL ', Expr, ': got ', Got, ' want ', Want); Inc(Fail); end
    else Writeln('  ', Expr, ' = ', Got);
  end;

begin
  if ParamCount < 1 then begin Writeln('usage: TestCppEvalQuery <Port>'); Halt(2); end;
  try C := TJdwpClient.Create(StrToInt(ParamStr(1))); except on E: Exception do begin Writeln('CONNECT FAIL: ', E.Message); Halt(1); end; end;
  Fail := 0;
  try
    { wait for LCppUnit to load - the app runs main()->work() and spins, so the class stays loaded }
    ClassId := 0; T0 := GetTickCount;
    while (GetTickCount - T0 < 12000) and (ClassId = 0) do
    begin
      Sleep(150);
      ClassId := C.ClassBySignature('LCppUnit;');
    end;
    if ClassId = 0 then begin Writeln('LCppUnit NOT LOADED'); Halt(3); end;

    Members := C.Methods(ClassId);
    WorkM := 0;
    for I := 0 to High(Members) do
      if Members[I].Name = 'work' then begin WorkM := Members[I].Id; Break; end;
    if WorkM = 0 then begin Writeln('work NOT FOUND'); Halt(3); end;

    { suspend every thread, then find the one stopped in LCppUnit.work }
    C.Suspend;
    ThreadId := 0; FrameId := 0;
    Found := False;
    Threads := C.AllThreads;
    for I := 0 to High(Threads) do
    begin
      Frames := C.Frames(Threads[I].Obj);
      for J := 0 to High(Frames) do
        if (Frames[J].Loc.Cls = ClassId) and (Frames[J].Loc.Method = WorkM) then
        begin
          ThreadId := Threads[I].Obj; FrameId := Frames[J].Id; Found := True; Break;
        end;
      if Found then Break;
    end;
    if not Found then
    begin
      Writeln('no frame in LCppUnit.work (threads=', Length(Threads), ')');
      C.Resume;
      Halt(4);
    end;

    Vars := C.VariableTable(ClassId, WorkM);
    SetLength(Slots, Length(Vars));
    Tags := '';
    Line := '';
    for I := 0 to High(Vars) do
    begin
      Slots[I] := Vars[I].Slot;
      Tags := Tags + JdwpTagOf(Vars[I].Signature);
      Line := Line + ' ' + Vars[I].Name + ':' + Vars[I].Signature;
    end;
    Writeln('work vars:', Line);
    Values := C.FrameValues(ThreadId, FrameId, Slots, Tags);

    Env := TQueryEnv.Create;
    try
      SetLength(Env.Names, Length(Vars));
      SetLength(Env.Vals, Length(Vars));
      SetLength(Env.Sigs, Length(Vars));
      SetLength(Env.Slots, Length(Vars));
      for I := 0 to High(Vars) do
      begin
        Env.Names[I] := Vars[I].Name;
        Env.Sigs[I] := Vars[I].Signature;
        Env.Slots[I] := Vars[I].Slot;
        if I <= High(Values) then Env.Vals[I] := Values[I];
      end;
      Chk('x', 3);
      Chk('a', 4);
      Chk('b', 8);
      Chk('a + b', 12);
      Chk('a * 2 + b', 16);
      Chk('(a + b) / 4', 3);
    finally
      Env.Free;
    end;

    C.Resume;
    if Fail = 0 then
    begin
      Writeln('CPP EVAL LIVE OK');
    end
    else
    begin
      Writeln('CPP EVAL LIVE FAIL ', Fail);
      Halt(5);
    end;
  finally
    C.Free;
  end;
end.
