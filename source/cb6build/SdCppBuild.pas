{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

unit SdCppBuild;

{ cb6build - a C++Builder 6 project (.bpr) built from the command line as RAD Studio's IDE builds it:
  bpr2mak writes the .mak of the .bpr, make runs bcc32 and ilink32 over it, and the project's resource
  scripts are compiled by brcc32 first. The tools write in the project's folder, so their output - the
  compiler's errors and warnings included - is read from it as it is and written in the format the
  command line asks for. A project group (.bpg) is built project by project, in its order. }

interface

uses
  SdProject, SdCiReport;

{ builds P - a C++Builder project - as the IDE builds it: Build: everything (make -B), else only what
  changed; the tools' messages in Format, and a summary; Quiet: errors only. True when make succeeded
  and the program is there. }
function BuildCppProject(P: TSdProject; Build: Boolean; Format: TCiFormat; Quiet: Boolean): Boolean;

{ the file is a C++Builder project: a .bpr (a program, a library) or a .bpk (a package) }
function IsCppProjectFile(const FileName: string): Boolean;

implementation

uses
  Windows, SysUtils, Classes, SdDelphiDir, SdEnvOptions, SdFileNames, SdCpp64;

function IsCppProjectFile(const FileName: string): Boolean;
begin
  Result := SameText(ExtractFileExt(FileName), '.bpr') or SameText(ExtractFileExt(FileName), '.bpk');
end;

type
  { the Win64 build's messages in cb6build's format and quietness }
  TCpp64Sink = class
  public
    Format: TCiFormat;
    Quiet: Boolean;
    procedure Message(Kind: TSdCpp64Kind; const FileName: string; Line, Col: Integer;
      const Text: string);
  end;

procedure TCpp64Sink.Message(Kind: TSdCpp64Kind; const FileName: string; Line, Col: Integer;
  const Text: string);
var
  K: TMsgKind;
begin
  if Kind = c64Error then K := mkError
  else if Kind = c64Warning then K := mkWarning
  else K := mkInfo;
  if (K = mkInfo) and Quiet then Exit;
  CiWrite(CiMessage(Format, K, FileName, Line, Col, Text));
end;

{ the short (8.3) form of a folder: bpr2mak and make read $(BCB) from the environment, and the tools
  take the long form with its spaces only in some places }
function ShortPathOf(const Path: string): string;
var
  Buf: array[0..MAX_PATH - 1] of Char;
begin
  if GetShortPathName(PChar(ExcludeTrailingPathDelimiter(Path)), Buf, MAX_PATH) > 0 then
    Result := Buf
  else
    Result := ExcludeTrailingPathDelimiter(Path);
end;

{ S is made of digits only }
function AllDigits(const S: string): Boolean;
var
  I: Integer;
begin
  Result := S <> '';
  for I := 1 to Length(S) do
    if not (S[I] in ['0'..'9']) then
    begin
      Result := False;
      Exit;
    end;
end;

{ the kind of a message body: bcc32's "E2451 ..." and "W8004 ..." (the code says it), the linker's and
  brcc32's "Error: ...", "Fatal: ..." and "Warning: ..."; else mkInfo - a note }
function CppKindOf(const Body: string): TMsgKind;
begin
  if (Length(Body) > 1) and (Body[1] in ['E', 'F']) and (Body[2] in ['0'..'9']) then Result := mkError
  else if (Length(Body) > 1) and (Body[1] = 'W') and (Body[2] in ['0'..'9']) then Result := mkWarning
  else if (Pos('Fatal', Body) = 1) or (Pos('Error', Body) = 1) then Result := mkError
  else if Pos('Warning', Body) = 1 then Result := mkWarning
  else Result := mkInfo;
end;

{ a body without the kind it begins with ("Warning: text" -> "text"; "E2451 text" stays) }
function CppMessageText(const Body: string): string;
begin
  Result := Body;
  if Pos('Fatal Error:', Result) = 1 then Result := Trim(Copy(Result, 13, MaxInt))
  else if Pos('Fatal:', Result) = 1 then Result := Trim(Copy(Result, 7, MaxInt))
  else if Pos('Error:', Result) = 1 then Result := Trim(Copy(Result, 7, MaxInt))
  else if Pos('Warning:', Result) = 1 then Result := Trim(Copy(Result, 9, MaxInt))
  else if Pos('Error ', Result) = 1 then Result := Trim(Copy(Result, 7, MaxInt))
  else if Pos('Warning ', Result) = 1 then Result := Trim(Copy(Result, 9, MaxInt));
end;

{ what bcc32's F1008 does not say: its 64 MB of memory for a unit, and how a unit stays below it - an
  imported type library's header (the Office 2000 ones are 1.5 to 2.9 MB of source each, some 15 MB
  compiled) is what a C++ unit with many such components runs out of. SdMain's build writes the same
  hint in the IDE's Messages view }
const
  CppOutOfMemoryHint =
    '[Hint] bcc32 has 64 MB of memory for one unit and a big type library header (each Office 2000 ' +
    'one about 15 MB) takes much of it. Split the components over more units - no more than three ' +
    'Office 2000 libraries (Access, Excel, PowerPoint, Outlook, Word) in one - or use COM at run time.';

{ "Unit1.cpp(12): E2451 ..." is an error, "...: W8004 ..." a warning, "Warning: ..." and
  "Error E2268 Unit1.cpp 12: ..." too; the banners, the progress lines and the notes are not. The
  messages go to the output in Format; Quiet keeps the errors and the warnings. }
procedure WriteToolOutput(const Text, Dir: string; Format: TCiFormat; Quiet: Boolean);
var
  Lines: TStringList;
  I, A, B, P, Ln: Integer;
  S, F, Body, Rest, Token, Left: string;
  Kind: TMsgKind;
  Oom, Hinted: Boolean;
begin
  Oom := False;
  Hinted := False;
  Lines := TStringList.Create;
  try
    Lines.Text := Text;
    for I := 0 to Lines.Count - 1 do
    begin
      S := Trim(Lines[I]);
      if S = '' then Continue;
      { the compiler ran out of its 64 MB: the reason and what to do follow its line }
      if (Pos('F1008', S) > 0) and (Pos('Out of memory', S) > 0) then Oom := True;
      { the tools' banners and progress }
      if (Pos('Borland C++', S) = 1) or (Pos('MAKE Version', S) = 1) or
        (Pos('Copyright (c)', S) = 1) or (Pos('Turbo Incremental Link', S) = 1) then Continue;
      { "file(line): E2451 text", "file(line) Warning: text" }
      A := Pos('(', S);
      B := Pos(')', S);
      if (A > 1) and (B > A) and AllDigits(Trim(Copy(S, A + 1, B - A - 1))) then
      begin
        F := Copy(S, 1, A - 1);
        Ln := StrToIntDef(Trim(Copy(S, A + 1, B - A - 1)), 0);
        Body := Trim(Copy(S, B + 1, MaxInt));
        if (Body <> '') and (Body[1] = ':') then Body := Trim(Copy(Body, 2, MaxInt));
        Kind := CppKindOf(Body);
        if Kind = mkInfo then
        begin
          { a note of the compiler: a line of the log }
          if not Quiet then CiWrite(S);
        end
        else
        begin
          if not IsAbsolutePath(F) then F := ExpandFileName(Dir + F);
          CiWrite(CiMessage(Format, Kind, F, Ln, 0, CppMessageText(Body)));
        end;
        Continue;
      end;
      { "Error E2268 Unit1.cpp 12: text", "Warning W8004 Unit1.cpp 12: text" }
      if (Pos('Error ', S) = 1) or (Pos('Fatal ', S) = 1) then
      begin
        Kind := mkError;
        Rest := Trim(Copy(S, Pos(' ', S) + 1, MaxInt));
      end
      else if Pos('Warning ', S) = 1 then
      begin
        Kind := mkWarning;
        Rest := Trim(Copy(S, 9, MaxInt));
      end
      else if (Pos('Error:', S) = 1) or (Pos('Fatal:', S) = 1) then
      begin
        CiWrite(CiMessage(Format, mkError, '', 0, 0, CppMessageText(S)));
        Continue;
      end
      else if Pos('Warning:', S) = 1 then
      begin
        CiWrite(CiMessage(Format, mkWarning, '', 0, 0, CppMessageText(S)));
        Continue;
      end
      else
        Rest := '';
      if Rest <> '' then
      begin
        { the error code "E2268" stays in the message, its file and line follow it }
        Token := '';
        P := Pos(' ', Rest);
        if P > 0 then
        begin
          if (Rest <> '') and (Rest[1] in ['E', 'W', 'F']) and AllDigits(Copy(Rest, 2, P - 2)) then
          begin
            Token := Copy(Rest, 1, P - 1) + ' ';
            Rest := Trim(Copy(Rest, P + 1, MaxInt));
          end;
        end;
        { "Unit1.cpp 12: text" }
        B := Pos(': ', Rest);
        if B > 0 then
        begin
          Left := Trim(Copy(Rest, 1, B - 1));
          Body := Token + Trim(Copy(Rest, B + 2, MaxInt));
          P := LastDelimiter(' ', Left);
          if P > 0 then
          begin
            F := Copy(Left, 1, P - 1);
            Ln := StrToIntDef(Trim(Copy(Left, P + 1, MaxInt)), 0);
          end
          else
          begin
            F := Left;
            Ln := 0;
          end;
          if not IsAbsolutePath(F) then F := ExpandFileName(Dir + F);
          CiWrite(CiMessage(Format, Kind, F, Ln, 0, Body));
        end
        else
          CiWrite(CiMessage(Format, Kind, '', 0, 0, S));
        if Oom and not Hinted then
        begin
          Hinted := True;
          if not Quiet then CiWrite(CiMessage(Format, mkInfo, '', 0, 0, CppOutOfMemoryHint));
        end;
        Continue;
      end;
      { a note, a progress line, make's "*** n errors in Compile ***" }
      if not Quiet then CiWrite(S);
    end;
  finally
    Lines.Free;
  end;
end;

function BuildCppProject(P: TSdProject; Build: Boolean; Format: TCiFormat; Quiet: Boolean): Boolean;
var
  Cmd, MakeArgs, OutText, Mak: string;
  Code: Cardinal;
  Msgs: TStringList;
  MakeOk: Boolean;
  Sink: TCpp64Sink;
begin
  Result := False;
  if (P = nil) or not P.IsCpp then Exit;
  { a Win64 project: bcc64 and ilink64 of RAD Studio XE3 or later, the program in the Win64 folder }
  if P.Platform = spWin64 then
  begin
    Sink := TCpp64Sink.Create;
    try
      Sink.Format := Format;
      Sink.Quiet := Quiet;
      Result := BuildCpp64(P, Build, Sink.Message);
    finally
      Sink.Free;
    end;
    Exit;
  end;
  { the project's manifest (its options): the UTF-8 code page and the rest, into the .res }
  UpdateCppManifest(P);
  { the version resource as the options have it (the .bpr's [Version Info], the .res) - the build
    number is never raised by a command-line build }
  try
    UpdateVersionInfo(P, False);
  except
    on E: Exception do
      CiWrite(CiMessage(Format, mkWarning, P.FileName, 0, 0,
        'the version information is not in the .res (' + E.Message + ')'));
  end;
  { the project's resource scripts: their .res beside the .rc, compiled by brcc32 first (the linker
    takes RESFILES) }
  if P.ResScriptCount > 0 then
  begin
    Msgs := TStringList.Create;
    try
      if not CompileResScripts(P, DelphiBin + 'brcc32.exe', Build, Msgs, nil) then
      begin
        WriteToolOutput(Msgs.Text, P.Dir, Format, Quiet);
        CiWrite(ExtractFileName(P.FileName) + ': compile failed - resource script');
        Exit;
      end;
      WriteToolOutput(Msgs.Text, P.Dir, Format, Quiet);
    finally
      Msgs.Free;
    end;
  end;
  { bpr2mak and make read $(BCB) from the environment }
  SetEnvironmentVariable('BCB', PChar(ShortPathOf(DelphiRoot)));
  P.MakeOutputDirs;
  Mak := ChangeFileExt(P.FileName, '.mak');

  Cmd := '"' + DelphiBin + 'bpr2mak.exe" "' + P.FileName + '"';
  if not RunConsoleTool(Cmd, P.OutputDir, OutText, Code) then
  begin
    CiWrite(CiMessage(Format, mkFatal, P.FileName, 0, 0, 'cannot run ' + DelphiBin + 'bpr2mak.exe'));
    Exit;
  end;
  WriteToolOutput(OutText, P.Dir, Format, Quiet);
  if (Code <> 0) or not FileExists(Mak) then
  begin
    if Code = 0 then
      CiWrite(CiMessage(Format, mkFatal, P.FileName, 0, 0, 'bpr2mak wrote no ' + ExtractFileName(Mak)));
    Exit;
  end;

  { a source outside the project's folder needs a rule of its own, and the C++ Library
    page's folders follow the project's own in every rule }
  AddCppMakeRules(P, Mak, EnvOptions.CppIncludePath, EnvOptions.CppLibraryPath);

  if Build then MakeArgs := '-B ' else MakeArgs := '';
  MakeArgs := MakeArgs + '-f "' + Mak + '"';
  Cmd := '"' + DelphiBin + 'make.exe" ' + MakeArgs;
  if not RunConsoleTool(Cmd, P.OutputDir, OutText, Code) then
  begin
    CiWrite(CiMessage(Format, mkFatal, P.FileName, 0, 0, 'cannot run ' + DelphiBin + 'make.exe'));
    Exit;
  end;
  WriteToolOutput(OutText, P.Dir, Format, Quiet);
  MakeOk := Code = 0;
  Result := MakeOk and FileExists(P.ExeName);
  if MakeOk and not Result then
    CiWrite(CiMessage(Format, mkFatal, P.FileName, 0, 0,
      'make reported success, but ' + P.ExeName + ' is not there'));
end;

end.
