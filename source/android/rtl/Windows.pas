{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit Windows;

{ D6 Studio's Windows for Android programs: what Windows-only code names - the points and rectangles of Types under the
  names Delphi 7's Windows gives them, and the functions of Windows' own that Android has an equivalent for: Sleep,
  MulDiv, the Interlocked functions, the thread and process ids, OutputDebugString (Android's log, tag D7), the
  performance counter, ZeroMemory and the other memory functions, RGB and the word and colour parts. GetTickCount is
  System's. The rest of the Windows API - windows, messages, GDI, COM - has none on Android. }

interface

uses
  Types;

type
  TPoint = Types.TPoint;
  TRect = Types.TRect;
  BOOL = Boolean;
  COLORREF = Cardinal;
  TLargeInteger = Int64;

procedure Sleep(dwMilliseconds: Cardinal);
{ nNumber * nNumerator / nDenominator through 64 bits, rounded half away from zero; -1 for a denominator of 0 }
function MulDiv(nNumber, nNumerator, nDenominator: Integer): Integer;
function InterlockedIncrement(var Addend: Integer): Integer;
function InterlockedDecrement(var Addend: Integer): Integer;
function InterlockedExchange(var Target: Integer; Value: Integer): Integer;
function InterlockedExchangeAdd(var Addend: Integer; Value: Integer): Integer;
function GetCurrentThreadId: Cardinal;
function GetCurrentProcessId: Cardinal;
procedure OutputDebugString(lpOutputString: PChar);
function QueryPerformanceCounter(var lpPerformanceCount: Int64): BOOL;
function QueryPerformanceFrequency(var lpFrequency: Int64): BOOL;
procedure ZeroMemory(Destination: Pointer; Length: Cardinal);
procedure FillMemory(Destination: Pointer; Length: Cardinal; Fill: Byte);
procedure CopyMemory(Destination: Pointer; Source: Pointer; Length: Cardinal);
procedure MoveMemory(Destination: Pointer; Source: Pointer; Length: Cardinal);
function RGB(R, G, B: Byte): COLORREF;
function GetRValue(RGB: COLORREF): Byte;
function GetGValue(RGB: COLORREF): Byte;
function GetBValue(RGB: COLORREF): Byte;
function MakeWord(A, B: Byte): Word;
function MakeLong(A, B: Word): Integer;
function LoWord(L: Cardinal): Word;
function HiWord(L: Cardinal): Word;

implementation

type
  {$JAVA 'java/lang/Thread'}
  JThread = class(JObject)
  public
    class function currentThread: JThread;
    class procedure sleep(Millis: Int64);
    function getId: Int64;
  end;

  {$JAVA 'android/os/Process'}
  JProcess = class(JObject)
  public
    class function myPid: Integer;
  end;

procedure Sleep(dwMilliseconds: Cardinal);
begin
  JThread.sleep(dwMilliseconds);
end;

function MulDiv(nNumber, nNumerator, nDenominator: Integer): Integer;
var
  P: Int64;
begin
  if nDenominator = 0 then
  begin
    Result := -1;
    Exit;
  end;
  P := Int64(nNumber) * nNumerator;
  { rounded half away from zero, as Windows' }
  if (P < 0) <> (nDenominator < 0) then Result := (P - Abs(nDenominator) div 2) div nDenominator
  else Result := (P + Abs(nDenominator) div 2) div nDenominator;
end;

function InterlockedIncrement(var Addend: Integer): Integer;
begin
  Inc(Addend);
  Result := Addend;
end;

function InterlockedDecrement(var Addend: Integer): Integer;
begin
  Dec(Addend);
  Result := Addend;
end;

function InterlockedExchange(var Target: Integer; Value: Integer): Integer;
begin
  Result := Target;
  Target := Value;
end;

function InterlockedExchangeAdd(var Addend: Integer; Value: Integer): Integer;
begin
  Result := Addend;
  Addend := Addend + Value;
end;

function GetCurrentThreadId: Cardinal;
begin
  Result := JThread.currentThread.getId;
end;

function GetCurrentProcessId: Cardinal;
begin
  Result := JProcess.myPid;
end;

procedure OutputDebugString(lpOutputString: PChar);
begin
  JLog.i('D7', string(lpOutputString));
end;

function QueryPerformanceCounter(var lpPerformanceCount: Int64): BOOL;
begin
  lpPerformanceCount := JSystem.nanoTime;
  Result := True;
end;

{ nanoseconds }
function QueryPerformanceFrequency(var lpFrequency: Int64): BOOL;
begin
  lpFrequency := 1000000000;
  Result := True;
end;

procedure ZeroMemory(Destination: Pointer; Length: Cardinal);
begin
  _UFill(TPtr(Destination), Length, 0);
end;

procedure FillMemory(Destination: Pointer; Length: Cardinal; Fill: Byte);
begin
  _UFill(TPtr(Destination), Length, Fill);
end;

procedure CopyMemory(Destination: Pointer; Source: Pointer; Length: Cardinal);
begin
  _UMove(TPtr(Source), TPtr(Destination), Length);
end;

procedure MoveMemory(Destination: Pointer; Source: Pointer; Length: Cardinal);
begin
  _UMove(TPtr(Source), TPtr(Destination), Length);
end;

function RGB(R, G, B: Byte): COLORREF;
begin
  Result := R or (G shl 8) or (B shl 16);
end;

function GetRValue(RGB: COLORREF): Byte;
begin
  Result := RGB and $FF;
end;

function GetGValue(RGB: COLORREF): Byte;
begin
  Result := (RGB shr 8) and $FF;
end;

function GetBValue(RGB: COLORREF): Byte;
begin
  Result := (RGB shr 16) and $FF;
end;

function MakeWord(A, B: Byte): Word;
begin
  Result := A or (B shl 8);
end;

function MakeLong(A, B: Word): Integer;
begin
  Result := A or (B shl 16);
end;

function LoWord(L: Cardinal): Word;
begin
  Result := L and $FFFF;
end;

function HiWord(L: Cardinal): Word;
begin
  Result := (L shr 16) and $FFFF;
end;

end.