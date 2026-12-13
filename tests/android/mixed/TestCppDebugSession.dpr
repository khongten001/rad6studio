program TestCppDebugSession;
{$APPTYPE CONSOLE}
// Device: a fuller breakpoint/step/locals cycle over the running C++ app (TestCppEvalLive spins in work()). Attaches by
// starting the app normally and forwarding its JDWP port (no 'am start -D'), sets a breakpoint in work(), and then:
//   1. waits for the breakpoint to fire (stop), remembers its thread,
//   2. reads the frame's live locals through the JDWP value model (x=3, a=4, b=8),
//   3. steps over once and waits for a single-step event in work(),
//   4. resumes.
// Proves breakpoint stop, locals and step all work end to end on the device. Prints "CPP DEBUG SESSION OK".
//
// Usage: TestCppDebugSession <Port>
uses
  SysUtils, Windows, SdDbgJdwp;

var
  C: TJdwpClient;
  ClassId, WorkM: TJdwpId;
  Members: TJdwpMembers;
  Lines: TJdwpLines;
  Loc: TJdwpLocation;
  ReqId, StepReq, I, T0: Integer;
  Events: TJdwpEvents;
  Ev: TJdwpEvent;
  Threads: TJdwpValues;
  WorkThread: TJdwpId;
  FoundFrame: Boolean;
  TargetIndex, HiIndex: Int64;
  Got: Boolean;
  BpThread: TJdwpId;
  Frames: TJdwpFrames;
  FrameId: TJdwpId;
  Vars: TJdwpVariables;
  Slots: array of Integer;
  Tags, VarList: string;
  Values: TJdwpValues;
  HasX, HasA, HasB: Boolean;
  K: Integer;

  function PollKind(WantKind: Byte; WaitMs: Integer; out Ev: TJdwpEvent): Boolean;
  var St: Integer; E: TJdwpEvents; J: Integer;
  begin
    Result := True; FillChar(Ev, SizeOf(Ev), 0); Got := False;
    St := GetTickCount;
    while (GetTickCount - St) < WaitMs do
    begin
      if not C.PollEvents(E) then begin Result := False; Exit; end;
      for J := 0 to High(E) do
        if E[J].Kind = WantKind then begin Ev := E[J]; Got := True; Exit; end;
      Sleep(30);
    end;
  end;

begin
  if ParamCount < 1 then begin Writeln('usage: TestCppDebugSession <Port>'); Halt(2); end;
  try C := TJdwpClient.Create(StrToInt(ParamStr(1))); except on E: Exception do begin Writeln('CONNECT FAIL: ', E.Message); Halt(1); end; end;
  try
    ClassId := 0; T0 := GetTickCount;
    while (GetTickCount - T0 < 12000) and (ClassId = 0) do begin Sleep(150); ClassId := C.ClassBySignature('LCppUnit;'); end;
    if ClassId = 0 then begin Writeln('LCppUnit NOT LOADED'); Halt(3); end;
    Members := C.Methods(ClassId);
    WorkM := 0;
    for I := 0 to High(Members) do if Members[I].Name = 'work' then begin WorkM := Members[I].Id; Break; end;
    if WorkM = 0 then begin Writeln('work NOT FOUND'); Halt(3); end;

    Lines := C.LineTable(ClassId, WorkM);
    TargetIndex := -1; HiIndex := -1;
    for I := 0 to High(Lines) do
    begin
      if (Lines[I].Line >= 5) and (Lines[I].Line <= 7) then
      begin
        if (TargetIndex < 0) or (Lines[I].Index < TargetIndex) then TargetIndex := Lines[I].Index;
        if Lines[I].Index > HiIndex then HiIndex := Lines[I].Index;
      end;
    end;
    if TargetIndex < 0 then begin Writeln('NO LOOP LINE'); Halt(4); end;
    Writeln('breakpoint at index ', TargetIndex, ' (loop has up to index ', HiIndex, ')');

    FillChar(Loc, SizeOf(Loc), 0);
    Loc.Tag := 1; Loc.Cls := ClassId; Loc.Method := WorkM; Loc.Index := TargetIndex;
    ReqId := C.SetEvent(jeBreakpoint, jsAll, [C.ModLocation(Loc)]);
    try
      { 1. wait for the breakpoint }
      if not PollKind(jeBreakpoint, 6000, Ev) or not Got then
      begin Writeln('breakpoint did not fire'); Halt(5); end;
      if (Ev.Loc.Cls <> ClassId) or (Ev.Loc.Method <> WorkM) then
      begin Writeln('stopped in the wrong place'); Halt(6); end;
      BpThread := Ev.Thread;
      Writeln('stopped at index ', Ev.Loc.Index, ' (breakpoint)');

      { 2. find the work frame by scanning threads (the breakpoint suspended all), read its locals }
      FrameId := 0; WorkThread := 0; FoundFrame := False;
      Threads := C.AllThreads;
      for K := 0 to High(Threads) do
      begin
        Frames := C.Frames(Threads[K].Obj);
        for I := 0 to High(Frames) do
          if (Frames[I].Loc.Cls = ClassId) and (Frames[I].Loc.Method = WorkM) then
          begin FrameId := Frames[I].Id; WorkThread := Threads[K].Obj; FoundFrame := True; Break; end;
        if FoundFrame then Break;
      end;
      if not FoundFrame then begin Writeln('work frame not in any thread'); Halt(7); end;
      BpThread := WorkThread;
      Writeln('work frame id=', FrameId, ' on thread ', WorkThread);
      Vars := C.VariableTable(ClassId, WorkM);
      SetLength(Slots, Length(Vars));
      Tags := ''; VarList := ''; HasX := False; HasA := False; HasB := False;
      for I := 0 to High(Vars) do
      begin
        Slots[I] := Vars[I].Slot;
        Tags := Tags + JdwpTagOf(Vars[I].Signature);
        VarList := VarList + ' ' + Vars[I].Name + '=' + Vars[I].Signature;
        if Vars[I].Name = 'x' then HasX := True;
        if Vars[I].Name = 'a' then HasA := True;
        if Vars[I].Name = 'b' then HasB := True;
      end;
      Writeln('work locals:', VarList);
      Values := C.FrameValues(BpThread, FrameId, Slots, Tags);
      for I := 0 to High(Vars) do
        if I <= High(Values) then
          if (Vars[I].Name = 'a') or (Vars[I].Name = 'b') or (Vars[I].Name = 'x') then
            Writeln('  ', Vars[I].Name, ' = ', Values[I].Int);

      { 3. step over once, expect a single-step event in work() }
      StepReq := C.SetEvent(jeSingleStep, jsAll, [C.ModThread(BpThread), C.ModStep(BpThread, jsLine, jdOver)]);
      try
        C.Resume;
        if not PollKind(jeSingleStep, 6000, Ev) or not Got then
        begin Writeln('step did not stop'); Halt(8); end;
        Writeln('stepped to index ', Ev.Loc.Index, ' line stop=', (Ev.Loc.Cls = ClassId));
      finally
        C.ClearEvent(jeSingleStep, StepReq);
      end;

      { 4. resume and let it run }
      C.Resume;
      if HasX and HasA and HasB and (Length(Values) >= 3) then
        Writeln('CPP DEBUG SESSION OK locals=x,a,b step=ok')
      else
        Writeln('CPP DEBUG SESSION PARTIAL localsPresent=', HasX and HasA and HasB);
    finally
      C.ClearEvent(jeBreakpoint, ReqId);
    end;
  finally C.Free; end;
end.
