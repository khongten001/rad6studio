{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

{ D6 Studio's services for its own experts, beside the Open Tools API: code insight, Error Insight, the
  Rename refactoring, the Test Explorer (IKitStudioServices), the code editor shown, for an expert's inline
  completion (IKitStudioEditor), and its Android programs (IKitStudioAndroid). D6 Studio's BorlandIDEServices answers them (Supports(BorlandIDEServices,
  IKitStudioServices, S)); Delphi 6's IDE does not, so an expert that uses them leaves those features out there.
  Both sides include this file in a unit's interface (it needs Classes): D6 Studio's SdOtaStudio, the AI
  harness's AiStudioTools. Each GUID names its interface; a declaration may only grow at its end.
  Main thread only. Strings are IDE strings. A place is a file, a line (1-based) and the name on it - its
  Occurrence-th whole-word occurrence on the line (1: the first). A file that is open is read from its
  editor, unsaved changes included. }

type
  IKitStudioServices = interface
    ['{0307469A-C8BE-46C1-8178-48B6CD5653C7}']
    { the declaration of the name: Location 'file'#9'line'#9'column', Text the declaration as code insight
      shows it; False with Problem }
    function FindDeclaration(const FileName: string; Line: Integer; const Name: string; Occurrence: Integer;
      out Location, Text, Problem: string): Boolean;
    { every place of the name's symbol in the project group, the packages beside it and the open files, as
      lines 'file'#9'line'#9'column'#9'D' (its declaration) or 'R'#9'the line''s text'; Symbol what it is }
    function FindReferences(const FileName: string; Line: Integer; const Name: string; Occurrence: Integer;
      Places: TStrings; out Symbol, Problem: string): Boolean;
    { Error Insight's findings in the file's text now, without a compile: lines
      'error|warning|hint'#9'line'#9'column'#9'message' }
    function Diagnostics(const FileName: string; Problems: TStrings; out Problem: string): Boolean;
    { the name renamed to NewName, planned by D6 Studio's Rename and shown in its Refactorings view, where
      the user applies it or not; Summary what it changes }
    function ProposeRename(const FileName: string; Line: Integer; const Name: string; Occurrence: Integer;
      const NewName: string; out Summary, Problem: string): Boolean;
    { a run of the DUnit tests of the test project ProjectFile ('' the active project, else the group's
      first test project) started in the Test Explorer: all of them, or Test - a class (TTestX) or a test
      (TTestX.TestY), either after its unit's name (Unit.TTestX.TestY); False with Problem when it cannot start }
    function StartTests(const ProjectFile, Test: string; out Problem: string): Boolean;
    { the run StartTests started is over }
    function TestsDone: Boolean;
    { the results of that run, one line for each test it was started for: 'passed|failed|error|not run|missing'#9
      'Unit.TClass.Test'#9'ms'#9'file'#9'line'#9'message' (missing: the test host has no such test); Summary its counts,
      with the Test Explorer's own summary when not all ran }
    procedure TestResults(Results: TStrings; out Summary: string);
  end;

  { the code editor's events, which an expert's inline completion follows (IKitStudioEditor.SetEditorSink): those of
    the editor of the file shown, in the order they come - a change of its text, then the character typed, then the
    caret placed }
  IKitEditorSink = interface
    ['{957D3081-3219-4471-813A-60A78FCB20F2}']
    { the text changed: Inserted text went in or out (not only its styles) }
    procedure EditorChanged(Inserted: Boolean);
    { a character was typed (Enter: a line break) }
    procedure EditorTyped(Enter: Boolean);
    { the caret or the text was placed after a change of either (Changed: the text changed with it) }
    procedure EditorPlaced(Changed: Boolean);
    { a key pressed in the code editor: True when the expert took it - the editor then does nothing with it, nor with
      its character }
    function EditorKey(Key: Word; Shift: TShiftState): Boolean;
    { a suggestion asked for at the caret now (Alt+\) }
    procedure EditorTrigger;
    { Text shown at the caret as a whole answer would be (D6 Studio's test channel) }
    procedure EditorAnswer(const Text: string);
  end;

  { the code editor of the file shown, for an expert's inline completion: an interface of its own, so that a D6 Studio
    of before it answers IKitStudioServices without it and an expert finds out through Supports. Lines are 1-based, a
    character's index in its line's IDE string 0-based; the caret is the editor's one caret }
  IKitStudioEditor = interface
    ['{A878D294-BB2C-4BD8-BA7C-C0BDA1EB4DC6}']
    { the expert that follows the editor's events (nil: none): one at a time, the last one set; an expert sets nil
      before it is unloaded }
    procedure SetEditorSink(const Sink: IKitEditorSink);
    { the code editor shown, when it may be completed inline now - Editor Options' switch on, a Pascal file's code
      shown and editable, no completion list, peek or incremental search -: its file; False none }
    function EditorFile(out FileName: string): Boolean;
    { the caret's line and character; text is selected (or there are carets more than one) }
    procedure EditorCaret(out Line, Ch: Integer);
    function EditorSelected: Boolean;
    { the text's lines, and line Line without its line break ('' past the end) }
    function EditorLineCount: Integer;
    function EditorLine(Line: Integer): string;
    { Text put in at the caret, the caret after it, one undo step }
    procedure EditorInsert(const Text: string);
    { Text shown as ghost text at the caret - its first line inside the caret's line, the others under it ('' none) }
    procedure EditorShowGhost(const Text: string);
    { where Smart indent puts a new line after line Line, and the last word of its code in lower case, or its last
      character when that is no word's ('' none) }
    function EditorNewLineIndent(Line: Integer; out LastWord: string): Integer;
    { the editor's tab width and line break }
    function EditorTabWidth: Integer;
    function EditorEol: string;
    { what the IDE knows of the caret besides lines First .. Last around it - the unit's interface section, code
      insight's declarations of the names near the caret, the most similar lines of the other open files -, Pascal
      text with comments that say where each part comes from ('' none) }
    function EditorContext(First, Last: Integer): string;
  end;

  { D6 Studio's Android programs, an interface of its own as IKitStudioEditor is. An Android project (Project | Options |
    Application's platform) is compiled by D6 Studio's own compiler into a package (.apk) - Delphi 6 Pascal without
    pointers, on the runtime units of AndroidRuntime -, and its Run installs it on the device adb reaches and starts it }
  IKitStudioAndroid = interface
    ['{1946C449-9DE5-460B-94DA-53292D3F9A0F}']
    { the project ProjectFile - the group's or one beside it, '' the active one - is an Android program: Package the file
      its build writes }
    function AndroidProject(const ProjectFile: string; out Package: string): Boolean;
    { that project compiled as a check, from the files as the IDE holds them - unsaved changes included -, into a
      package of a scratch folder (the project's own is not written; no build events): Messages its lines
      'error|fatal'#9'file'#9'line'#9'column'#9'text', Summary its result; False when it failed or is no Android program }
    function CheckAndroid(const ProjectFile: string; Messages: TStrings; out Summary: string): Boolean;
    { the active project run on the device as Run runs it - built, installed and started, with Debug under the IDE's
      debugger -: the compile's and adb's lines into Lines; False when a step failed }
    function RunAndroid(Debug: Boolean; Lines: TStrings): Boolean;
    { the folder of the runtime's units every Android program is compiled with: System, SysUtils, Classes, Forms and
      the VCL's other names on Android's views ('' not installed) }
    function AndroidRuntime: string;
    { the developers' guide to Android programs, ANDROID.md beside the IDE ('' not installed) }
    function AndroidGuide: string;
    { the log of the device a Run goes to, as adb's logcat has it now: its last MaxLines lines, with ProgramOnly only the
      active project's process'; False with the reason in Error when there is no adb, device or running program }
    function AndroidLog(Lines: TStrings; MaxLines: Integer; ProgramOnly: Boolean; out Error: string): Boolean;
  end;