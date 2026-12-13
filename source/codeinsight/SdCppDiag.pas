unit SdCppDiag;
{ Error Insight for C++: bcc32's own diagnostics, run in the background.

  M2: a check runs when the file's text is the file's (a saved file; bcc32 reads it from disk).
  The result belongs to one text: it is kept under that text's hash and given back only for it,
  so that the marks cannot land on the lines of a later edit. When a check finishes the provider
  tells the page (OnDiagnosticsReady), which asks again. }

interface

uses
  Windows, Classes, SysUtils, SdCodeInsight, SdDroidCppRules;

type
  TCppDiag = class
  private
    FRoot: string;
    FArgs: string;                  // -I... -D... (the project's)
    FAndroid: Boolean;              // the code is for Android: scan the Android refusals instead of running bcc32
    FFileName: string;
    FHash: Cardinal;
    FText: string;
    FErrors: TCIErrors;
    FCount: Integer;
    FReady: Boolean;                // FErrors belong to FHash
    FRunning: Boolean;
    FProc, FThread: THandle;
    FRead: THandle;
    FOut: string;
    FCheckStart: Cardinal;
    function StartCheck: Boolean;
    function CommandLine(const FileName: string): string;
    procedure StopHandles;
    procedure ParseOutput(const Source: string);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Configure(const Dirs, Defines: TStrings; const CppRoot: string);
    { True: Errors are this very text's result. False: nothing for it yet (a check may have
      started); the caller keeps what it shows }
    function Diagnose(const FileName, Source: string; out Errors: TCIErrors;
      out Count: Integer): Boolean;
    { reads what a running check wrote; True when it just finished }
    function Pump: Boolean;
    property Running: Boolean read FRunning;
    property FileName: string read FFileName;
  end;

function CppTextHash(const S: string): Cardinal;

{ the C++ Android refusals (SdDroidCppRules) of Source as Error-Insight entries, in the text's line order - what the
  editor shows for a file of an Android project instead of bcc32's (irrelevant) diagnostics. True always; Count 0 when
  there is nothing to refuse. }
function ScanCppAndroidErrors(const FileName, Source: string; out Errors: TCIErrors; out Count: Integer): Boolean;

implementation

function CppTextHash(const S: string): Cardinal;
var
  I: Integer;
begin
  Result := 2166136261;
  for I := 1 to Length(S) do
  begin
    Result := Result xor Cardinal(Ord(S[I]));
    Result := Result * 16777619;
  end;
end;

{ 1-based start offset of Line in Source (0 for line 1) }
function LineOffsetOf(const Source: string; Line: Integer): Integer;
var
  K, N: Integer;
begin
  Result := 0;
  if Line <= 1 then Exit;
  N := 0;
  for K := 1 to Length(Source) do
    if Source[K] = #10 then
    begin
      Inc(N);
      if N = Line - 1 then
      begin
        Result := K;
        Exit;
      end;
    end;
  Result := Length(Source);
end;

function ScanCppAndroidErrors(const FileName, Source: string; out Errors: TCIErrors; out Count: Integer): Boolean;
var
  Findings: TAndroidCppFindings;
  N, I, LineStart, TokLen: Integer;
  E: TCIError;
