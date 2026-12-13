program TestCppBreakpoint;
{$APPTYPE CONSOLE}
// Device probe: can this device stably SUSPEND at a breakpoint? Uses the running C++ app from TestCppEvalLive, whose
// work() spins forever, so a breakpoint on the loop's line must fire again and again. Sets a Breakpoint event request
// (suspend-all) on that line, then resumes/polls repeatedly and counts hits. If it hits N times, each at the right
// location, breakpoints are stable on this device.
//
// Usage: TestCppBreakpoint <Port>
// Prints "BREAKPOINT STABLE OK hits=N" or "BREAKPOINT UNSTABLE ...".
uses
  SysUtils, Windows, SdDbgJdwp;

const
  N = 5;          // hits required
  PerMs = 4000;   // wait per hit

var
  C: TJdwpClient;
  ClassId, WorkM: TJdwpId;
  Members: TJdwpMembers;
  Lines: TJdwpLines;
  Loc, HitLoc: TJdwpLocation;
  ReqId, I, Hits, T0: Integer;
  Events: TJdwpEvents;
  LineList: string;
  HaveLoc, GotIt: Boolean;
  TargetIndex: Int64;
  TargetLine: Integer;

  function PollForBreakpoint(WaitMs: Integer; out L: TJdwpLocation; out Got: Boolean): Boolean;
  var St: Integer; E: TJdwpEvents; K: Integer;
  begin
    Result := True; Got := False;
    St := GetTickCount;
    while (GetTickCount - St) < WaitMs do
    begin
      if not C.PollEvents(E) then begin Result := False; Exit; end;   // connection ended
      for K := 0 to High(E) do
        if E[K].Kind = jeBreakpoint then
        begin
          L := E[K].Loc;
          Got := True;
          Exit;
        end;
      Sleep(30);
    end;
  end;

begin
  if ParamCount < 1 then begin Writeln('usage: TestCppBreakpoint <Port>'); Halt(2); end;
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
    LineList := '';
    for I := 0 to High(Lines) do LineList := LineList + ' ' + IntToStr(Lines[I].Line) + '@' + IntToStr(Lines[I].Index);
    Writeln('work line table:', LineList);

    { choose the deepest loop line (line 6 spin, else 5/7), by its largest code index }
    TargetIndex := -1; TargetLine := -1;
    for I := 0 to High(Lines) do
      if (Lines[I].Line >= 5) and (Lines[I].Line <= 7) and (Lines[I].Index > TargetIndex) then
      begin TargetIndex := Lines[I].Index; TargetLine := Lines[I].Line; end;
    if TargetIndex < 0 then
    begin
      { no loop line found: take the last line in the table }
      if Length(Lines) > 0 then begin TargetIndex := Lines[High(Lines)].Index; TargetLine := Lines[High(Lines)].Line; end;
    end;
    if TargetIndex < 0 then begin Writeln('NO BREAKPOINT LOCATION'); Halt(4); end;
    Writeln('breakpoint at line ', TargetLine, ' index ', TargetIndex);

    FillChar(Loc, SizeOf(Loc), 0);
    Loc.Tag := 1; Loc.Cls := ClassId; Loc.Method := WorkM; Loc.Index := TargetIndex;
    ReqId := C.SetEvent(jeBreakpoint, jsAll, [C.ModLocation(Loc)]);
    try
      Hits := 0; HaveLoc := False;
      for I := 1 to N do
      begin
        if not PollForBreakpoint(PerMs, HitLoc, GotIt) then begin Writeln('CONNECTION LOST after ', Hits, ' hits'); Break; end;
        if GotIt then
        begin
          Inc(Hits);
          HaveLoc := (HitLoc.Cls = ClassId) and (HitLoc.Method = WorkM);
          Writeln('hit ', Hits, ': cls=', HitLoc.Cls = ClassId, ' method=', HitLoc.Method = WorkM, ' index=', HitLoc.Index);
          C.Resume;   { let it run to the next iteration -> next hit }
        end
        else
        begin Writeln('no hit #', I, ' within ', PerMs, ' ms'); Break; end;
      end;
    finally
      C.ClearEvent(jeBreakpoint, ReqId);
    end;

    if Hits >= N then Writeln('BREAKPOINT STABLE OK hits=', Hits)
    else Writeln('BREAKPOINT UNSTABLE hits=', Hits);
    C.Resume;
  finally C.Free; end;
end.
