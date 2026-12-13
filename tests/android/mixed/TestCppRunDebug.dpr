program TestCppRunDebug;
{$APPTYPE CONSOLE}
// F7i (device): the new C++ Run-debug flow end to end. The app is started NORMALLY (am start, no -D) - the change from
// 'am start -D'. Then, exactly as SdDroidDebug.Start now does for a C++ program: attach, Suspend the VM while setting
// up, set a breakpoint in work(), Resume, and confirm the breakpoint fires and its locals read x=3, a=4, b=8.
// Prints "CPP RUN DEBUG OK".
//
// Usage: TestCppRunDebug <Port>
uses
  SysUtils, Windows, SdDbgJdwp;

var
  C: TJdwpClient;
  ClassId, WorkM: TJdwpId;
  Members: TJdwpMembers;
  Lines: TJdwpLines;
  Loc: TJdwpLocation;
  ReqId, I, T0: Integer;
  TargetIndex: Int64;
  Events: TJdwpEvents;
  Ev: TJdwpEvent;
  Got, Found: Boolean;
  Threads: TJdwpValues;
  Frames: TJdwpFrames;
  FrameId: TJdwpId;
  Vars: TJdwpVariables;
  Slots: array of Integer;
  Tags: string;
  Values: TJdwpValues;
  K: Integer;
  AV, BV, XV: Int64;
  HasA, HasB, HasX: Boolean;

  function PollKind(WantKind: Byte; WaitMs: Integer; out E: TJdwpEvent): Boolean;
  var St: Integer; Es: TJdwpEvents; J: Integer;
  begin
    Result := True; FillChar(E, SizeOf(E), 0); Got := False;
    St := GetTickCount;
    while (GetTickCount - St) < WaitMs do
    begin
      if not C.PollEvents(Es) then begin Result := False; Exit; end;
      for J := 0 to High(Es) do
        if Es[J].Kind = WantKind then begin E := Es[J]; Got := True; Exit; end;
      Sleep(25);
    end;
  end;

begin
  if ParamCount < 1 then begin Writeln('usage: TestCppRunDebug <Port>'); Halt(2); end;
  try C := TJdwpClient.Create(StrToInt(ParamStr(1))); except on E: Exception do begin Writeln('CONNECT FAIL: ', E.Message); Halt(1); end; end;
  try
    { --- what SdDroidDebug.Start now does for a C++ program: attach to the running app, hold the VM, set up, resume --- }
    C.Suspend;
    ClassId := 0; T0 := GetTickCount;
    while (GetTickCount - T0 < 10000) and (ClassId = 0) do Sleep(150);
    ClassId := C.ClassBySignature('LCppUnit;');
    if ClassId = 0 then begin Writeln('LCppUnit NOT LOADED'); Halt(3); end;
    Members := C.Methods(ClassId);
    WorkM := 0;
    for I := 0 to High(Members) do if Members[I].Name = 'work' then begin WorkM := Members[I].Id; Break; end;
    if WorkM = 0 then begin Writeln('work NOT FOUND'); Halt(3); end;
    Lines := C.LineTable(ClassId, WorkM);
    TargetIndex := -1;
    for I := 0 to High(Lines) do
      if (Lines[I].Line >= 5) and (Lines[I].Line <= 7) and (Lines[I].Index > TargetIndex) then
        TargetIndex := Lines[I].Index;
    if TargetIndex < 0 then begin Writeln('NO LOOP LINE'); Halt(4); end;
    FillChar(Loc, SizeOf(Loc), 0);
    Loc.Tag := 1; Loc.Cls := ClassId; Loc.Method := WorkM; Loc.Index := TargetIndex;
    ReqId := C.SetEvent(jeBreakpoint, jsAll, [C.ModLocation(Loc)]);
    C.Resume;   { release the setup hold; the loop hits the breakpoint at once }
    try
      if not PollKind(jeBreakpoint, 6000, Ev) or not Got then
      begin Writeln('breakpoint did not fire after normal start'); Halt(5); end;
      Writeln('stopped at index ', Ev.Loc.Index, ' after a NORMAL start (no -D)');

      { read the work frame's locals }
      Found := False; FrameId := 0;
      Threads := C.AllThreads;
      for K := 0 to High(Threads) do
      begin
        Frames := C.Frames(Threads[K].Obj);
        for I := 0 to High(Frames) do
          if (Frames[I].Loc.Cls = ClassId) and (Frames[I].Loc.Method = WorkM) then
          begin FrameId := Frames[I].Id; Found := True; Break; end;
        if Found then Break;
      end;
      if not Found then begin Writeln('work frame not found at the stop'); Halt(6); end;
      Vars := C.VariableTable(ClassId, WorkM);
      SetLength(Slots, Length(Vars));
      Tags := '';
      for I := 0 to High(Vars) do begin Slots[I] := Vars[I].Slot; Tags := Tags + JdwpTagOf(Vars[I].Signature); end;
      Values := C.FrameValues(Threads[K].Obj, FrameId, Slots, Tags);
      HasA := False; HasB := False; HasX := False; AV := 0; BV := 0; XV := 0;
      for I := 0 to High(Vars) do
        if I <= High(Values) then
        begin
          if Vars[I].Name = 'a' then begin HasA := True; AV := Values[I].Int; end;
          if Vars[I].Name = 'b' then begin HasB := True; BV := Values[I].Int; end;
          if Vars[I].Name = 'x' then begin HasX := True; XV := Values[I].Int; end;
        end;
      Writeln('locals at the stop: x=', XV, ' a=', AV, ' b=', BV);
      C.Resume;
      if HasA and HasB and HasX and (XV = 3) and (AV = 4) and (BV = 8) then
        Writeln('CPP RUN DEBUG OK (normal start + attach, suspend-setup, breakpoint, locals)')
      else
        Writeln('CPP RUN DEBUG PARTIAL');
    finally
      C.ClearEvent(jeBreakpoint, ReqId);
    end;
  finally C.Free; end;
end.
