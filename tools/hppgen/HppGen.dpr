program HppGen;
{ D6 Studio - F5 header generator CLI. Usage: HppGen <RtlDir> <OutDir>
  Generates <OutDir>\<Unit>.hpp for every <RtlDir>\*.pas and the umbrella <OutDir>\Android.hpp. }
{$APPTYPE CONSOLE}
uses
  SysUtils, Classes, SdHppGen;

var
  RtlDir, OutDir: string;
  Errs: TStrings;
  Ok: Boolean;
begin
  if ParamCount >= 2 then
  begin
    RtlDir := ParamStr(1);
    OutDir := ParamStr(2);
  end
  else
  begin
    Writeln('usage: HppGen <RtlDir> <OutDir>');
    Halt(2);
  end;
  Errs := nil;
  Ok := GenAllHeaders(RtlDir, OutDir, Errs);
  Writeln('hppgen: ok=', BoolToStr(Ok, True), '  errors=', Errs.Count);
  if Errs.Count > 0 then
  begin
    Writeln(Errs.Text);
    Halt(1);
  end;
  Errs.Free;
end.
