{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit IniFiles;

{ D6 Studio's IniFiles for Android programs: TMemIniFile, an ini file's sections and keys in memory written by
  UpdateFile, and TIniFile, which writes the file at every change. A file name without a folder is the program's
  own files folder's. }

interface

uses
  SysUtils, Classes;

type
  TCustomIniFile = class(TObject)
  private
    FFileName: string;
    FLines: TStringList;
    FModified: Boolean;
    function SectionStart(const Section: string): Integer;
    function SectionEnd(Start: Integer): Integer;
    function KeyLine(const Section, Ident: string): Integer;
  protected
    procedure Changed; virtual;
  public
    constructor Create(const FileName: string);
    destructor Destroy; override;
    function SectionExists(const Section: string): Boolean;
    function ValueExists(const Section, Ident: string): Boolean;
    function ReadString(const Section, Ident, Default: string): string;
    procedure WriteString(const Section, Ident, Value: string);
    function ReadInteger(const Section, Ident: string; Default: Integer): Integer;
    procedure WriteInteger(const Section, Ident: string; Value: Integer);
    function ReadBool(const Section, Ident: string; Default: Boolean): Boolean;
    procedure WriteBool(const Section, Ident: string; Value: Boolean);
    function ReadFloat(const Section, Ident: string; Default: Double): Double;
    procedure WriteFloat(const Section, Ident: string; Value: Double);
    procedure ReadSection(const Section: string; Strings: TStrings);
    procedure ReadSections(Strings: TStrings);
    procedure ReadSectionValues(const Section: string; Strings: TStrings);
    procedure EraseSection(const Section: string);
    procedure DeleteKey(const Section, Ident: string);
    procedure UpdateFile; virtual;
    property FileName: string read FFileName;
  end;

  TMemIniFile = class(TCustomIniFile)
  public
    procedure Clear;
    procedure GetStrings(List: TStrings);
    procedure SetStrings(List: TStrings);
  end;

  TIniFile = class(TCustomIniFile)
  protected
    procedure Changed; override;
  end;

implementation

constructor TCustomIniFile.Create(const FileName: string);
begin
  FFileName := FileName;
  FLines := TStringList.Create;
  if FileExists(FileName) then FLines.LoadFromFile(FileName);
end;

destructor TCustomIniFile.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

procedure TCustomIniFile.Changed;
begin
  FModified := True;
end;

procedure TCustomIniFile.UpdateFile;
begin
  FLines.SaveToFile(FFileName);
  FModified := False;
end;

{ Line a section's header ([Name]): True, its Name }
function SectionLine(const Line: string; out Name: string): Boolean;
var
  S: string;
begin
  S := Trim(Line);
  Result := (Length(S) > 1) and (S[1] = '[') and (S[Length(S)] = ']');
  if Result then Name := Copy(S, 2, Length(S) - 2) else Name := '';
end;

{ Line an Ident=Value line: True, its Ident }
function KeyOf(const Line: string; out Key: string): Boolean;
var
  P: Integer;
begin
  P := Pos('=', Line);
  Result := P > 0;
  if Result then Key := Trim(Copy(Line, 1, P - 1)) else Key := '';
end;

function TCustomIniFile.SectionStart(const Section: string): Integer;
var
  Name: string;
begin
  for Result := 0 to FLines.Count - 1 do
    if SectionLine(FLines[Result], Name) and AnsiSameText(Name, Section) then Exit;
  Result := -1;
end;

{ the line after a section's last: the next section's header or the end }
function TCustomIniFile.SectionEnd(Start: Integer): Integer;
var
  S: string;
begin
  Result := Start + 1;
  while Result < FLines.Count do
  begin
    S := Trim(FLines[Result]);
    if (S <> '') and (S[1] = '[') then Exit;
    Inc(Result);
  end;
end;

function TCustomIniFile.KeyLine(const Section, Ident: string): Integer;
var
  Start: Integer;
  Key: string;
begin
  Result := -1;
  Start := SectionStart(Section);
  if Start < 0 then Exit;
  for Result := Start + 1 to SectionEnd(Start) - 1 do
    if KeyOf(FLines[Result], Key) and AnsiSameText(Key, Ident) then Exit;
  Result := -1;
end;

function TCustomIniFile.SectionExists(const Section: string): Boolean;
begin
  Result := SectionStart(Section) >= 0;
end;

function TCustomIniFile.ValueExists(const Section, Ident: string): Boolean;
begin
  Result := KeyLine(Section, Ident) >= 0;
end;

function TCustomIniFile.ReadString(const Section, Ident, Default: string): string;
var
  I: Integer;
begin
  I := KeyLine(Section, Ident);
  if I < 0 then Result := Default
  else Result := Copy(FLines[I], Pos('=', FLines[I]) + 1, MaxInt);
end;

procedure TCustomIniFile.WriteString(const Section, Ident, Value: string);
var
  I, Start, Stop: Integer;
begin
  I := KeyLine(Section, Ident);
  if I >= 0 then FLines[I] := Ident + '=' + Value
  else
  begin
    Start := SectionStart(Section);
    if Start < 0 then
    begin
      if (FLines.Count > 0) and (Trim(FLines[FLines.Count - 1]) <> '') then FLines.Add('');
      FLines.Add('[' + Section + ']');
      FLines.Add(Ident + '=' + Value);
    end
    else
    begin
      Stop := SectionEnd(Start);
      while (Stop > Start + 1) and (Trim(FLines[Stop - 1]) = '') do Dec(Stop);
      FLines.Insert(Stop, Ident + '=' + Value);
    end;
  end;
  Changed;
end;

function TCustomIniFile.ReadInteger(const Section, Ident: string; Default: Integer): Integer;
begin
  Result := StrToIntDef(ReadString(Section, Ident, ''), Default);
end;

procedure TCustomIniFile.WriteInteger(const Section, Ident: string; Value: Integer);
begin
  WriteString(Section, Ident, IntToStr(Value));
end;

function TCustomIniFile.ReadBool(const Section, Ident: string; Default: Boolean): Boolean;
begin
  Result := ReadInteger(Section, Ident, Ord(Default)) <> 0;
end;

procedure TCustomIniFile.WriteBool(const Section, Ident: string; Value: Boolean);
begin
  WriteInteger(Section, Ident, Ord(Value));
end;

function TCustomIniFile.ReadFloat(const Section, Ident: string; Default: Double): Double;
begin
  Result := StrToFloatDef(ReadString(Section, Ident, ''), Default);
end;

procedure TCustomIniFile.WriteFloat(const Section, Ident: string; Value: Double);
begin
  WriteString(Section, Ident, FloatToStr(Value));
end;

procedure TCustomIniFile.ReadSection(const Section: string; Strings: TStrings);
var
  Start, I: Integer;
  Key: string;
begin
  Strings.Clear;
  Start := SectionStart(Section);
  if Start < 0 then Exit;
  for I := Start + 1 to SectionEnd(Start) - 1 do
    if KeyOf(FLines[I], Key) then Strings.Add(Key);
end;

procedure TCustomIniFile.ReadSections(Strings: TStrings);
var
  I: Integer;
  Name: string;
begin
  Strings.Clear;
  for I := 0 to FLines.Count - 1 do
    if SectionLine(FLines[I], Name) then Strings.Add(Name);
end;

procedure TCustomIniFile.ReadSectionValues(const Section: string; Strings: TStrings);
var
  Start, I: Integer;
begin
  Strings.Clear;
  Start := SectionStart(Section);
  if Start < 0 then Exit;
  for I := Start + 1 to SectionEnd(Start) - 1 do
    if Pos('=', FLines[I]) > 0 then Strings.Add(FLines[I]);
end;

procedure TCustomIniFile.EraseSection(const Section: string);
var
  Start, Stop: Integer;
begin
  Start := SectionStart(Section);
  if Start < 0 then Exit;
  Stop := SectionEnd(Start);
  while Stop > Start do
  begin
    Dec(Stop);
    FLines.Delete(Stop);
  end;
  Changed;
end;

procedure TCustomIniFile.DeleteKey(const Section, Ident: string);
var
  I: Integer;
begin
  I := KeyLine(Section, Ident);
  if I < 0 then Exit;
  FLines.Delete(I);
  Changed;
end;

procedure TMemIniFile.Clear;
begin
  FLines.Clear;
  Changed;
end;

procedure TMemIniFile.GetStrings(List: TStrings);
begin
  List.Assign(FLines);
end;

procedure TMemIniFile.SetStrings(List: TStrings);
begin
  FLines.Assign(List);
  Changed;
end;

procedure TIniFile.Changed;
begin
  UpdateFile;
end;

end.