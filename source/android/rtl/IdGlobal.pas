{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdGlobal;

{ D6 Studio - what Indy 9's IdGlobal gives a program: the line ends, the time limits' values, Fetch }

interface

const
  CR = #13;
  LF = #10;
  EOL = CR + LF;
  TAB = #9;
  CHAR0 = #0;
  { a read's time limit: the connection's ReadTimeout, or none }
  IdTimeoutDefault = -1;
  IdTimeoutInfinite = -2;

type
  TIdMaxLineAction = (maException, maSplit);

{ the text of AInput before ADelim - all of it when ADelim is not there -, taken off AInput with ADelim (ADelete) }
function Fetch(var AInput: string; const ADelim: string = ' '; const ADelete: Boolean = True): string;

implementation

function Fetch(var AInput: string; const ADelim: string; const ADelete: Boolean): string;
var
  P: Integer;
begin
  P := Pos(ADelim, AInput);
  if P = 0 then
  begin
    Result := AInput;
    if ADelete then AInput := '';
  end
  else
  begin
    Result := Copy(AInput, 1, P - 1);
    if ADelete then AInput := Copy(AInput, P + Length(ADelim), MaxInt);
  end;
end;

end.
