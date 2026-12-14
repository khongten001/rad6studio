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
  names Delphi 7's Windows gives them, the virtual keys the device's keys come as, and the functions of Windows' own that
  Android has an equivalent for: Sleep,
  MulDiv, the Interlocked functions, the thread and process ids, OutputDebugString (Android's log, tag D7), the
  performance counter, ZeroMemory and the other memory functions, RGB and the word and colour parts. GetTickCount is
  System's. The rest of the Windows API - windows, messages, GDI, COM - has none on Android. }

interface

uses
  Types;

type
  TPoint = Types.TPoint;
  TRect = Types.TRect;
  TSize = Types.TSize;
  BOOL = Boolean;
  COLORREF = Cardinal;
  { a window's handle: a control's Handle (the number Integer(Control) gives); an instance's (ShellExecute's result) }
  HWND = LongWord;
  HINST = LongWord;
  THandle = LongWord;
  TLargeInteger = Int64;

const
  { Application.MessageBox's buttons and answers (Forms) }
  MB_OK = 0;
  MB_OKCANCEL = 1;
  MB_ABORTRETRYIGNORE = 2;
  MB_YESNOCANCEL = 3;
  MB_YESNO = 4;
  MB_RETRYCANCEL = 5;
  MB_ICONHAND = $10;
  MB_ICONQUESTION = $20;
  MB_ICONEXCLAMATION = $30;
  MB_ICONASTERISK = $40;
  MB_ICONWARNING = MB_ICONEXCLAMATION;
  MB_ICONERROR = MB_ICONHAND;
  MB_ICONINFORMATION = MB_ICONASTERISK;
  MB_ICONSTOP = MB_ICONHAND;
  IDOK = 1;
  IDCANCEL = 2;
  IDABORT = 3;
  IDRETRY = 4;
  IDIGNORE = 5;
  IDYES = 6;
  IDNO = 7;
  { ShowWindow's and ShellExecute's ShowCmd: Android shows what it opens as it shows it }
  SW_HIDE = 0;
  SW_SHOWNORMAL = 1;
  SW_NORMAL = 1;
  SW_SHOWMINIMIZED = 2;
  SW_SHOWMAXIMIZED = 3;
  SW_MAXIMIZE = 3;
  SW_SHOW = 5;
  SW_MINIMIZE = 6;
  SW_RESTORE = 9;
  SW_SHOWDEFAULT = 10;
  { the clipboard's formats (Clipbrd): text only }
  CF_TEXT = 1;
  CF_UNICODETEXT = 13;
  { a wait without a time limit (TEvent.WaitFor of SyncObjs) }
  INFINITE = Cardinal($FFFFFFFF);
  { the virtual keys of Windows the device's keys come as (OnKeyDown, OnKeyUp: Controls) }
  VK_BACK = 8;
  VK_TAB = 9;
  VK_RETURN = 13;
  VK_SHIFT = 16;
  VK_CONTROL = 17;
  VK_MENU = 18;
  VK_ESCAPE = 27;
  VK_SPACE = 32;
  VK_PRIOR = 33;
  VK_NEXT = 34;
  VK_END = 35;
  VK_HOME = 36;
  VK_LEFT = 37;
  VK_UP = 38;
  VK_RIGHT = 39;
  VK_DOWN = 40;
  VK_INSERT = 45;
  VK_DELETE = 46;
  VK_F1 = 112;
  VK_F2 = 113;
  VK_F3 = 114;
  VK_F4 = 115;
  VK_F5 = 116;
  VK_F6 = 117;
  VK_F7 = 118;
  VK_F8 = 119;
  VK_F9 = 120;
  VK_F10 = 121;
  VK_F11 = 122;
  VK_F12 = 123;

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

var
  { the Interlocked functions' lock: each reads and writes its variable while no other one does }
  Interlock: JReentrantLock;

function InterlockedExchangeAdd(var Addend: Integer; Value: Integer): Integer;
begin
  Interlock.lock;
  try
    Result := Addend;
    Addend := Addend + Value;
  finally
    Interlock.unlock;
  end;
end;

function InterlockedIncrement(var Addend: Integer): Integer;
begin
  Result := InterlockedExchangeAdd(Addend, 1) + 1;
end;

function InterlockedDecrement(var Addend: Integer): Integer;
begin
  Result := InterlockedExchangeAdd(Addend, -1) - 1;
end;

function InterlockedExchange(var Target: Integer; Value: Integer): Integer;
begin
  Interlock.lock;
  try
    Result := Target;
    Target := Value;
  finally
    Interlock.unlock;
  end;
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

initialization
  Interlock := JReentrantLock.Create;
end.
