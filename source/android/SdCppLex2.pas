unit SdCppLex2;
{ C++ front end for Android programs, F2: the tokenizer for the C++Builder 6 dialect the Android compiler
  accepts. It reads the text cpp32 restored (SdCppPrep2), keeps comments out and string/char literals whole,
  and feeds SdCppParse. A preprocessor line (#...) is not expanded here - Phase 1 reads text cpp32 already
  restored - but it is recognised as one token so the parser never sees a stray '#'.

  The scanner keeps a 1-based cursor over the text with the line and column of the next character, so every
  token carries the position the Messages view reports. Whitespace, // comments and /* */ comments are
  skipped. CR/LF and CR are normalised to LF in the constructor, so a newline is a single character. }

interface

uses
  SysUtils, Classes;

type
  TSdCppTokKind = (
    tkEof, tkIdent, tkKeyword, tkInt, tkFloat, tkString, tkChar, tkOp, tkPreproc);

  { one token: its kind and source text, plus the decoded value for the kinds that have one }
  TSdCppToken = record
    Kind: TSdCppTokKind;
    Text: string;         // the identifier/keyword/operator text, or the literal's source text (with quotes)
    Line, Col: Integer;   // 1-based position of the token's first character
    IntValue: Int64;      // tkInt
    FloatValue: Extended; // tkFloat
    StrValue: string;     // tkString and tkChar, escapes decoded
  end;

  TSdCppLexer = class
  private
    FText: string;
    FLen: Integer;
    FPos: Integer;        // 1-based index of the next character
    FLine, FCol: Integer;
    function Ch(Offset: Integer): Char;
    procedure Advance(Count: Integer);
    procedure SkipBlanks;
    function ReadIdent: string;
    function ReadNumber(const StartLine, StartCol: Integer): TSdCppToken;
    function ReadQuoted(Quote: Char; const StartLine, StartCol: Integer): TSdCppToken;
    function MatchOperator: string;
  public
    constructor Create(const AText: string);
    { the next token; tkEof after the last one, and every call after that }
    function Next: TSdCppToken;
  end;

{ decodes the escape sequences of a C++ char/string literal's body; the input has no surrounding quotes }
function SdCppDecodeEscapes(const Body: string): string;
{ True when Word is a C++Builder 6 keyword the front end knows (case-sensitive, as in C++) }
function SdCppIsKeyword(const Word: string): Boolean;

implementation

const
  { every keyword the parser may test by text; the parser decides whether it is reserved there - the scanner
    only says "this word is one of these" }
  CppKeywordText =
    'asm,auto,bool,break,case,catch,char,class,const,const_cast,continue,default,delete,do,double,' +
    'dynamic_cast,else,enum,explicit,export,extern,false,float,for,friend,goto,if,inline,int,long,' +
    'mutable,namespace,new,operator,private,protected,public,register,reinterpret_cast,return,short,' +
    'signed,sizeof,static,static_cast,struct,switch,template,this,throw,true,try,typedef,typeid,' +
    'typename,union,unsigned,using,virtual,void,volatile,wchar_t,while,' +
    '__asm,__cdecl,__classid,__closure,__declspec,__except,__fastcall,__finally,__inline,__int8,' +
    '__int16,__int32,__int64,__pascal,__property,__published,__rtti,__stdcall,__thread,__try,__uuidof,' +
    '__automated,__interface,__delphireturn,__dispid';

var
  GKeywords: TStringList;

function HexDigitValue(C: Char): Integer;
begin
  case C of
    '0'..'9': Result := Ord(C) - Ord('0');
    'a'..'f': Result := Ord(C) - Ord('a') + 10;
    'A'..'F': Result := Ord(C) - Ord('A') + 10;
  else
    Result := -1;
  end;
end;

function SdCppIsKeyword(const Word: string): Boolean;
begin
  Result := (GKeywords <> nil) and (GKeywords.IndexOf(Word) >= 0);
end;

function SdCppDecodeEscapes(const Body: string): string;
var
  I, N, K, V: Integer;
  C: Char;
begin
  Result := '';
  I := 1;
  N := Length(Body);
  while I <= N do
  begin
    C := Body[I];
    if (C <> '\') or (I = N) then
    begin
      Result := Result + C;
      Inc(I);
      Continue;
    end;
    Inc(I);
    C := Body[I];
    case C of
      'n': begin Result := Result + #10; Inc(I); end;
      't': begin Result := Result + #9; Inc(I); end;
      'r': begin Result := Result + #13; Inc(I); end;
      'a': begin Result := Result + #7; Inc(I); end;
      'b': begin Result := Result + #8; Inc(I); end;
      'f': begin Result := Result + #12; Inc(I); end;
      'v': begin Result := Result + #11; Inc(I); end;
      'x', 'X':
        begin
          { \xNN - up to two hex digits }
          Inc(I);
          V := 0;
          K := 0;
          while (I <= N) and (K < 2) and (HexDigitValue(Body[I]) >= 0) do
          begin
            V := V * 16 + HexDigitValue(Body[I]);
            Inc(I);
            Inc(K);
          end;
          Result := Result + Chr(V and $FF);
        end;
      '0'..'7':
        begin
          { \NNN - up to three octal digits, the first already read }
          V := Ord(C) - Ord('0');
          Inc(I);
          K := 1;
          while (I <= N) and (K < 3) and (Body[I] in ['0'..'7']) do
          begin
            V := V * 8 + (Ord(Body[I]) - Ord('0'));
            Inc(I);
            Inc(K);
          end;
          Result := Result + Chr(V and $FF);
        end;
    else
      begin
        { \\ \' \" \? and an unknown escape: the character itself. A raw line continuation (backslash, LF)
          contributes nothing. }
        if C <> #10 then Result := Result + C;
        Inc(I);
      end;
    end;
  end;
end;

constructor TSdCppLexer.Create(const AText: string);
var
  S: string;
begin
  inherited Create;
  S := AText;
  S := StringReplace(S, #13#10, #10, [rfReplaceAll]);
  S := StringReplace(S, #13, #10, [rfReplaceAll]);
  FText := S;
  FLen := Length(FText);
  FPos := 1;
  FLine := 1;
  FCol := 1;
  { drop a leading UTF-8 byte-order mark so the first token is not confused by it }
  if (FLen >= 3) and (FText[1] = #$EF) and (FText[2] = #$BB) and (FText[3] = #$BF) then
    FPos := 4;
end;

function TSdCppLexer.Ch(Offset: Integer): Char;
var
  P: Integer;
begin
  P := FPos + Offset;
  if (P >= 1) and (P <= FLen) then Result := FText[P] else Result := #0;
end;

procedure TSdCppLexer.Advance(Count: Integer);
var
  I: Integer;
begin
  for I := 1 to Count do
  begin
    if FPos > FLen then Exit;
    if FText[FPos] = #10 then
    begin
      Inc(FLine);
      FCol := 1;
    end
    else
      Inc(FCol);
    Inc(FPos);
  end;
end;

procedure TSdCppLexer.SkipBlanks;
begin
  while FPos <= FLen do
  begin
    case FText[FPos] of
      ' ', #9, #10, #12, #11:
        Advance(1);
      '/':
        if Ch(1) = '/' then
        begin
          while (FPos <= FLen) and (FText[FPos] <> #10) do Advance(1);
        end
        else if Ch(1) = '*' then
        begin
          Advance(2);
          while (FPos <= FLen) and not ((FText[FPos] = '*') and (Ch(1) = '/')) do Advance(1);
          if FPos <= FLen then Advance(2);
        end
        else
          Exit;
    else
      Exit;
    end;
  end;
end;

function TSdCppLexer.ReadIdent: string;
var
  Start: Integer;
begin
  Start := FPos;
  while (FPos <= FLen) and (FText[FPos] in ['a'..'z', 'A'..'Z', '0'..'9', '_']) do Advance(1);
  Result := Copy(FText, Start, FPos - Start);
end;

function TSdCppLexer.ReadNumber(const StartLine, StartCol: Integer): TSdCppToken;
var
  Start, K: Integer;
  IsFloat, IsHex: Boolean;
  Body: string;

  function DigitRun(Hex: Boolean): Boolean;
  var
    From: Integer;
  begin
    From := FPos;
    if Hex then
    begin
      while (FPos <= FLen) and (FText[FPos] in ['0'..'9', 'a'..'f', 'A'..'F']) do Advance(1);
    end
    else
    begin
      while (FPos <= FLen) and (FText[FPos] in ['0'..'9']) do Advance(1);
    end;
    Result := FPos > From;
  end;

begin
  Start := FPos;
  IsFloat := False;
  IsHex := False;
  if (Ch(0) = '0') and ((Ch(1) = 'x') or (Ch(1) = 'X')) then
  begin
    IsHex := True;
    Advance(2);
    DigitRun(True);
  end
  else
  begin
    DigitRun(False);
    if Ch(0) = '.' then
    begin
      IsFloat := True;
      Advance(1);
      DigitRun(False);
    end;
    if Ch(0) in ['e', 'E'] then
    begin
      IsFloat := True;
      Advance(1);
      if Ch(0) in ['+', '-'] then Advance(1);
      DigitRun(False);
    end;
  end;
  while (FPos <= FLen) and (FText[FPos] in ['u', 'U', 'l', 'L', 'f', 'F']) do Advance(1);
  Body := Copy(FText, Start, FPos - Start);
  Result.Kind := tkInt;
  Result.Text := Body;
  Result.Line := StartLine;
  Result.Col := StartCol;
  Result.IntValue := 0;
  Result.FloatValue := 0;
  Result.StrValue := '';
  if IsFloat then
  begin
    Result.Kind := tkFloat;
    if (Body <> '') and (Body[Length(Body)] in ['f', 'F']) then
      Delete(Body, Length(Body), 1);
    try
      Result.FloatValue := StrToFloat(Body);
    except
      Result.FloatValue := 0;
    end;
  end
  else if IsHex then
  begin
    try
      Result.IntValue := StrToInt64(Body);
    except
      Result.IntValue := 0;
    end;
  end
  else if (Length(Body) > 1) and (Body[1] = '0') and (Body[2] in ['0'..'7']) then
  begin
    { a leading 0 with more digits is octal: 010 is 8, not 10 }
    try
      Result.IntValue := 0;
      K := 2;
      while (K <= Length(Body)) and (Body[K] in ['0'..'7']) do
      begin
        Result.IntValue := Result.IntValue * 8 + (Ord(Body[K]) - Ord('0'));
        Inc(K);
      end;
    except
      Result.IntValue := 0;
    end;
  end
  else
  begin
    try
      Result.IntValue := StrToInt64(Body);
    except
      Result.IntValue := 0;
    end;
  end;
end;

function TSdCppLexer.ReadQuoted(Quote: Char; const StartLine, StartCol: Integer): TSdCppToken;
var
  Start, BodyStart, TextLen: Integer;
  Body: string;
begin
  Start := FPos;
  Advance(1); { the opening quote }
  BodyStart := FPos;
  while (FPos <= FLen) and (FText[FPos] <> Quote) and (FText[FPos] <> #10) do
  begin
    if FText[FPos] = '\' then Advance(1);
    if FPos <= FLen then Advance(1);
  end;
  Body := Copy(FText, BodyStart, FPos - BodyStart);
  TextLen := FPos - Start;
  if (FPos <= FLen) and (FText[FPos] = Quote) then Inc(TextLen);
  Result.Kind := tkString;
  if Quote = '''' then Result.Kind := tkChar;
  Result.Text := Copy(FText, Start, TextLen);
  Result.Line := StartLine;
  Result.Col := StartCol;
  Result.IntValue := 0;
  Result.FloatValue := 0;
  Result.StrValue := SdCppDecodeEscapes(Body);
  if (FPos <= FLen) and (FText[FPos] = Quote) then Advance(1);
end;

function TSdCppLexer.MatchOperator: string;
const
  Ops: array[0..51] of string = (
    '<<=', '>>=', '...', '->*',
    '::', '->', '++', '--', '<<', '>>', '<=', '>=', '==', '!=', '&&', '||',
    '+=', '-=', '*=', '/=', '%=', '&=', '|=', '^=', '##', '.*',
    '+', '-', '*', '/', '%', '=', '<', '>', '!', '~', '&', '|', '^', '?', ':',
    ';', ',', '.', '(', ')', '[', ']', '{', '}', '#', '\');
var
  I, N: Integer;
begin
  Result := '';
  for I := Low(Ops) to High(Ops) do
  begin
    N := Length(Ops[I]);
    if (FPos + N - 1 <= FLen) and (Copy(FText, FPos, N) = Ops[I]) then
    begin
      Result := Ops[I];
      Advance(N);
      Exit;
    end;
  end;
end;

function TSdCppLexer.Next: TSdCppToken;
var
  StartLine, StartCol: Integer;
  C: Char;
  Word, Op: string;
begin
  SkipBlanks;
  StartLine := FLine;
  StartCol := FCol;
  Result.Kind := tkEof;
  Result.Text := '';
  Result.Line := StartLine;
  Result.Col := StartCol;
  Result.IntValue := 0;
  Result.FloatValue := 0;
  Result.StrValue := '';
  if FPos > FLen then Exit;
  C := FText[FPos];
  if C = '#' then
  begin
    Word := '';
    while (FPos <= FLen) and (FText[FPos] <> #10) do
    begin
      Word := Word + FText[FPos];
      Advance(1);
    end;
    Result.Kind := tkPreproc;
    Result.Text := Word;
    Exit;
  end;
  if C in ['a'..'z', 'A'..'Z', '_'] then
  begin
    Word := ReadIdent;
    Result.Text := Word;
    if SdCppIsKeyword(Word) then Result.Kind := tkKeyword else Result.Kind := tkIdent;
    Exit;
  end;
  if C in ['0'..'9'] then
  begin
    Result := ReadNumber(StartLine, StartCol);
    Exit;
  end;
  if (C = '"') or (C = '''') then
  begin
    Result := ReadQuoted(C, StartLine, StartCol);
    Exit;
  end;
  Op := MatchOperator;
  if Op <> '' then
  begin
    Result.Kind := tkOp;
    Result.Text := Op;
    Exit;
  end;
  Result.Kind := tkOp;
  Result.Text := C;
  Advance(1);
end;

function BuildKeywords: TStringList;
var
  Parts: TStringList;
  I: Integer;
begin
  Result := TStringList.Create;
  Result.CaseSensitive := True;
  Result.Sorted := True;
  Result.Duplicates := dupIgnore;
  Parts := TStringList.Create;
  try
    Parts.CommaText := CppKeywordText;
    for I := 0 to Parts.Count - 1 do
      Result.Add(Trim(Parts[I]));
  finally
    Parts.Free;
  end;
end;

initialization
  GKeywords := BuildKeywords;

finalization
  GKeywords.Free;

end.
