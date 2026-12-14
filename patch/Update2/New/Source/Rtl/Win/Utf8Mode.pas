{**********************************************************}
{                                                          }
{     Delphi 7 Runtime Library - Modernization             }
{     UTF-8 process code page support                      }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

unit Utf8Mode;

{ "Native Unicode" for Delphi 7.

  The Delphi 7 compiler fixes `string` to AnsiString. Windows 10 1903+ lets a
  program declare UTF-8 as its ANSI code page (manifest element
  <activeCodePage>UTF-8</activeCodePage>, see the ModernMan* units). In that
  mode every AnsiString holds UTF-8 and most -A APIs convert UTF-8 <-> UTF-16, so
  the whole RTL/VCL can display, edit, store and pass any Unicode text.

  A number of -A APIs do NOT honour the UTF-8 process code page (measured on
  Windows 11 26200): GDI/user32 text output and measurement (they use the code
  page of the font charset), CompareStringA and the locale functions (they use
  the locale's code page), and the WM_CHAR conversion done by PeekMessageA,
  GetMessageA, DispatchMessageW and CallWindowProcA (keyboard code page).
  When the process runs in UTF-8 mode this unit redirects those imports of the
  module that contains it (the EXE when linked statically) to small shims
  that convert UTF-8 <-> UTF-16 and call the -W function. A shim only takes
  the Unicode path for strings that contain non-ASCII bytes AND are valid
  UTF-8; ASCII and legacy (invalid UTF-8) text keeps going to the original -A
  function, so behaviour can only improve.

  Keyboard input: non-ASCII characters are delivered to ANSI (VCL) windows as
  a sequence of WM_CHAR messages carrying the UTF-8 bytes, so OnKeyPress sees
  the same bytes that end up in Text. The bytes are reassembled before they
  reach a Unicode window procedure (CallWindowProcA/DefWindowProcA/
  DispatchMessageA shims), so native controls receive the real character.

  IME input: Windows converts the WM_IME_CHAR it sends to an ANSI window
  procedure into the keyboard layout's code page (936 under the Chinese IME),
  and back as UTF-8 on the way to a Unicode one, which made U+FFFD of every
  character. The shims decode it with the keyboard layout's code page on that
  way; the IME's result (WM_IME_COMPOSITION, GCS_RESULTSTR) on its way to the
  default handling of an ANSI window or an edit is read in UTF-16 and posted as
  WM_CHARs, which arrive as UTF-8 bytes like typed characters.

  Nothing in this unit does anything unless GetACP = CP_UTF8. Set the
  environment variable D6_UTF8_SHIMS=0 to disable the import redirection. }

{$ALIGN ON}
{$MINENUMSIZE 4}

interface

uses
  Windows;

{ True when the process ANSI code page is UTF-8. }
function IsUtf8Mode: Boolean;

{ The system's legacy ANSI code page (e.g. 1252, 1253), independent of the
  UTF-8 process code page. }
function SystemLegacyCodePage: Cardinal;

var
  { Code page of ANSI string properties stored in DFM resources. The Delphi 7
    IDE writes them in the code page of the machine the form was designed on.
    0 = SystemLegacyCodePage. Only used in UTF-8 mode, and only for strings
    that are not valid UTF-8. Set it early (e.g. in the .dpr before
    Application.Initialize) when your forms were designed with another code
    page, e.g. DfmCodePage := 1253 for Greek. }
  DfmCodePage: Cardinal = 0;

  { Code page assumed by TStrings.LoadFromFile/LoadFromStream for text files
    without a BOM that are not valid UTF-8 (legacy ANSI files). 0 =
    SystemLegacyCodePage. Only used in UTF-8 mode. }
  LegacyTextCodePage: Cardinal = 0;

{ ---- UTF-8 helpers (work in every mode) ---- }

{ Byte length of the UTF-8 sequence that starts with Lead (1..4), 0 if Lead
  is not a valid lead byte. }
function Utf8SequenceLength(Lead: AnsiChar): Integer;
{ Strict UTF-8 validation (no overlong forms, no surrogates, max U+10FFFF). }
function IsValidUtf8(P: PAnsiChar; Len: Integer): Boolean; overload;
function IsValidUtf8(const S: AnsiString): Boolean; overload;
{ True when the buffer contains a byte >= $80. }
function HasNonAscii(P: PAnsiChar; Len: Integer): Boolean;

{ Code page conversions (CodePage 0 = CP_ACP). }
function CodePageToWide(const S: AnsiString; CodePage: Cardinal): WideString;
function WideToCodePage(const W: WideString; CodePage: Cardinal): AnsiString;
{ Converts text stored in a legacy code page to the process code page. In
  UTF-8 mode, valid UTF-8 input is returned unchanged; outside UTF-8 mode the
  input is returned unchanged. CodePage 0 = SystemLegacyCodePage. }
function LegacyToAnsi(const S: AnsiString; CodePage: Cardinal = 0): AnsiString;

{ Position mapping between UTF-8 byte offsets and UTF-16 code unit offsets
  (used for edit-control selections in UTF-8 mode). Offsets are 0-based. }
function Utf8OffsetToUtf16(const S: AnsiString; ByteOffset: Integer): Integer;
function Utf16OffsetToUtf8(const S: AnsiString; Utf16Offset: Integer): Integer;
{ Same mapping for a UTF-16 string (the text as Windows stores it). }
function WideOffsetToUtf8(const W: WideString; Utf16Offset: Integer): Integer;
function Utf8OffsetToWide(const W: WideString; ByteOffset: Integer): Integer;

{ Redirects the -A imports of Module (see above). Called automatically for
  the module that contains this unit; call it for other modules (packages,
  DLLs) that need it. Does nothing outside UTF-8 mode. }
procedure InstallUtf8Shims(Module: HMODULE);

{ Number of import slots redirected so far (diagnostics). }
function Utf8ShimsInstalled: Integer;

{ Redirects the -A imports of every Delphi module in the process: the
  program, the runtime packages and Delphi DLLs (System.LibModuleList). With
  runtime packages each package calls the -A functions through its own
  imports (the VCL draws text from vcl70.bpl). Called automatically at
  start-up and by SysUtils.LoadPackage, before the new package initializes;
  call it after loading Delphi DLLs in other ways. Modules already handled
  are left as they are. Does nothing outside UTF-8 mode or when
  D6_UTF8_SHIMS=0. }
procedure InstallUtf8ShimsForModules;

{ Detects UTF-8 mode and installs the shims, once. Runs in the initialization
  of this unit and, earlier, at the start of SysUtils' initialization: a
  program compiled against Borland's original rtl.dcp but running on the
  modernized rtl70.bpl does not list this unit in its initialization table
  (the original SysUtils does not use it), so this unit's initialization
  would not run there. IsUtf8Mode also calls it on first use. }
procedure InitializeUtf8Mode;

{ CreateWindowExA - or, in UTF-8 mode, CreateWindowExW (the class and window names converted from
  UTF-8) when DefWndProc, the window procedure the control passes its messages on to, is user32's
  own EDIT or COMBOBOX (no visual styles: comctl32 6's are not affected). Made by CreateWindowExA,
  user32's edit keeps its text as ANSI bytes and draws them through the code page of the font's
  charset: UTF-8 showed as Latin-1, and its positions counted bytes. Made by CreateWindowExW -
  with the same ANSI class and window procedure - it keeps Unicode text, draws it, answers the
  ANSI messages in exact UTF-8, and counts positions in UTF-16 units, as comctl32 6's edit does.
  A classic combo box makes its edit child the way it was made itself. TWinControl and TCustomMemo
  create their windows through this. }
function CreateWindowUtf8(ExStyle: DWORD; ClassName, WindowName: PAnsiChar; Style: DWORD;
  X, Y, Width, Height: Integer; Parent: HWND; Menu: HMENU; Instance: HINST; Param: Pointer;
  DefWndProc: Pointer): HWND;

implementation

{$IFDEF VER140}
{ Delphi 6 (this fork): the code is SysUtils' (SysUtf8.inc), which no unit of the run-time packages has to use this unit for:
  these routines call it through SysUtils.SysUtf8Api. }

uses
  SysUtils;

function IsUtf8Mode: Boolean;
begin
  Result := SysUtf8Api.IsUtf8Mode;
end;

function SystemLegacyCodePage: Cardinal;
begin
  Result := SysUtf8Api.SystemLegacyCodePage;
end;

function Utf8SequenceLength(Lead: AnsiChar): Integer;
begin
  Result := SysUtf8Api.Utf8SequenceLength(Lead);
end;

function IsValidUtf8(P: PAnsiChar; Len: Integer): Boolean;
begin
  Result := SysUtf8Api.IsValidUtf8(P, Len);
end;

function IsValidUtf8(const S: AnsiString): Boolean;
begin
  Result := SysUtf8Api.IsValidUtf8Str(S);
end;

function HasNonAscii(P: PAnsiChar; Len: Integer): Boolean;
begin
  Result := SysUtf8Api.HasNonAscii(P, Len);
end;

function CodePageToWide(const S: AnsiString; CodePage: Cardinal): WideString;
begin
  Result := SysUtf8Api.CodePageToWide(S, CodePage);
end;

function WideToCodePage(const W: WideString; CodePage: Cardinal): AnsiString;
begin
  Result := SysUtf8Api.WideToCodePage(W, CodePage);
end;

function LegacyToAnsi(const S: AnsiString; CodePage: Cardinal): AnsiString;
begin
  Result := SysUtf8Api.LegacyToAnsi(S, CodePage);
end;

function Utf8OffsetToUtf16(const S: AnsiString; ByteOffset: Integer): Integer;
begin
  Result := SysUtf8Api.Utf8OffsetToUtf16(S, ByteOffset);
end;

function Utf16OffsetToUtf8(const S: AnsiString; Utf16Offset: Integer): Integer;
begin
  Result := SysUtf8Api.Utf16OffsetToUtf8(S, Utf16Offset);
end;

function WideOffsetToUtf8(const W: WideString; Utf16Offset: Integer): Integer;
begin
  Result := SysUtf8Api.WideOffsetToUtf8(W, Utf16Offset);
end;

function Utf8OffsetToWide(const W: WideString; ByteOffset: Integer): Integer;
begin
  Result := SysUtf8Api.Utf8OffsetToWide(W, ByteOffset);
end;

procedure InstallUtf8Shims(Module: HMODULE);
begin
  SysUtf8Api.InstallUtf8Shims(Module);
end;

function Utf8ShimsInstalled: Integer;
begin
  Result := SysUtf8Api.Utf8ShimsInstalled;
end;

procedure InstallUtf8ShimsForModules;
begin
  SysUtf8Api.InstallUtf8ShimsForModules;
end;

procedure InitializeUtf8Mode;
begin
  SysUtf8Api.InitializeUtf8Mode;
end;

function CreateWindowUtf8(ExStyle: DWORD; ClassName, WindowName: PAnsiChar; Style: DWORD;
  X, Y, Width, Height: Integer; Parent: HWND; Menu: HMENU; Instance: HINST; Param: Pointer;
  DefWndProc: Pointer): HWND;
begin
  Result := SysUtf8Api.CreateWindowUtf8(ExStyle, ClassName, WindowName, Style, X, Y, Width, Height, Parent, Menu,
    Instance, Param, DefWndProc);
end;

{$ELSE}
{ Another compiler (RAD Studio's dcc64), whose SysUtils is its own: the code itself. }

uses
  Messages;

{$I SysUtf8.inc}
{$ENDIF}

initialization
{$IFDEF VER140}
  { the code page variables of the interface, which Classes reads through SysUtils }
  SysUtf8Api.DfmCodePage := @DfmCodePage;
  SysUtf8Api.LegacyTextCodePage := @LegacyTextCodePage;
{$ENDIF}
  InitializeUtf8Mode;
end.
