{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit SdDroidRules;

{ D6 Studio - what the Android compiler refuses of Delphi 7's Pascal: its messages, which its errors and the code
  inspections of an Android program both give, and the places of a syntax tree (SdPasCheck.Parse) that hold such code -
  the node kinds the compiler refuses, in the same places. }

interface

uses
  SdPasLex, SdPasCheck;

type
  TDroidRefusal = (arNone, arAsm, arExports);

  { a refusal found at token Tok of the tree }
  TDroidRefusalEvent = procedure(R: TDroidRefusal; Tok: Integer) of object;

const
  DroidRefusalMsgs: array[TDroidRefusal] of string = ('',
    'asm is not supported on Android', 'exports is supported on Android only in a library');

{ what the compiler refuses of node N of T's tree, arNone: nothing - exports only outside a library, whose exports are
  its Java class's methods }
function DroidRefusalOf(T: TPasCheck; N: Integer): TDroidRefusal;
{ every refusal of T's tree (Parse's), in the text's order: OnFound at the first token of each }
procedure FindDroidRefusals(T: TPasCheck; OnFound: TDroidRefusalEvent);

implementation

uses
  SysUtils;

{ the I-th child of node N (-1: none) }
function ChildAt(T: TPasCheck; N, I: Integer): Integer;
begin
  Result := T.Nodes[N].Child;
  while (Result >= 0) and (I > 0) do
  begin
    Result := T.Nodes[Result].Next;
    Dec(I);
  end;
end;

{ a node of a routine's own declarations: its parent is the routine }
function IsLocal(T: TPasCheck; N: Integer): Boolean;
begin
  Result := (T.Nodes[N].Parent >= 0) and (T.Nodes[T.Nodes[N].Parent].Kind = pnRoutine);
end;

{ T's source is a library (library X; ...) }
function IsLibrary(T: TPasCheck): Boolean;
begin
  Result := (T.TokenCount > 0) and (T.Token(0).Kind = tkKeyword) and (T.Token(0).Keyword = kwLibrary);
end;

function DroidRefusalOf(T: TPasCheck; N: Integer): TDroidRefusal;
begin
  Result := arNone;
  case T.Nodes[N].Kind of
    pnAsm: Result := arAsm;
    pnExports: if not IsLibrary(T) then Result := arExports;
  end;
end;

procedure FindDroidRefusals(T: TPasCheck; OnFound: TDroidRefusalEvent);
var
  N: Integer;
  R: TDroidRefusal;
begin
  for N := 0 to T.NodeCount - 1 do
  begin
    R := DroidRefusalOf(T, N);
    if R <> arNone then OnFound(R, T.Nodes[N].First);
  end;
end;

end.
