program TestCppExcProbe;
{$APPTYPE CONSOLE}
// F7h (device): observe the C++ app's 'throw' over JDWP. Sets a catch-all exception request (all classes, caught+uncaught)
// and polls; prints the class of each exception event and its Caught flag. Succeeds if it sees at least one event in the
// program's own exception class (LMyErr;) that is flagged Caught=True - proving a caught C++ throw is observable (what a
// "stop on exceptions" needs).
// Usage: TestCppExcProbe <Port>
uses
  SysUtils, Windows, SdDbgJdwp;

var
  C: TJdwpClient;
  T0: Integer;
  Events: TJdwpEvents;
  I: Integer;
  ReqId: Integer;
  CaughtProgram, TotalProgram: Integer;
  Sig: string;
  SawThrowClass: Boolean;
begin
  if ParamCount < 1 then begin Writeln('usage: TestCppExcProbe <Port>'); Halt(2); end;
  try C := TJdwpClient.Create(StrToInt(ParamStr(1))); except on E: Exception do begin Writeln('CONNECT FAIL: ', E.Message); Halt(1); end; end;
  CaughtProgram := 0; TotalProgram := 0; SawThrowClass := False;
  try
    { wait for the unit to be loaded so the throw loop is running }
    T0 := GetTickCount;
    while (GetTickCount - T0 < 10000) and (C.ClassBySignature('LCppUnit;') = 0) do Sleep(150);
    { catch-all exceptions, caught and uncaught }
    ReqId := C.SetEvent(jeException, jsAll, [C.ModException(0, True, True)]);
    try
      T0 := GetTickCount;
      while (GetTickCount - T0 < 8000) do
      begin
        if not C.PollEvents(Events) then begin Writeln('CONNECTION LOST'); Break; end;
        for I := 0 to High(Events) do
          if Events[I].Kind = jeException then
          begin
            Sig := '';
            if Events[I].Exception.Obj <> 0 then Sig := C.ObjectSignature(Events[I].Exception.Obj);
            if Pos('MyErr', Sig) > 0 then
            begin
              SawThrowClass := True;
              Inc(TotalProgram);
              if Events[I].Caught then Inc(CaughtProgram);
              Writeln('program exception: class=', Sig, ' caught=', Events[I].Caught);
            end;
          end;
        { the request suspends all on each exception: let it run to the next throw }
        if Length(Events) > 0 then C.Resume;
        Events := nil;
        Sleep(20);
        if TotalProgram >= 3 then Break;   { seen enough }
      end;
    finally
      C.ClearEvent(jeException, ReqId);
    end;
    if CaughtProgram > 0 then
      Writeln('CPP EXCEPTION CAUGHT OK programThrows=', TotalProgram, ' caught=', CaughtProgram)
    else if SawThrowClass then
      Writeln('CPP EXCEPTION SEEN BUT NOT CAUGHT throws=', TotalProgram)
    else
      Writeln('CPP EXCEPTION NONE SEEN');
    C.Resume;
  finally C.Free; end;
end.
