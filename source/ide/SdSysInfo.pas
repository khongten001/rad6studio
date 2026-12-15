{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdSysInfo;

{ D6 Studio - what the system it runs on is: the computer's name, the program's version, DEP (Help |
  About, the bug report); Windows' release and a file's version are SdDiag's. }

interface

const
{$IFDEF RAD6}
  { RAD Studio's public repository: its releases and its issues }
  RepositoryUrl = 'https://github.com/tony2u/rad6studio';
{$ELSE}
  { D6 Studio's public repository: its releases and its issues }
  RepositoryUrl = 'https://github.com/iznoguuud/d6studio';
{$ENDIF}

{ the computer's name (its NetBIOS name, as the network knows it) }
function ComputerName: string;

{ the file version of the program's version resource, "1.0.0.0"; '' when it has none }
function ProgramVersion: string;

{ Data Execution Prevention, Windows' policy for every program (GetSystemDEPPolicy) and what it
  means for D6 Studio: "opt-in: off for D6 Studio", "always on: on for D6 Studio too" ...; '' when
  Windows does not say }
function DepPolicyText: string;
{ DEP turned off for this process where Windows lets a program do so - a policy of opt-in or
  opt-out, and no DEP flag in the program's header, which makes it permanent: design packages and
  experts written before DEP run code they made in data memory (a component editor's replaced edit
  control), which DEP stops. True when DEP is off for the process afterwards, or Windows has none }
function DepOffForProcess: Boolean;

implementation

uses
  Windows, SysUtils, SdDiag;

function ComputerName: string;
var
  Buf: array[0..MAX_COMPUTERNAME_LENGTH] of Char;
  N: DWORD;
begin
  N := SizeOf(Buf);
  if GetComputerName(Buf, N) then SetString(Result, Buf, N) else Result := '';
end;

function ProgramVersion: string;
begin
  Result := FileVersionOf(GetModuleName(HInstance));
end;

type
  TGetProcessDEPPolicy = function(Process: THandle; var Flags: DWORD; var Permanent: BOOL): BOOL; stdcall;
  TSetProcessDEPPolicy = function(Flags: DWORD): BOOL; stdcall;
  TGetSystemDEPPolicy = function: Integer; stdcall;

{ the Data Execution Prevention text of the system's policy: "opt-in: off for RAD Studio" ... }
function DepPolicyText: string;
const
{$IFDEF RAD6}
  Names: array[0..3] of string = ('always off', 'always on: on for RAD Studio too', 'opt-in: off for RAD Studio',
    'opt-out: RAD Studio turns it off for itself');
{$ELSE}
  Names: array[0..3] of string = ('always off', 'always on: on for D6 Studio too', 'opt-in: off for D6 Studio',
    'opt-out: D6 Studio turns it off for itself');
{$ENDIF}
var
  GetPolicy: TGetSystemDEPPolicy;
  P: Integer;
begin
  Result := '';
  @GetPolicy := GetProcAddress(GetModuleHandle(kernel32), 'GetSystemDEPPolicy');
  if not Assigned(GetPolicy) then Exit;
  P := GetPolicy;
  if (P >= Low(Names)) and (P <= High(Names)) then Result := Names[P];
end;

function DepOffForProcess: Boolean;
var
  K: HMODULE;
  GetPolicy: TGetProcessDEPPolicy;
  SetPolicy: TSetProcessDEPPolicy;
  Flags: DWORD;
  Permanent: BOOL;
begin
  Result := True;
  K := GetModuleHandle(kernel32);
  @GetPolicy := GetProcAddress(K, 'GetProcessDEPPolicy');
  @SetPolicy := GetProcAddress(K, 'SetProcessDEPPolicy');
  { Windows without DEP for 32-bit programs to ask about, or DEP off already }
  if not Assigned(GetPolicy) or not GetPolicy(GetCurrentProcess, Flags, Permanent) or (Flags = 0) then Exit;
  if Assigned(SetPolicy) then SetPolicy(0);
  Result := GetPolicy(GetCurrentProcess, Flags, Permanent) and (Flags = 0);
end;

end.