begin
  Errors := nil;
  Count := 0;
  Result := True;
  N := ScanAndroidSource(Source, Findings);
  for I := 0 to N - 1 do
  begin
    if Count >= MaxErrors then Break;
    E.Line := Findings[I].Line;
    E.Col := 1;
    E.Msg := Findings[I].Message;
    E.Kind := ekWarning;
    E.FileName := '';
    { underline the line's first token, as bcc32's own messages do }
    LineStart := LineOffsetOf(Source, Findings[I].Line);
    TokLen := LineStart;
    while (TokLen < Length(Source)) and (Source[TokLen + 1] in [' ', #9]) do Inc(TokLen);
    E.Start := TokLen;
    while (TokLen < Length(Source)) and not (Source[TokLen + 1] in [' ', #9, #13, #10]) do Inc(TokLen);
    E.Len := TokLen - E.Start;
    if E.Len > 40 then E.Len := 40;
    SetLength(Errors, Count + 1);
    Errors[Count] := E;
    Inc(Count);
  end;
end;

{ the file's text as it is on disk, '' when it cannot be read }
function ReadFileText(const FileName: string): string;
var
  L: TStringList;
begin
  Result := '';
  if not FileExists(FileName) then Exit;
  L := TStringList.Create;
  try
    try
      L.LoadFromFile(FileName);
      Result := L.Text;
    except
      Result := '';
    end;
  finally
    L.Free;
  end;
end;

constructor TCppDiag.Create;
begin
  inherited Create;
  FRead := 0;
end;

destructor TCppDiag.Destroy;
begin
  StopHandles;
  inherited Destroy;
end;

procedure TCppDiag.Configure(const Dirs, Defines: TStrings; const CppRoot: string);
var
  I: Integer;
  D, U: string;
begin
  FRoot := CppRoot;
  { the code is for Android when the project defines ANDROID (the same the Pascal side uses) }
  FAndroid := False;
  { the command line's own text: the lists belong to the caller, this outlives the call }
  FArgs := '';
  if Dirs <> nil then
    for I := 0 to Dirs.Count - 1 do
    begin
      D := Trim(Dirs[I]);
      if D <> '' then
        FArgs := FArgs + ' -I"' + ExcludeTrailingPathDelimiter(D) + '"';
    end;
  if Defines <> nil then
    for I := 0 to Defines.Count - 1 do
    begin
      D := Trim(Defines[I]);
      if D <> '' then
        FArgs := FArgs + ' -D' + D;
      U := UpperCase(D);
      if (U = 'ANDROID') or (Copy(U, 1, 8) = 'ANDROID=') then FAndroid := True;
    end;
end;

procedure TCppDiag.StopHandles;
begin
  if FRead <> 0 then
  begin
    CloseHandle(FRead);
    FRead := 0;
  end;
  if FProc <> 0 then
  begin
    CloseHandle(FProc);
    FProc := 0;
  end;
  if FThread <> 0 then
  begin
    CloseHandle(FThread);
    FThread := 0;
  end;
end;

function TCppDiag.CommandLine(const FileName: string): string;
var
  Buf: array[0..MAX_PATH] of Char;
  Tmp: string;
  N: DWORD;
begin
  N := GetTempPath(SizeOf(Buf), Buf);
  Tmp := IncludeTrailingPathDelimiter(Copy(Buf, 1, N)) + 'r6cpp';
  ForceDirectories(Tmp);
  Result := '-c -q -v- -n"' + Tmp + '"' + FArgs + ' "' + FileName + '"';
end;

function TCppDiag.StartCheck: Boolean;
var
  SA: TSecurityAttributes;
  SI: TStartupInfo;
  PI: TProcessInformation;
  WritePipe: THandle;
  Cmd, Exe: string;
begin
  Result := False;
  StopHandles;
  Exe := FRoot + '\Bin\bcc32.exe';
  if not FileExists(Exe) then Exit;
  FillChar(SA, SizeOf(SA), 0);
  SA.nLength := SizeOf(SA);
  SA.bInheritHandle := True;
  if not CreatePipe(FRead, WritePipe, @SA, 0) then Exit;
  FillChar(SI, SizeOf(SI), 0);
  SI.cb := SizeOf(SI);
  SI.dwFlags := STARTF_USESHOWWINDOW or STARTF_USESTDHANDLES;
  SI.wShowWindow := SW_HIDE;
  SI.hStdOutput := WritePipe;
  SI.hStdError := WritePipe;
  SI.hStdInput := GetStdHandle(STD_INPUT_HANDLE);
  Cmd := '"' + Exe + '" ' + CommandLine(FFileName);
  if CreateProcess(nil, PChar(Cmd), nil, nil, True, $08000000, nil,
    PChar(ExtractFileDir(FFileName)), SI, PI) then
  begin
    CloseHandle(WritePipe);
    FProc := PI.hProcess;
    FThread := PI.hThread;
    FOut := '';
    FRunning := True;
    FCheckStart := GetTickCount;
    Result := True;
  end
  else
  begin
    CloseHandle(WritePipe);
    StopHandles;
  end;
end;

function TCppDiag.Diagnose(const FileName, Source: string; out Errors: TCIErrors;
  out Count: Integer): Boolean;
var
  H: Cardinal;
  Disk: string;
  Ext: string;
begin
  Errors := nil;
  Count := 0;
  Result := False;
  { bcc32 compiles a translation unit: not a header on its own }
  Ext := LowerCase(ExtractFileExt(FileName));
  if not ((Ext = '.cpp') or (Ext = '.c') or (Ext = '.cc') or (Ext = '.cxx')) then Exit;
  { a C++ Android file: the Android refusals (SdDroidCppRules), scanned now - there is nothing bcc32 could say about it }
  if FAndroid then
  begin
    H := CppTextHash(Source);
    if FReady and (H = FHash) and SameText(FileName, FFileName) then
    begin
      Errors := FErrors;
      Count := FCount;
      Result := True;
      Exit;
    end;
    ScanCppAndroidErrors(FileName, Source, FErrors, FCount);
    FFileName := FileName;
    FHash := H;
    FText := Source;
    FReady := True;
    Errors := FErrors;
    Count := FCount;
    Result := True;
    Exit;
  end;
  H := CppTextHash(Source);
  if FReady and (H = FHash) and SameText(FileName, FFileName) then
  begin
    Errors := FErrors;
    Count := FCount;
    Result := True;
    Exit;
  end;
  if FRunning then Exit;
  if FReady and (H = FHash) then Exit;         // the text of another file, same hash: unlikely
  { only a saved file: bcc32 reads it from disk }
  Disk := ReadFileText(FileName);
  if (Disk = '') or (CppTextHash(Disk) <> H) then Exit;
  FFileName := FileName;
  FHash := H;
  FText := Source;
  FErrors := nil;
  FCount := 0;
  FReady := False;
  StartCheck;
end;

function TCppDiag.Pump: Boolean;
var
  Avail, N: DWORD;
  Buf: array[0..8191] of Char;
  Code: DWORD;
begin
  Result := False;
  if not FRunning then Exit;
  while PeekNamedPipe(FRead, nil, 0, nil, @Avail, nil) and (Avail > 0) do
  begin
    N := 0;
    if not ReadFile(FRead, Buf, SizeOf(Buf) - 1, N, nil) or (N = 0) then Break;
    Buf[N] := #0;
    FOut := FOut + Copy(Buf, 1, N);
  end;
  if WaitForSingleObject(FProc, 0) = WAIT_TIMEOUT then
  begin
    { a check that never ends is not worth waiting for }
    if GetTickCount - FCheckStart > 60000 then
    begin
      TerminateProcess(FProc, 1);
      StopHandles;
      FRunning := False;
      Result := True;
    end;
    Exit;
  end;
  while PeekNamedPipe(FRead, nil, 0, nil, @Avail, nil) and (Avail > 0) do
  begin
    N := 0;
    if not ReadFile(FRead, Buf, SizeOf(Buf) - 1, N, nil) or (N = 0) then Break;
    Buf[N] := #0;
    FOut := FOut + Copy(Buf, 1, N);
  end;
  Code := 0;
  GetExitCodeProcess(FProc, Code);
  StopHandles;
  FRunning := False;
  ParseOutput(FText);
  FReady := True;
  Result := True;
end;

{ 'Error E2451 C:\...\Unit1.cpp 5: Undefined symbol' / 'Warning W8004 ... 7: ...' }
procedure TCppDiag.ParseOutput(const Source: string);
var
  L: TStringList;
  I, J, P, LineNo, K2: Integer;
  S, Rest, FilePart, Msg: string;
  Kind: TCIErrorKind;
  E: TCIError;
  LineStart, TokLen: Integer;

  function LineOffset(const Line: Integer): Integer;
  var
    K, N: Integer;
  begin
    Result := 0;
    if Line <= 1 then Exit;
    N := 0;
    for K := 1 to Length(Source) do
      if Source[K] = #10 then
      begin
        Inc(N);
        if N = Line - 1 then
        begin
          Result := K;
          Exit;
        end;
      end;
    Result := Length(Source);
  end;

begin
  FErrors := nil;
  FCount := 0;
  L := TStringList.Create;
  try
    L.Text := FOut;
    for I := 0 to L.Count - 1 do
    begin
      S := L[I];
      if Copy(S, 1, 6) = 'Error ' then
        Kind := ekError
      else if Copy(S, 1, 8) = 'Warning ' then
        Kind := ekWarning
      else
        Continue;
      { 'Error E2451 ' / 'Warning W8004 ' }
      if Kind = ekError then
        Rest := Copy(S, 11, MaxInt)
      else
        Rest := Copy(S, 13, MaxInt);
      { '<file> <line>: <msg>' - the colon after the line number }
      P := 0;
      for J := 2 to Length(Rest) - 1 do
        if (Rest[J] = ':') and (Rest[J + 1] = ' ') then
        begin
          { the token before the colon is the line number }
          LineNo := J - 1;
          while (LineNo >= 1) and (Rest[LineNo] = ' ') do
            Dec(LineNo);
          K2 := LineNo;
          while (LineNo >= 1) and (Rest[LineNo] in ['0'..'9']) do
            Dec(LineNo);
          if K2 > LineNo then
          begin
            LineNo := StrToIntDef(Copy(Rest, LineNo + 1, K2 - LineNo), 0);
            if LineNo > 0 then
            begin
              P := J;
              FilePart := Trim(Copy(Rest, 1, K2 - Length(IntToStr(LineNo)) - 1));
              Break;
            end;
          end;
        end;
      if (P = 0) or (LineNo <= 0) then Continue;
      FilePart := Trim(Copy(Rest, 1, P - 1));
      { drop the digits from the file part }
      J := Length(FilePart);
      while (J > 0) and (FilePart[J] in ['0'..'9']) do
        Dec(J);
      FilePart := Trim(Copy(FilePart, 1, J));
      Msg := Trim(Copy(Rest, P + 2, MaxInt));
      { the message of another file (a header's) is not put on this one }
      if not (SameText(FilePart, FFileName) or SameText(ExtractFileName(FilePart), ExtractFileName(FFileName))) then
        Continue;

      E.Start := LineOffset(LineNo);
      E.Len := 0;
      E.Line := LineNo;
      E.Col := 1;
      E.Msg := Msg;
      E.Kind := Kind;
      E.FileName := '';
      { a place to underline: the line's first token }
      LineStart := E.Start;
      TokLen := LineStart;
      while (TokLen < Length(Source)) and (Source[TokLen + 1] in [' ', #9]) do
        Inc(TokLen);
      E.Start := TokLen;
      while (TokLen < Length(Source)) and not (Source[TokLen + 1] in [' ', #9, #13, #10]) do
        Inc(TokLen);
      E.Len := TokLen - E.Start;
      if E.Len > 40 then E.Len := 40;

      if FCount >= MaxErrors then Break;
      SetLength(FErrors, FCount + 1);
      FErrors[FCount] := E;
      Inc(FCount);
    end;
  finally
    L.Free;
  end;
end;

end.

