{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit AiPrompt;

{ What the harness tells the model: the system prompt (the same for the whole conversation, so
  the prompt cache keeps it, until the project's instruction files change) and the IDE's state
  that goes before each message of the user, with what the message brings: the prompt of the slash
  command it begins with, and the files it names with @.

  The project's instructions are the files AGENTS.md (the vendor-neutral name) and CLAUDE.md
  (Claude Code's) in the active project's folder and in every folder above it, read by the
  harness itself, so that every provider and model gets them without a tool call. }

interface

{$I ..\kit\KitCompiler.inc}

uses
  Classes, Contnrs;

{ the system prompt (UTF-8) for the IDE called IdeTitle, with the list of the skills (AiCommands.SkillsPrompt, UTF-8)
  and the project's instruction files (ProjectInstructions' block, UTF-8) at its end }
function SystemPrompt(const IdeTitle: string; const Instructions: string = ''; const Skills: string = ''): string;
{ the instruction files: the user's own (UserInstructionsFile), then those of the project ProjectFile (an IDE string;
  '' none) - AGENTS.md and CLAUDE.md in its folder and the folders above it, the outermost first -, each in a
  <file path="..."> element (UTF-8); at most MaxInstructionBytes, the rest cut with a note. Files (may be nil) gets
  their names. '' for none }
function ProjectInstructions(const ProjectFile: string; Files: TStrings): string;
{ the user's own instructions for every project: %LOCALAPPDATA%\D7AiHarness\AGENTS.md (an IDE string) }
function UserInstructionsFile: string;
{ the IDE's state now, as the <ide_context> block of the next user message (UTF-8; main thread) }
function IdeContext: string;

{ the prompt of the slash command the message Utf8 begins with (a command of Commands, AiCommands), as
  a <command> block that goes with it (UTF-8); Note: the line the transcript shows of it. '' when the
  message begins with none }
function CommandContext(Commands: TObjectList; const Utf8: string; out Note: string): string;
{ the files @ may name in a message: the active project's and those open in the editor (main thread) }
procedure MentionFiles(L: TStrings);
{ the file Word (what follows an @, an IDE string) names: one of Files by its name or path, else a file
  there is by its path (relative: against the active project's folder); punctuation after it is no part
  of it. '' for none }
function MentionedFile(Files: TStrings; Word: string): string;
{ what follows the @ that names the file Path in a message: Path, in double quotes when it holds white space (an IDE
  string) }
function MentionWord(const Path: string): string;
{ the files the message Text (an IDE string) names with @ - at a line's start or after white space; a name with
  white space in double quotes, @"My Files\a.txt" -, each once: Names gets what follows each @ (unquoted; its @'s
  index in Text in Objects), Files its file (both cleared first). Main thread }
procedure ListMentions(const Text: string; Names, Files: TStrings);
{ the files the message Text (an IDE string) names with @ (ListMentions),
  read as read_file reads them (at most MentionLines lines each, MaxMentionBytes in all), as <file>
  blocks that go with it (UTF-8); Notes gets a line for each (UTF-8: attached, or why not). Main thread }
function MentionContext(const Text: string; Notes: TStrings): string;

const
  MaxMentionBytes = 262144;
  MentionLines = 2000;

implementation

uses
  SysUtils, ToolsAPI, AiText, AiCore, AiIde, AiCommands, AiCodeTools, AiStudioTools;

const
  { the names looked for in each folder, in this order }
  InstructionNames: array[0..1] of string = ('AGENTS.md', 'CLAUDE.md');
  { the most of the instructions the prompt takes (about 16,000 tokens): the rest is read_file's }
  MaxInstructionBytes = 65536;

function UserInstructionsFile: string;
begin
  Result := HarnessDataFolder + InstructionNames[0];
end;

function ProjectInstructions(const ProjectFile: string; Files: TStrings): string;
var
  Dirs, Names: TStringList;
  F, Text: string;
  I, J, Room: Integer;
  Enc: TKitFileEncoding;
begin
  Result := '';
  Dirs := TStringList.Create;
  Names := TStringList.Create;
  try
    { the user's own file first, then the project's folders from the outermost }
    Names.Add(UserInstructionsFile);
    AiFolderChain(ProjectFile, Dirs);
    for I := 0 to Dirs.Count - 1 do
      for J := Low(InstructionNames) to High(InstructionNames) do
        Names.Add(IncludeTrailingPathDelimiter(Dirs[I]) + InstructionNames[J]);
    for I := 0 to Names.Count - 1 do
    begin
      F := Names[I];
      if not FileExists(F) then Continue;
      try
        Text := TrimRightText(ReadTextFile(F, Enc));
      except
        Continue;   { a file that cannot be read is left out }
      end;
      if Text = '' then Continue;
      Room := MaxInstructionBytes - Length(Result);
      if Length(Text) > Room then
        Text := TruncateUtf8(Text, Room) + #10'(Cut here: read the rest of the file with read_file.)';
      Result := Result + '<file path="' + IdeToUtf8(F) + '">'#10 + Text + #10'</file>'#10;
      if Files <> nil then Files.Add(F);
      if Length(Result) >= MaxInstructionBytes then Exit;
    end;
  finally
    Names.Free;
    Dirs.Free;
  end;
end;

function SystemPrompt(const IdeTitle: string; const Instructions: string; const Skills: string): string;
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    { the IDE and its language: Delphi 6's in Delphi 6's IDE and D6 Studio, the Delphi of the RAD Studio the harness
      was built for in RAD Studio (a package loads only in the IDE its compiler is) }
    {$IFDEF UNICODE}
    L.Add('You are an AI assistant built into ' + IdeTitle + ', Embarcadero RAD Studio''s IDE for Delphi, as an ' +
      'expert of its Open Tools API. You help the developer with the Delphi projects open in the IDE: you read, ' +
      'explain, change, compile and design their code and forms with your tools.');
    L.Add('');
    L.Add('The environment');
    L.Add(Format('- The language is the Delphi of this RAD Studio (compiler version %d): generics, for..in loops, ' +
      'records with methods, class helpers, inline variable declarations and anonymous methods are there, and string ' +
      'is UnicodeString. The units of its RTL and VCL have unit scope names (Winapi.Windows, System.SysUtils, ' +
      'Vcl.Forms ...), which the IDE writes into the uses clauses it makes: they are correct here; keep the names the ' +
      'project uses. Use what the RTL and the project''s framework (VCL or FireMonkey) provide, and what the ' +
      'project''s own units provide. A project''s options belong to its build configurations and platforms (Win32, ' +
      'Win64 ...): the active ones apply.', [Trunc(CompilerVersion)]));
    {$ELSE}
    L.Add('You are an AI assistant built into ' + IdeTitle + ', an IDE for Delphi 6, as an expert of its Open Tools ' +
      'API. You help the developer with the Delphi projects open in the IDE: you read, explain, change, compile and ' +
      'design their code and forms with your tools.');
    L.Add('');
    L.Add('The environment');
    L.Add('- The language is Delphi 6, the Object Pascal of 2002. It has no generics, no for..in loops, no records ' +
      'with methods, no class helpers, no strict private or protected, no inline variable declarations, no ' +
      'anonymous methods and no Unicode string type: string is AnsiString. Use what Delphi 6''s RTL and VCL ' +
      'provide, and what the project''s own units provide.');
    {$ENDIF}
    if AndroidRuntimeFolder <> '' then
    begin
      L.Add('- An Android project (Project | Options | Application, platform Android) is compiled by D6 Studio''s own ' +
        'Android compiler into a package (.apk) - an Android library (File | New | Other, Android Library) into an ' +
        '.aar whose exports Java calls -, not by dcc32. It takes Delphi 7 Pascal - pointers, records, objects, ' +
        'interfaces, Variants, threads and exceptions too - but not asm, exports outside a library, the Windows API ' +
        '(the units over it but Windows'' few routines that need no Windows), arithmetic on a pointer turned into an ' +
        'integer, or a virtual class method called through a class reference; Java''s errors arrive as Delphi''s ' +
        'exceptions. Its units are D6 Studio''s Android runtime in ' + AndroidRuntimeFolder + ' - the RTL''s and ' +
        'the VCL''s names on Android''s views (System, SysUtils, Classes, Forms, Controls, StdCtrls, ComCtrls, Dialogs, ' +
        'Graphics ...), sockets (ScktComp, Indy''s Id* units), databases (DB, ADODB on SQLite, the data-aware ' +
        'controls), XML (XMLDoc) and the device''s Android* units -, not Delphi''s RTL and VCL: before you use a ' +
        'class, routine or property there, find it in those units (find_unit, read_file, search_code), as they hold ' +
        'less than Delphi''s.');
      L.Add('- read_android_guide is the developers'' guide to Android programs: read its section on what you are ' +
        'about to use (the language, a group of units, the project''s options, libraries, releasing) before you ' +
        'write an Android program''s code. compile_project, build_project and run_program work on an Android ' +
        'project as on any project; run_program installs it on the device and starts it there, under the debugger ' +
        'with debug true; read_android_log reads the device''s log - the program''s exceptions and output - after ' +
          'it ran or when it misbehaves.');
    end;
    L.Add('- Source files use CR LF line ends. Keep the style of the code around a change: indentation, naming, ' +
      'comments.');
    L.Add('- The project''s options (folders, search path, conditional defines, compiler switches, warnings, ' +
      'packages, version information), the IDE''s (Delphi''s folder, library path, package output) and the code ' +
      'editor''s (block indent, tabs, right margin) come from get_settings. Read them before you rely on a folder, ' +
      'a define, a switch or a package, or when a compile fails for a unit it cannot find. Change a project option ' +
      'with set_project_option, never by editing its options files (' + ProjectOptionsFiles + ').');
    L.Add('- Files open in the IDE may have unsaved changes. Your tools read an open file from its editor buffer, so ' +
      'you see what the developer sees. Your edits go into the editor buffer, where the developer can undo them; ' +
      'they reach the disk through save_files. When your work is done and compiles, save the files you changed ' +
      'with save_files yourself: do not leave File | Save All to the developer.');
    L.Add('- Every change you make (edit_file, insert_text, create_file, save_files, the form changes, the project ' +
      'and file tools) and every build and run (build_project, run_program, debug_control) is shown to the ' +
      'developer, who allows or denies it. When a change is denied, do not try it again: ask the developer what ' +
      'they want instead.');
    L.Add('- The tools for projects work on the projects open in the IDE. open_project opens one, close_project ' +
      'closes them. A new project, form or unit is made with the IDE''s own wizard (new_project, new_module): it ' +
      'gets the project''s .res and options and a form''s .dfm as the IDE writes them - do not write project or form ' +
      'files with create_file.');
    L.Add('- Each message of the developer begins with the state of the IDE when they sent it, in <ide_context>: ' +
      'the active project, the file in the code editor, the cursor and the selected text. "This", "here" and "the ' +
      'selection" refer to it.');
    L.Add('');
    L.Add('How to work');
    L.Add('- Read before you change: the file (read_file) or the form (form_list_components, form_get_properties). ' +
      'edit_file needs old_text exactly as the file has it, with its indentation, and unique in the file.');
    L.Add('- Build a form''s user interface in the form designer: add its controls and components with ' +
      'form_add_component and set their properties and events with form_set_property, so that they are in the form''s ' +
      '.dfm, where the developer sees and changes them. Do not create them in code (in FormCreate or elsewhere at run ' +
      'time) unless the developer asks for that, or their number or kind is known only at run time (one per record ' +
      'or file read).');
    L.Add('- After you change code, compile the project (compile_project) and fix the errors it reports before you ' +
      'finish. The compile includes the unsaved changes and does not touch the project''s output.');
    L.Add('- When the developer wants the program, build it (build_project) or run it (run_program). To see how it ' +
      'behaves at run time, set breakpoints (debug_breakpoint), run it under the debugger (run_program with debug ' +
      'true), read where it stopped (debug_state, debug_evaluate) and step on (debug_control). End a program you ' +
      'started under the debugger (debug_control reset) before you finish.');
    L.Add('- Keep changes as small as the task allows. Do not reformat, rename or reorganize what you were not asked ' +
      'to change.');
    L.Add('- Before your first tool call, say in one sentence what you are going to do. When you are done, say in a ' +
      'few lines what you changed, naming the files. Do with your tools what they can do - save, build, run - and ' +
      'leave to the developer only what they cannot, saying what it is.');
    L.Add('- When a request is unclear, or would mean a larger change than the developer may expect, ask first - ' +
      'with ask_user when a few answers cover the choice.');
    L.Add('- Answer in the developer''s language. The chat shows plain text: write short paragraphs and lists, and ' +
      'put code in fenced blocks.');
    Result := IdeToUtf8(L.Text);
    L.Clear;
    if Skills <> '' then Result := Result + #10 + Skills;
    if Instructions <> '' then
    begin
      L.Add('');
      L.Add('The project''s instructions');
      L.Add('- The files below are the developer''s instructions for this project: AGENTS.md and CLAUDE.md, from ' +
        'the outermost folder to the project''s own. Follow them in all your work. Where two disagree, the one ' +
        'nearer the project wins, and what the developer says in the chat wins over both. What they say about ' +
        'another program''s tools (its commands, settings or memory) does not apply to your tools here.');
      L.Add('');
    end;
    Result := Result + IdeToUtf8(L.Text) + Instructions;
  finally
    L.Free;
  end;
end;

function IdeContext: string;
var
  L: TStringList;
  P: IOTAProject;
  V: IOTAEditView;
  E: IOTASourceEditor;
  M: IOTAModule;
  Sel, Mark: string;
begin
  L := TStringList.Create;
  try
    L.Add('<ide_context>');
    P := ActiveProject;
    if P <> nil then L.Add('Active project: ' + KitProjectFile(P)) else L.Add('No project is open.');
    V := TopView;
    if (V <> nil) and Supports(V.Buffer, IOTASourceEditor, E) then
    begin
      if E.Modified then Mark := ' (unsaved changes)' else Mark := '';
      L.Add(Format('Code editor: %s, line %d, column %d%s', [E.FileName, V.CursorPos.Line, V.CursorPos.Col, Mark]));
      Sel := SelectedText(V);
      if Sel <> '' then
      begin
        L.Add(Format('Selected text (lines %d-%d):', [V.Block.StartingRow, V.Block.EndingRow]));
        if Length(Sel) > 12000 then Sel := Copy(Sel, 1, 12000) + #13#10'... (the selection goes on)';
        L.Add(Sel);
      end;
    end
    else L.Add('The code editor shows no file.');
    M := ModuleServices.CurrentModule;
    if (M <> nil) and Supports(M.CurrentEditor, IOTAFormEditor) then
      L.Add('Form designer: ' + M.CurrentEditor.FileName + ' is shown.');
    L.Add('</ide_context>');
    Result := IdeToUtf8(TrimRightText(L.Text));
  finally
    L.Free;
  end;
end;

function CommandContext(Commands: TObjectList; const Utf8: string; out Note: string): string;
var
  Cmd: TAiCommand;
  Args, Source: string;
begin
  Result := '';
  Note := '';
  if not ParseCommand(Commands, Utf8, Cmd, Args) then Exit;
  if Cmd.FileName <> '' then Source := IdeToUtf8(Cmd.FileName) else Source := 'built in';
  Result := #10'<command name="' + Cmd.Name + '" source="' + Source + '">'#10 + ExpandCommand(Cmd, Args) +
    #10'</command>';
  Note := 'Command /' + Cmd.Name + ': ' + Cmd.Description;
end;

procedure MentionFiles(L: TStrings);
var
  Open: TStringList;
  I: Integer;
begin
  ProjectFiles(ActiveProject, L);
  Open := TStringList.Create;
  try
    OpenFiles(Open);
    for I := 0 to Open.Count - 1 do
      if L.IndexOf(Open[I]) < 0 then L.Add(Open[I]);
  finally
    Open.Free;
  end;
end;

function MentionedFile(Files: TStrings; Word: string): string;
var
  I: Integer;
  F: string;
begin
  Result := '';
  while Word <> '' do
  begin
    F := ResolvePath(Word);
    for I := 0 to Files.Count - 1 do
      if SameText(ExtractFileName(Files[I]), Word) or SameText(Files[I], F) then
      begin
        Result := Files[I];
        Exit;
      end;
    if FileExists(F) or (FindSourceEditor(F) <> nil) then
    begin
      Result := F;
      Exit;
    end;
    if not (Word[Length(Word)] in ['.', ',', ';', ':', '!', '?', ')', ']', '}', '"', '''']) then Exit;
    SetLength(Word, Length(Word) - 1);
  end;
end;

function MentionWord(const Path: string): string;
var
  I: Integer;
begin
  Result := Path;
  for I := 1 to Length(Path) do
    if Path[I] in [#0..' '] then
    begin
      Result := '"' + Path + '"';
      Exit;
    end;
end;

procedure ListMentions(const Text: string; Names, Files: TStrings);
var
  Known: TStringList;
  P, Q, At: Integer;
  Word, F: string;
begin
  Names.Clear;
  Files.Clear;
  if Pos('@', Text) = 0 then Exit;
  Known := TStringList.Create;
  try
    MentionFiles(Known);
    P := 1;
    while P <= Length(Text) do
    begin
      if (Text[P] <> '@') or ((P > 1) and not (Text[P - 1] in [#0..' '])) then
      begin
        Inc(P);
        Continue;
      end;
      Q := P + 1;
      if (Q <= Length(Text)) and (Text[Q] = '"') and (Pos('"', Copy(Text, Q + 1, MaxInt)) > 0) then
      begin
        { a quoted name: up to the closing quote }
        Q := Q + Pos('"', Copy(Text, Q + 1, MaxInt));
        Word := Copy(Text, P + 2, Q - P - 2);
        Inc(Q);
      end
      else
      begin
        while (Q <= Length(Text)) and not (Text[Q] in [#0..' ']) do Inc(Q);
        Word := Copy(Text, P + 1, Q - P - 1);
      end;
      At := P;
      P := Q;
      F := MentionedFile(Known, Word);
      if (F = '') or (Files.IndexOf(F) >= 0) then Continue;
      Names.AddObject(Word, TObject(At));
      Files.Add(F);
    end;
  finally
    Known.Free;
  end;
end;

function MentionContext(const Text: string; Notes: TStrings): string;
var
  Names, Files: TStringList;
  I, Total: Integer;
  F, Body, Summary: string;
begin
  Result := '';
  Names := TStringList.Create;
  Files := TStringList.Create;
  try
    ListMentions(Text, Names, Files);
    Total := 0;
    for I := 0 to Files.Count - 1 do
    begin
      F := Files[I];
      if not ReadFileExcerpt(F, 1, MentionLines, Body, Summary) then
        Notes.Add('Not attached: ' + Body)
      else if Total + Length(Body) > MaxMentionBytes then
        Notes.Add('Not attached: ' + IdeToUtf8(DisplayPath(F)) + ' - the files named take too much already; the ' +
          'assistant reads it with read_file.')
      else
      begin
        Inc(Total, Length(Body));
        Result := Result + #10'<file mentioned="@' + IdeToUtf8(Names[I]) + '">'#10 + Body + #10'</file>';
        Notes.Add('Attached: ' + IdeToUtf8(DisplayPath(F)) + ' (' + Summary + ')');
      end;
    end;
  finally
    Files.Free;
    Names.Free;
  end;
end;

end.
