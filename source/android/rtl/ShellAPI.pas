{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit ShellAPI;

{ D6 Studio - Delphi 7's ShellExecute for Android programs: an address opened by the app that takes it
  (AndroidDevice.OpenURL) - https:, mailto:, tel:, geo: ...; the operation, parameters and folder are not used }

interface

uses
  Windows;

const
  SE_ERR_FNF = 2;
  SE_ERR_NOASSOC = 31;

{ above 32: an app took FileName; SE_ERR_NOASSOC: none takes it }
function ShellExecute(hWnd: HWND; Operation, FileName, Parameters, Directory: PChar; ShowCmd: Integer): HINST;

implementation

uses
  SysUtils, AndroidDevice;

function ShellExecute(hWnd: HWND; Operation, FileName, Parameters, Directory: PChar; ShowCmd: Integer): HINST;
var
  S: string;
begin
  S := StrPas(FileName);
  if S = '' then Result := SE_ERR_FNF
  else if OpenURL(S) then Result := 42
  else Result := SE_ERR_NOASSOC;
end;

end.
