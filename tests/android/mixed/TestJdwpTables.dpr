program TestJdwpTables;
{$APPTYPE CONSOLE}
// F7b: over a real JDWP session, query the runtime's LineTable and VariableTable for the C++ class/method and check
// they carry the .cpp source line numbers and local-variable names the C++ generator emitted. These are exactly the
// tables a breakpoint, a step and the variable view consume - so this proves the debug info is correct end to end at
// the JDWP boundary (the same SdDbgJdwp/SdDroidDebug engine the IDE uses for the Delphi page).
//
// Usage: TestJdwpTables <Port> <ClassSig> <MethodName>
//   e.g. TestJdwpTables 8701 "LCppUnit;" work
// Prints the line table and the variable table, then "JDWP TABLES OK lines=.. vars=..".
uses SysUtils, Windows, SdDbgJdwp;
var
  C: TJdwpClient;
  ClassId, MethodId: TJdwpId;
  Members: TJdwpMembers;
  Lines: TJdwpLines;
  Vars: TJdwpVariables;
  I, Li, Vi: Integer;
  T0: DWORD;
  VarList, LineList: string;
  HasA, HasB, HasX, HasLine4: Boolean;
begin
  if ParamCount < 3 then begin Writeln('usage: TestJdwpTables <Port> <ClassSig> <MethodName>'); Halt(2); end;
  try C := TJdwpClient.Create(StrToInt(ParamStr(1))); except on E: Exception do begin Writeln('CONNECT FAIL: ', E.Message); Halt(1); end; end;
  try
    C.Resume;   { release the wait-for-debugger hold; the program then runs and loads its classes }
    { wait for our class to be loaded }
    ClassId := 0; T0 := GetTickCount;
    while (GetTickCount - T0 < 12000) and (ClassId = 0) do
    begin
      Sleep(150);
      ClassId := C.ClassBySignature(ParamStr(2));
    end;
    if ClassId = 0 then begin Writeln('CLASS NOT LOADED ', ParamStr(2)); Halt(3); end;

    MethodId := 0;
    Members := C.Methods(ClassId);
    for I := 0 to High(Members) do
      if Members[I].Name = ParamStr(3) then begin MethodId := Members[I].Id; Break; end;
    if MethodId = 0 then begin Writeln('METHOD NOT FOUND ', ParamStr(3)); Halt(3); end;

    Lines := C.LineTable(ClassId, MethodId);
    LineList := '';
    HasLine4 := False;
    for Li := 0 to High(Lines) do
    begin
      LineList := LineList + ' ' + IntToStr(Lines[Li].Line) + '@' + IntToStr(Lines[Li].Index);
      if Lines[Li].Line = 4 then HasLine4 := True;
    end;
    Writeln('LINE TABLE (', ParamStr(3), '):', LineList);

    Vars := C.VariableTable(ClassId, MethodId);
    VarList := '';
    HasA := False; HasB := False; HasX := False;
    for Vi := 0 to High(Vars) do
    begin
      VarList := VarList + ' ' + Vars[Vi].Name + ':' + Vars[Vi].Signature + '@' + IntToStr(Vars[Vi].Slot);
      if Vars[Vi].Name = 'a' then HasA := True;
      if Vars[Vi].Name = 'b' then HasB := True;
      if Vars[Vi].Name = 'x' then HasX := True;
    end;
    Writeln('VAR TABLE (', ParamStr(3), '):', VarList);

    if HasLine4 and HasA and HasB and HasX then
      Writeln('JDWP TABLES OK lines=', Length(Lines), ' vars=', Length(Vars))
    else
    begin
      Writeln('JDWP TABLES INCOMPLETE  line4=', HasLine4, ' x=', HasX, ' a=', HasA, ' b=', HasB);
      Halt(5);
    end;
    C.Resume;
  finally C.Free; end;
end.
