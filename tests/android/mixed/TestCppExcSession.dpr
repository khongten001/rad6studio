program TestCppExcSession;
{$APPTYPE CONSOLE}
// F7h (device): the per-class exception request the debug session now uses for C++ - locate the program's own Throwable
// class (the thrown MyErr, found among all classes, not a Java/Android one) and register ModException(thatId, True, True)
// for that class only (caught+uncaught), then confirm the app's 'throw' stops the VM as a caught exception event.
// This mirrors SdDroidDebug.AddClass (ExtendsThrowable + per-class request). Prints "CPP EXC SESSION OK".
// Usage: TestCppExcSession <Port>
uses
  SysUtils, Windows, SdDbgJdwp;

var
  C: TJdwpClient;
  T0, I, ReqId: Integer;
  Classes: TJdwpClasses;
  ThrowId: TJdwpId;
  Events: TJdwpEvents;
  Sig: string;
  Hits, Caught: Integer;
  Sid: TJdwpId;
  K: Integer;
  IsThrowable: Boolean;

  function ExtendsThrowable(Id: TJdwpId): Boolean;
  var Cur: TJdwpId; N: Integer;
  begin
    Result := False; Cur := Id; N := 0;
    while (Cur <> 0) and (N < 64) do
    begin
      if C.Signature(Cur) = 'Ljava/lang/Throwable;' then begin Result := True; Exit; end;
      Cur := C.Superclass(Cur);
      Inc(N);
    end;
  end;

begin
  if ParamCount < 1 then begin Writeln('usage: TestCppExcSession <Port>'); Halt(2); end;
  try C := TJdwpClient.Create(StrToInt(ParamStr(1))); except on E: Exception do begin Writeln('CONNECT FAIL: ', E.Message); Halt(1); end; end;
  try
    T0 := GetTickCount;
    while (GetTickCount - T0 < 10000) and (C.ClassBySignature('LCppUnit;') = 0) do Sleep(150);
    { find the program's own throwable class: an 'L...;' class whose name has MyErr and which extends Throwable }
    ThrowId := 0;
    Classes := C.AllClasses;
    for I := 0 to High(Classes) do
    begin
      Sig := Classes[I].Signature;
      if (Length(Sig) > 0) and (Sig[1] = 'L') and (Pos('MyErr', Sig) > 0) then
      begin
        IsThrowable := ExtendsThrowable(Classes[I].Id);
        Writeln('candidate ', Sig, ' extendsThrowable=', IsThrowable);
        if IsThrowable then begin ThrowId := Classes[I].Id; Break; end;
      end;
    end;
    if ThrowId = 0 then begin Writeln('NO PROGRAM THROWABLE CLASS'); Halt(3); end;

    { per-class exception request, caught and uncaught - exactly what AddClass sets for a C++ throwable }
    ReqId := C.SetEvent(jeException, jsAll, [C.ModException(ThrowId, True, True)]);
    Hits := 0; Caught := 0;
    try
      T0 := GetTickCount;
      while (GetTickCount - T0 < 8000) do
      begin
        if not C.PollEvents(Events) then begin Writeln('CONNECTION LOST'); Break; end;
        for K := 0 to High(Events) do
          if Events[K].Kind = jeException then
          begin
            Sid := 0;
            if Events[K].Exception.Obj <> 0 then Sid := C.ObjectType(Events[K].Exception.Obj);
            if Sid = ThrowId then
            begin
              Inc(Hits);
              if Events[K].Caught then Inc(Caught);
              Writeln('stop: program throwable, caught=', Events[K].Caught);
            end;
          end;
        if Length(Events) > 0 then C.Resume;
        Events := nil;
        Sleep(20);
        if Hits >= 2 then Break;
      end;
    finally
      C.ClearEvent(jeException, ReqId);
    end;
    if (Hits >= 1) and (Caught = Hits) then
      Writeln('CPP EXC SESSION OK stops=', Hits, ' allCaught=true')
    else
      Writeln('CPP EXC SESSION FAIL hits=', Hits, ' caught=', Caught);
    C.Resume;
  finally C.Free; end;
end.
