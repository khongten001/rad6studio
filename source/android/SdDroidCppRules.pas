{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

unit SdDroidCppRules;

{ D6 Studio - what the Android C++ subset refuses, as source-level checks: constructs of C++Builder 6 that Android does
  not have (inline assembly, DLL exports, the Windows API, VCL message maps, user templates). Scanning the source text
  gives a friendly message in the right place instead of a cryptic parser or linker error - the C++ counterpart of
  SdDroidRules (which checks Delphi's parse tree). }

interface

uses
  Classes;

type
  TSdCppRuleKind = (crAsm, crExports, crWindows, crPointerInt, crMessageMap, crTemplates);

  TAndroidCppFinding = record
    Line: Integer;
    Kind: TSdCppRuleKind;
    Message: string;
  end;
  TAndroidCppFindings = array of TAndroidCppFinding;

const
  SdCppRuleMsgs: array[TSdCppRuleKind] of string = (
    'asm is not supported on Android',
    'exports is not supported on Android',
    'The Windows API is not available on Android',
    'A pointer cannot be turned into an integer on Android',
    'Message maps are not available on Android',
    'Templates are not supported on Android yet');

{ scan Source for the refused constructs; Findings holds them in source order. Returns the number found. Comments
  (// and /* */) are ignored. }
function ScanAndroidSource(const Source: string; out Findings: TAndroidCppFindings): Integer;
{ the findings as text, one 'line: message' per line (File-ready) }
function FindingsText(const Findings: TAndroidCppFindings): string;

implementation

uses
  SysUtils;

{ the source with its comments blanked (// to the end of a line, /* */ across lines): the scan must not match code
  quoted in a comment }
function StripComments(const Source: string): string;
var
  I: Integer;
  InBlock: Boolean;
begin
  Result := Source;
  InBlock := False;
  I := 1;
  while I <= Length(Result) do
  begin
    if InBlock then
    begin
      if (Result[I] = '*') and (I < Length(Result)) and (Result[I + 1] = '/') then
      begin
        Result[I] := ' '; Result[I + 1] := ' '; Inc(I, 2); InBlock := False;
      end
      else
      begin
        if not (Result[I] in [#10, #13]) then Result[I] := ' ';
        Inc(I);
      end;
    end
    else if (Result[I] = '/') and (I < Length(Result)) and (Result[I + 1] = '/') then
    begin
      while (I <= Length(Result)) and not (Result[I] in [#10, #13]) do
      begin Result[I] := ' '; Inc(I); end;
    end
    else if (Result[I] = '/') and (I < Length(Result)) and (Result[I + 1] = '*') then
    begin
      Result[I] := ' '; Result[I + 1] := ' '; Inc(I, 2); InBlock := True;
    end
    else
      Inc(I);
  end;
end;

function ContainsCI(const Line, Needle: string): Boolean;
begin
  Result := Pos(LowerCase(Needle), LowerCase(Line)) > 0;
end;

{ a cast of a pointer to an integer: reinterpret_cast<int/long/...>(p), or an (intptr_t)/(uintptr_t) cast - the
  C++ spellings of turning a pointer into an integer, which Android has no stable value for }
function HasPointerIntCast(const S: string): Boolean;
const
  IntTypes: array[0..10] of string = (
    'reinterpret_cast<int', 'reinterpret_cast<long', 'reinterpret_cast<short', 'reinterpret_cast<char',
    'reinterpret_cast<unsigned', 'reinterpret_cast<signed', 'reinterpret_cast<__int64',
    'reinterpret_cast<intptr_t', 'reinterpret_cast<uintptr_t',
    '(intptr_t)', '(uintptr_t)');
var
  K: Integer;
begin
  Result := False;
  for K := Low(IntTypes) to High(IntTypes) do
    if ContainsCI(S, IntTypes[K]) then begin Result := True; Exit; end;
end;

procedure AddFinding(var Findings: TAndroidCppFindings; Line: Integer; Kind: TSdCppRuleKind);
var
  N: Integer;
begin
  { one message per kind per line }
  for N := 0 to High(Findings) do
    if (Findings[N].Line = Line) and (Findings[N].Kind = Kind) then Exit;
  N := Length(Findings);
  SetLength(Findings, N + 1);
  Findings[N].Line := Line;
  Findings[N].Kind := Kind;
  Findings[N].Message := SdCppRuleMsgs[Kind];
end;

function ScanAndroidSource(const Source: string; out Findings: TAndroidCppFindings): Integer;
var
  Clean: string;
  Lines: TStringList;
  I, LineNo: Integer;
  S: string;
begin
  Findings := nil;
  Clean := StripComments(Source);
  Lines := TStringList.Create;
  try
    Lines.Text := Clean;
    { a file's last line with no newline still counts; TStringList drops a trailing empty line }
    LineNo := 0;
    for I := 0 to Lines.Count - 1 do
    begin
      Inc(LineNo);
      S := Lines[I];
      if S = '' then Continue;
      if ContainsCI(S, '__asm') then AddFinding(Findings, LineNo, crAsm);
      if ContainsCI(S, 'dllexport') or ContainsCI(S, 'dllimport') or ContainsCI(S, '__declspec(dllexport)') then
        AddFinding(Findings, LineNo, crExports);
      if ContainsCI(S, '#include <windows.h>') or ContainsCI(S, '#include<windows.h>') or
         ContainsCI(S, '#include <winbase.h>') or ContainsCI(S, 'winapi.') or
         ContainsCI(S, '#include <tchar.h>') then
        AddFinding(Findings, LineNo, crWindows);
      if ContainsCI(S, 'winmain') or ContainsCI(S, 'dllmain') then AddFinding(Findings, LineNo, crWindows);
      if HasPointerIntCast(S) then AddFinding(Findings, LineNo, crPointerInt);
      if ContainsCI(S, 'begin_message_map') or ContainsCI(S, 'end_message_map') then
        AddFinding(Findings, LineNo, crMessageMap);
      { a template declaration 'template <...>' or 'template<...>' }
      if ContainsCI(S, 'template <') or ContainsCI(S, 'template<') then AddFinding(Findings, LineNo, crTemplates);
    end;
  finally
    Lines.Free;
  end;
  Result := Length(Findings);
end;

function FindingsText(const Findings: TAndroidCppFindings): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Findings) do
    Result := Result + Format('%d: %s'#13#10, [Findings[I].Line, Findings[I].Message]);
end;

end.
