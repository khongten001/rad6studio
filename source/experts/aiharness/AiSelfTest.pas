{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit AiSelfTest;

{ The harness's self-test in the IDE: with AIHARNESS_SELFTEST_LOG set,
  Tools | AI Harness Self-Test opens the scratch project of AIHARNESS_SELFTEST_DIR (Project1.dpr
  with Unit1 and its form) and runs every tool on it through the Open Tools API, the changes
  previewed and executed as an approved call would be - the project's build, its program run on its own
  and under the debugger, new units and a new project among them; then a whole turn of the agent loop
  with a scripted backend (no network): a tool call, its result, the answer; at the end the links to files in a chat
  opened in the assistant's window, one clicked. Each check writes
  PASS or FAIL to the log, the last line is DONE. It starts from a timer, so that the menu
  command returns at once. A tool that raises is reported with the exception's class, message
  and code address (module and offset: the package's map, built with -Map, names the routine),
  and the test goes on. With AIHARNESS_SELFTEST_DIALOGS set it then opens the assistant's window
  and shows the dialogs - a change to approve, Settings - in turn (TKitSelfTest: the test that
  starts it takes the pictures and closes the dialogs). }

interface

{$I ..\kit\KitCompiler.inc}

procedure StartSelfTest;
procedure StopSelfTest;

implementation

uses
  Windows, Messages, SysUtils, Classes, Controls, Forms, ExtCtrls, StdCtrls, ActnList, ToolsAPI, AiJson, AiText, AiCore, AiAgent, AiClaude,
  AiOpenAI, AiIde, AiHost, AiPrompt, AiApproveDlg, AiSettingsDlg, AiChatWin, AiChats, AiRegex, AiChangesDlg, Menus,
  Contnrs, ComCtrls, CommCtrl, AiCommands, AiProcess, AiStudioTools, AiImages, AiUI, AiBlocks, AiAgents, AiCompletion, AiCodeTools,
  AiRules, AiCommandTools, AiHistory, Graphics, AiInline, AiInlineEngine, AiEditorBridges{$IFDEF UNICODE}, ToolsAPI.Editor{$ENDIF};

type
  TSelfTest = class(TKitSelfTest)
  private
    FTools: TAiToolList;
    FText: string;       // the last tool's result
    { a check whose detail, when it fails, is the last tool's result }
    procedure Check(Cond: Boolean; const Name: string);
    procedure CheckD(Cond: Boolean; const Name, Detail: string);
    { a tool call as the session makes it, the change approved; its result in FText }
    function Tool(const Name, InputJson: string): Boolean;
    { the last tool's result holds Sub }
    function Has(const Sub: string): Boolean;
    procedure TestTools;
    procedure TestBuildAndDebug;
    procedure TestProjectTools;
    procedure CheckRequest(const Body, Backend, ToolType, SchemaMember, HistoryMember: string);
    procedure TestSession;
    procedure TestCore;
    procedure TestChanges;
    procedure TestApproveButtons;
    procedure TestCap;
    procedure TestEntryPoints;
    procedure TestFormChanges;
    procedure TestGitTools;
    procedure TestCommandTool;
    procedure TestServerBlocks;
    procedure TestHooks;
    procedure TestRemember;
    procedure TestOwnTools;
    procedure TestSendWhileBusy;
    procedure TestComposerHistory;
    procedure TestChips;
    procedure TestFind;
    procedure TestHelp;
    procedure TestStudioTools;
    procedure TestAndroidTools;
    procedure TestIdeCommands;
    procedure TestTranscriptLinks;
    procedure TestTranscriptBlocks;
    procedure TestTranscriptTurn;
    procedure TestInlineApproval;
    procedure TestComposer;
    procedure TestAgents;
    procedure TestLiveAgents;
    procedure TestAsk;
    procedure TestInline;
    procedure TestHostInline;
    procedure ProbeRealInline;
    function ColumnsAsCaret(Line, Len: Integer; out Detail: string): Boolean;
    { a tool called as Tool does, the call that undoes it in UndoTool / UndoInput ('' none) }
    function UndoableTool(const Name, InputJson: string; out UndoTool, UndoInput: string): Boolean;
    { the undoing call made, as Changes makes it }
    function RunUndo(const UndoTool, UndoInput: string): Boolean;
  protected
    procedure Run; override;
    procedure PrepareForPictures; override;
    procedure ShowViews; override;
    procedure ShowDialogs; override;
  public
    destructor Destroy; override;
  end;

  TDirectContext = class(TAiDirectContext)
  public
    function Cancelled: Boolean; override;
  end;

  { keeps the undoing call a tool gives }
  TUndoContext = class(TDirectContext)
  public
    UndoTool, UndoInput: string;
    procedure AddUndo(const ToolName: string; Input: TJson); override;
  end;

  { the script: 0 reads Unit1.pas, 1 edits it, 2 calls self_test_big, 3 adds Button1Click to it (the front page's
    picture of a change asked about), 4 runs two sub-agents (run_agents), 5 one sub-agent, 6 asks the user (ask_user),
    7 runs a command (run_command); then the answer ends }
  TScriptBackend = class(TAiBackend)
  public
    Calls: Integer;
    Mode: Integer;
    ChildMode: Integer;       // the script of the sub-agents it makes (NewOfKind)
    class function Id: string; override;
    function NewOfKind: TAiBackend; override;
    class function DisplayName: string; override;
    function Send(Conversation: TAiConversation; const System: string; Tools: TAiToolList;
      Events: TAiBackendEvents): TAiMessage; override;
    procedure Cancel; override;
    procedure ResetCancel; override;
  end;

  { allows every change - with Answer, aaAllow by default -, the proposed text replaced by EditTo
    when that is set }
  TYesApprover = class(TAiApprover)
  public
    Asked: Integer;
    Answer: TAiApproval;
    EditTo: string;
    LastKind: TAiApprovalKind;
    function Approve(Tool: TAiTool; Change: TAiChangePreview; Kind: TAiApprovalKind;
      out Reason: string): TAiApproval; override;
  end;

  { a tool whose result is far larger than a round's share of the context window }
  TBigTool = class(TAiTool)
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    function RunsInMainThread: Boolean; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

var
  Test: TSelfTest;

procedure StartSelfTest;
begin
  if Test <> nil then Exit;
  Test := TSelfTest.Create('AIHARNESS_SELFTEST');
end;

procedure StopSelfTest;
begin
  FreeAndNil(Test);
end;

{ ---------------------------------------------------------------- helpers }

{ asked while a tool waits (dcc32, the debugger): the IDE goes on meanwhile, as it does while the worker
  thread waits }
function TDirectContext.Cancelled: Boolean;
begin
  Application.ProcessMessages;
  Result := False;
end;

class function TScriptBackend.Id: string;
begin
  Result := 'SelfTest';
end;

function TScriptBackend.NewOfKind: TAiBackend;
begin
  Result := TScriptBackend.Create(nil);
  TScriptBackend(Result).Mode := ChildMode;
end;

class function TScriptBackend.DisplayName: string;
begin
  Result := 'Self-test script';
end;

function TScriptBackend.Send(Conversation: TAiConversation; const System: string; Tools: TAiToolList;
  Events: TAiBackendEvents): TAiMessage;
var
  B: TAiBlock;
begin
  Inc(Calls);
  Result := TAiMessage.Create(arAssistant);
  Result.Usage.InputTokens := 100;
  Result.Usage.OutputTokens := 10;
  if (Calls = 1) and (Mode = 1) then
  begin
    B := TAiBlock.Create(abToolCall);
    B.Id := 'call_edit';
    B.Name := 'edit_file';
    B.InputText := '{"path":"Unit1.pas","old_text":"// AI harness self-test","new_text":' +
      '"// AI harness self-test (by the assistant)"}';
    B.Input := TJson.Parse(B.InputText);
    Result.Add(B);
    Result.StopReason := asToolUse;
  end
  else if (Calls = 1) and (Mode = 3) then
  begin
    B := TAiBlock.Create(abToolCall);
    B.Id := 'call_show';
    B.Name := 'edit_file';
    B.InputText := '{"path":"Unit1.pas","old_text":"{$R *.dfm}","new_text":"{$R *.dfm}\n\nprocedure TForm1.Button1Click(' +
      'Sender: TObject);\nbegin\n  Inc(FCount);\n  Caption := Format(''Clicked %d times'', [FCount]);\nend;"}';
    B.Input := TJson.Parse(B.InputText);
    Result.Add(B);
    Result.StopReason := asToolUse;
  end
  else if (Calls = 1) and (Mode in [4, 5]) then
  begin
    B := TAiBlock.Create(abToolCall);
    B.Id := 'call_agents';
    B.Name := 'run_agents';
    if Mode = 4 then
      B.InputText := '{"agents":[{"description":"Read the unit","prompt":"Read Unit1.pas."},' +
        '{"description":"Read it too","prompt":"Read Unit1.pas as well."}]}'
    else
      B.InputText := '{"agents":[{"description":"Mark the unit","prompt":"Mark Unit1.pas as the assistant''s."}]}';
    B.Input := TJson.Parse(B.InputText);
    Result.Add(B);
    Result.StopReason := asToolUse;
  end
  else if (Calls = 1) and (Mode = 6) then
  begin
    B := TAiBlock.Create(abToolCall);
    B.Id := 'call_ask';
    B.Name := AskToolName;
    B.InputText := '{"question":"Which name should the counter have?","answers":["FCount","FClicks","FTimes"]}';
    B.Input := TJson.Parse(B.InputText);
    Result.Add(B);
    Result.StopReason := asToolUse;
  end
  else if (Calls = 1) and (Mode = 7) then
  begin
    B := TAiBlock.Create(abToolCall);
    B.Id := 'call_command';
    B.Name := 'run_command';
    B.InputText := '{"command":"echo scripted command"}';
    B.Input := TJson.Parse(B.InputText);
    Result.Add(B);
    Result.StopReason := asToolUse;
  end
  else if (Calls = 1) and (Mode = 2) then
  begin
    B := TAiBlock.Create(abToolCall);
    B.Id := 'call_big';
    B.Name := 'self_test_big';
    B.InputText := '{}';
    B.Input := TJson.Parse(B.InputText);
    Result.Add(B);
    Result.StopReason := asToolUse;
  end
  else if Calls = 1 then
  begin
    Result.AddText('I will read the unit.');
    if Events <> nil then
    begin
      Events.BlockStarted(0, abText, '');
      Events.Delta(0, abText, 'I will read the unit.');
    end;
    B := TAiBlock.Create(abToolCall);
    B.Id := 'call_1';
    B.Name := 'read_file';
    B.InputText := '{"path":"Unit1.pas","limit":5}';
    B.Input := TJson.Parse(B.InputText);
    Result.Add(B);
    Result.StopReason := asToolUse;
  end
  else
  begin
    Result.AddText('The unit declares TForm1.');
    Result.StopReason := asEndTurn;
  end;
end;

procedure TScriptBackend.Cancel;
begin
end;

procedure TScriptBackend.ResetCancel;
begin
end;

{ a session of the scripted backend in its Mode (the session owns it), with the harness's tools }
function ScriptSession(Mode: Integer): TAiSession;
var
  B: TScriptBackend;
begin
  B := TScriptBackend.Create(nil);
  B.Mode := Mode;
  Result := TAiSession.Create(B, NewTools, SystemPrompt(IdeName));
end;

function TYesApprover.Approve(Tool: TAiTool; Change: TAiChangePreview; Kind: TAiApprovalKind;
  out Reason: string): TAiApproval;
begin
  Inc(Asked);
  Reason := '';
  LastKind := Kind;
  Result := Answer;
  if (EditTo <> '') and (Change.EditName <> '') then
  begin
    Change.Edited := True;
    Change.EditText := EditTo;
  end;
end;

function TBigTool.Name: string;
begin
  Result := 'self_test_big';
end;

function TBigTool.Description: string;
begin
  Result := 'A result of 5 MB.';
end;

procedure TBigTool.DefineInput(Schema: TJson);
begin
end;

function TBigTool.RunsInMainThread: Boolean;
begin
  Result := False;
end;

procedure TBigTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  Line, S: string;
  I: Integer;
begin
  Line := StringOfChar('x', 99) + #10;
  SetLength(S, Length(Line) * 50000);
  for I := 0 to 49999 do Move(Line[1], S[I * Length(Line) + 1], Length(Line) * SizeOf(Char));
  Res.Ok(S, 'big');
end;

{ ---------------------------------------------------------------- TSelfTest }

destructor TSelfTest.Destroy;
begin
  FTools.Free;
  inherited;
end;

procedure TSelfTest.CheckD(Cond: Boolean; const Name, Detail: string);
begin
  inherited Check(Cond, Name, Detail);
end;

procedure TSelfTest.Check(Cond: Boolean; const Name: string);
begin
  inherited Check(Cond, Name, FText);
end;

function TSelfTest.Has(const Sub: string): Boolean;
begin
  Result := Pos(Sub, FText) > 0;
end;

function TSelfTest.Tool(const Name, InputJson: string): Boolean;
var
  T: TAiTool;
  Input, Schema: TJson;
  Res: TAiToolResult;
  Change: TAiChangePreview;
  Ctx: TDirectContext;
  Problem: string;
begin
  Result := False;
  FText := '';
  T := FTools.Find(Name);
  if T = nil then
  begin
    FText := 'no tool ' + Name;
    Exit;
  end;
  Input := nil;
  Res := TAiToolResult.Create;
  Change := TAiChangePreview.Create;
  Ctx := TDirectContext.Create;
  try
    try
      Input := TJson.Parse(InputJson);
      Schema := T.Schema;
      try
        Problem := ValidateInput(Schema.Obj('input_schema'), Input);
      finally
        Schema.Free;
      end;
      if Problem <> '' then
      begin
        FText := 'invalid input: ' + Problem;
        Exit;
      end;
      if T.AsksFirst(Input) and not T.Preview(Input, Change, Res) then
      begin
        FText := 'preview: ' + Utf8ToIde(Res.Text);
        Exit;
      end;
      T.Execute(Ctx, Input, Res);
      FText := Utf8ToIde(Res.Text);
      Result := not Res.IsError;
    except
      on E: Exception do
      begin
        FText := 'EXCEPTION ' + E.ClassName + ': ' + E.Message + ' at ' + KitAddrInfo(ExceptAddr);
        Result := False;
      end;
    end;
  finally
    Ctx.Free;
    Change.Free;
    Res.Free;
    Input.Free;
  end;
end;

{ C written to F as a chat of the title Title: no checkpoints, no project, provider or model }
procedure WriteTestChat(const F, Title: string; C: TAiConversation);
var
  P: TAiCheckpoints;
  H: TAiChatHeader;
begin
  P := TAiCheckpoints.Create;
  try
    H.Title := Title;
    H.TitleBy := tbMessage;
    H.Project := '';
    H.Provider := '';
    H.Model := '';
    H.Created := Now;
    H.AskMode := False;
    WriteChat(F, H, C, P, Now);
  finally
    P.Free;
  end;
end;

{ a call of the tool Name with the JSON Input (its id Id) at the end of C's last message: the sample chats' }
procedure AddSampleCall(C: TAiConversation; const Id, Name, Input: string);
var
  B: TAiBlock;
begin
  B := TAiBlock.Create(abToolCall);
  B.Id := Id;
  B.Name := Name;
  B.InputText := Input;
  B.Input := TJson.Parse(Input);
  C.Last.Add(B);
end;

{ A chat that shows every kind of block of the transcript, written to F: the user's message, the reasoning, a row of
  calls that read, a change with its lines, the answer's Markdown with a code block }
procedure WriteSampleChat(const F: string);
var
  C: TAiConversation;
  B: TAiBlock;

begin
  C := TAiConversation.Create;
  try
    C.Add(TAiMessage.Create(arUser));
    C.Last.AddText('Give the form a caption, and tell me what you changed.');
    C.Add(TAiMessage.Create(arAssistant));
    B := TAiBlock.Create(abReasoning);
    B.Text := 'The form is made in Unit1. I read it first and look for a caption that is set already.';
    C.Last.Add(B);
    AddSampleCall(C, 'p0', 'update_todos', '{"todos":[{"content":"Read Unit1","status":"completed"},' +
      '{"content":"Set the caption in FormCreate","status":"in_progress"},{"content":"Compile the project",' +
      '"status":"pending"}]}');
    AddSampleCall(C, 'p1', 'read_file', '{"path":"Unit1.pas"}');
    AddSampleCall(C, 'p2', 'search_code', '{"query":"Caption"}');
    C.Add(TAiMessage.Create(arUser));
    C.Last.AddToolResult('p0', 'The task list has 3 tasks, 1 done.', False).Summary := '1 of 3 done';
    C.Last.AddToolResult('p1', 'unit Unit1;', False).Summary := 'lines 1-30 of 30';
    C.Last.AddToolResult('p2', 'Unit1.dfm(5):   Caption = ''Form1''', False).Summary := '1 match';
    C.Add(TAiMessage.Create(arAssistant));
    AddSampleCall(C, 'p3', 'edit_file',
      '{"path":"Unit1.pas","old_text":"begin\nend;","new_text":"begin\n  Caption := ''Hello'';\nend;"}');
    C.Add(TAiMessage.Create(arUser));
    B := C.Last.AddToolResult('p3', 'Edited.', False);
    B.Summary := 'edited lines 27-29';
    B.Diff := 'Unit1.pas'#9'Edit Unit1.pas, lines 27-29'#10' procedure TForm1.FormCreate(Sender: TObject);'#10' begin'#10 +
      '-  { nothing yet }'#10'+  Caption := ''Hello'';'#10' end;'#10;
    C.Add(TAiMessage.Create(arAssistant));
    C.Last.AddText('## Done'#10'The form now sets its **caption** when it is made:'#10 +
      '- `FormCreate` in Unit1.pas(28) sets it'#10'- nothing else changed'#10'```pascal'#10'Caption := ''Hello'';'#10 +
      '```'#10'Compile the project to see it.');
    WriteTestChat(F, 'Sample', C);
  finally
    C.Free;
  end;
end;

{ The chat of the front page's pictures, written to F: a click counter asked for, the reasoning, the task list, the
  calls that read; with Done the change made and the answer with its code block too (without: the chat before the
  change is asked about) }
procedure WriteShowcaseChat(const F: string; Done: Boolean);
const
  Handler = 'procedure TForm1.Button1Click(Sender: TObject);'#10'begin'#10'  Inc(FCount);'#10 +
    '  Caption := Format(''Clicked %d times'', [FCount]);'#10'end;';
var
  C: TAiConversation;
  B: TAiBlock;

begin
  C := TAiConversation.Create;
  try
    C.Add(TAiMessage.Create(arUser));
    C.Last.AddText('Make Button1 count its clicks and show the count in the form''s caption.');
    C.Add(TAiMessage.Create(arAssistant));
    B := TAiBlock.Create(abReasoning);
    B.Text := 'Unit1 has TForm1 with Button1 and no click handler yet. A counter field and a handler that writes ' +
      'the caption do it; then a compile shows that it builds.';
    C.Last.Add(B);
    if Done then
      AddSampleCall(C, 's0', 'update_todos', '{"todos":[{"content":"Read Unit1 and its form","status":"completed"},' +
        '{"content":"Add the click handler","status":"completed"},' +
        '{"content":"Compile the project","status":"in_progress"}]}')
    else
      AddSampleCall(C, 's0', 'update_todos', '{"todos":[{"content":"Read Unit1 and its form","status":"completed"},' +
        '{"content":"Add the click handler","status":"in_progress"},' +
        '{"content":"Compile the project","status":"pending"}]}');
    AddSampleCall(C, 's1', 'read_file', '{"path":"Unit1.pas"}');
    AddSampleCall(C, 's2', 'read_file', '{"path":"Unit1.dfm"}');
    AddSampleCall(C, 's3', 'search_code', '{"query":"Button1"}');
    C.Add(TAiMessage.Create(arUser));
    C.Last.AddToolResult('s0', 'The task list has 3 tasks.', False).Summary := '1 of 3 done';
    C.Last.AddToolResult('s1', 'unit Unit1;', False).Summary := 'lines 1-24 of 24';
    C.Last.AddToolResult('s2', 'object Form1: TForm1', False).Summary := 'lines 1-18 of 18';
    C.Last.AddToolResult('s3', 'Unit1.pas(8):     Button1: TButton;', False).Summary := '2 matches';
    if Done then
    begin
      C.Add(TAiMessage.Create(arAssistant));
      AddSampleCall(C, 's4', 'edit_file', '{"path":"Unit1.pas","old_text":"{$R *.dfm}","new_text":"x"}');
      C.Add(TAiMessage.Create(arUser));
      B := C.Last.AddToolResult('s4', 'Edited.', False);
      B.Summary := 'edited lines 20-26';
      B.Diff := 'Unit1.pas'#9'Edit Unit1.pas, lines 20-26'#10' implementation'#10' '#10' {$R *.dfm}'#10'+'#10 +
        '+procedure TForm1.Button1Click(Sender: TObject);'#10'+begin'#10'+  Inc(FCount);'#10 +
        '+  Caption := Format(''Clicked %d times'', [FCount]);'#10'+end;'#10' '#10' end.'#10;
      C.Add(TAiMessage.Create(arAssistant));
      C.Last.AddText('## Done'#10'Button1 now counts its clicks:'#10'- `FCount` keeps the count'#10 +
        '- `Button1Click` in Unit1.pas(22) writes it into the caption'#10'```pascal'#10 + Handler + #10'```'#10 +
        'Compile and click the button to see it.');
    end;
    WriteTestChat(F, 'Click counter', C);
  finally
    C.Free;
  end;
end;

{ what a test of the transcript reports of Row: its glyph, whether it is open, its body's paragraphs, its line; else
  the blocks' kinds }
function RowDetail(V: TAiBlockView; Row: TAiViewBlock): string;
var
  I: Integer;
begin
  if Row <> nil then
  begin
    Result := Format('glyph %d open %d paras %d: ', [Ord(Row.Glyph), Ord(Row.Expanded), Row.Body.ParaCount]) +
      WideToUtf8(Row.Header.Text);
    Exit;
  end;
  Result := 'blocks:';
  for I := 0 to V.BlockCount - 1 do Result := Result + ' ' + V.Blocks[I].Data;
end;

{ the block that Data names among B and its children, B first, then each child's (nil: none) }
function FindIn(B: TAiViewBlock; const Data: string): TAiViewBlock;
var
  I: Integer;
begin
  Result := B;
  if B.Data = Data then Exit;
  for I := 0 to B.ChildCount - 1 do
  begin
    Result := FindIn(B.Children[I], Data);
    if Result <> nil then Exit;
  end;
  Result := nil;
end;

{ the transcript's block that Data names (the first, a block before its children; nil: none) }
function FindBlock(V: TAiBlockView; const Data: string): TAiViewBlock;
var
  I: Integer;
begin
  for I := 0 to V.BlockCount - 1 do
  begin
    Result := FindIn(V.Blocks[I], Data);
    if Result <> nil then Exit;
  end;
  Result := nil;
end;

function Contains(const S, Sub: string): Boolean;
begin
  Result := Pos(Sub, S) > 0;
end;

{ a click of the left button at Pt of Control, as the mouse makes it }
procedure ClickAt(Control: TWinControl; Pt: TPoint);
begin
  Control.Perform(WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(Pt.X, Pt.Y));
  Control.Perform(WM_LBUTTONUP, 0, MakeLParam(Pt.X, Pt.Y));
end;

{ button Index of B clicked (ClickAt) at its middle, the view at its end first; Pt: where (-1, -1: B not shown) }
function ClickBlockButton(V: TAiBlockView; B: TAiViewBlock; Index: Integer; out Pt: TPoint): Boolean;
var
  R, BR: TRect;
begin
  Pt := Point(-1, -1);
  V.ScrollToEnd;
  Result := V.BlockRect(B, R);
  if not Result then Exit;
  BR := B.ButtonRect(Index);
  Pt := Point(R.Left + (BR.Left + BR.Right) div 2, R.Top + (BR.Top + BR.Bottom) div 2);
  ClickAt(V, Pt);
end;

{ E's text as it was (Before), when a test changed it }
procedure RestoreText(E: IOTASourceEditor; const Before: string);
var
  After: string;
begin
  if E = nil then Exit;
  After := EditorText(E);
  if After <> Before then ReplaceText(E, 0, Length(After), Before);
end;

{ the assistant's window shown, a new chat in it }
function NewChat: TAiChatWindow;
begin
  ShowChatWindow;
  AiChatWindow.aNewChat.Execute;
  Result := AiChatWindow;
end;

procedure TSelfTest.Run;
var
  Dpr: string;
begin
  Say('START ' + IdeName);
  { the projects the tools open and close leave the assistant's window as the checks expect it }
  ChatFollowsProjects := False;
  Dpr := FDir + 'Project1.dpr';
  CheckD(FileExists(Dpr), 'scratch project', Dpr);
  if not FileExists(Dpr) then Exit;
  (BorlandIDEServices as IOTAActionServices).OpenProject(Dpr, True);
  CheckD((ActiveProject <> nil) and SameText(KitProjectFile(ActiveProject), Dpr), 'project open', Dpr);
  if ActiveProject = nil then Exit;
  FTools := NewTools;
  { Delphi 6's IDE says so of a project saved with $R *.res before its .res is there, and writes it;
    and its Project Manager's Remove asks once more }
  Expect('Cannot find resource file: ', mrOk);
  Expect('Confirm: Remove ', mrYes);
  { RAD Studio asks whether to give a project of Delphi 6's (no framework) the VCL when one of its units uses it }
  Expect('references the "Visual Component Library" framework', mrYes);
  Dpr := LowerCase(ExtractFilePath(ExcludeTrailingPathDelimiter(DelphiBinFolder)) + 'Lib');
  CheckD(Pos(Dpr, LowerCase(IdeLibraryPath)) > 0, 'the IDE''s library path holds Delphi''s Lib',
    Dpr + ' not in ' + IdeLibraryPath);
  Dpr := FDir + 'Project1.dpr';
  TestTools;
  TestBuildAndDebug;
  TestProjectTools;
  TestSession;
  TestCore;
  TestApproveButtons;
  TestChanges;
  TestTranscriptTurn;
  TestInlineApproval;
  TestAgents;
  TestAsk;
  if GetEnvironmentVariable('AIHARNESS_SELFTEST_LIVE') <> '' then TestLiveAgents;
  TestComposer;
  TestCap;
  TestEntryPoints;
  TestFormChanges;
  TestGitTools;
  TestCommandTool;
  TestHooks;
  TestRemember;
  TestOwnTools;
  TestSendWhileBusy;
  TestComposerHistory;
  TestChips;
  TestFind;
  TestHelp;
  TestServerBlocks;
  TestInline;
  TestStudioTools;
  TestAndroidTools;
  TestTranscriptLinks;
  TestTranscriptBlocks;
  TestIdeCommands;
  { RAD Studio: the assistant's window opened where it had no place for it, then its theme switched and back }
  ShowChatWindow;
  CheckNewViewPlaces([AiChatWindow]);
  CheckThemeSwitch([AiChatWindow]);
  ChatFollowsProjects := True;
end;

{ The transcript's links to files, in a chat opened in the assistant's window (written beside the scratch project,
  not listed among the user's chats): a tool call's file at its line, the places its result lists - each once, a file
  that is not there left out -, a file the answer names - one that is not there no link; then a click on the answer's
  link, as the mouse makes it, shows the file at its line }
procedure TSelfTest.TestTranscriptLinks;
var
  C: TAiConversation;
  B: TAiBlock;
  F, Unit1, Lines, Detail: string;
  V: TAiBlockView;
  I: Integer;
  Pt: TPoint;
  View: IOTAEditView;
  Parts: TStringList;
  Ok: Boolean;
begin
  Unit1 := FDir + 'Unit1.pas';
  F := FDir + 'links-chat.json';
  C := TAiConversation.Create;
  try
    C.Add(TAiMessage.Create(arUser));
    C.Last.AddText('Where is the form made?');
    C.Add(TAiMessage.Create(arAssistant));
    C.Last.AddText('Reading the unit.');
    B := TAiBlock.Create(abToolCall);
    B.Id := 'l1';
    B.Name := 'read_file';
    B.InputText := '{"path":"Unit1.pas","offset":2}';
    B.Input := TJson.Parse(B.InputText);
    C.Last.Add(B);
    C.Add(TAiMessage.Create(arUser));
    C.Last.AddToolResult('l1', 'Unit1.pas(1): unit Unit1;'#10'Unit1.pas(3): interface'#10'Unit1.pas(1): again'#10 +
      'NoSuch.pas(4): x', False).Summary := '4 lines';
    C.Add(TAiMessage.Create(arAssistant));
    C.Last.AddText('It is in `Unit1.pas(3)`, not in NoSuch.pas.');
    WriteTestChat(F, 'Links', C);
  finally
    C.Free;
  end;
  ShowChatWindow;
  AiChatWindow.OpenChat(F);
  DeleteFile(F);
  V := AiChatWindow.Transcript;
  { each link's file and line: Unit1.pas at 2 (the call), 1 and 3 (the result), 3 (the answer) }
  Lines := '';
  Detail := '';
  Ok := V.LinkCount = 4;
  Parts := TStringList.Create;
  try
    for I := 0 to V.LinkCount - 1 do
    begin
      AiSplitFields(V.LinkTarget(I), #9, Parts);
      Detail := Detail + V.LinkTarget(I) + ' | ';
      if (Parts.Count <> 3) or not SameText(Parts[0], Unit1) then Ok := False
      else Lines := Lines + Parts[1] + ' ';
    end;
  finally
    Parts.Free;
  end;
  CheckD(Ok and (Lines = '2 1 3 3 '), 'transcript: the links to files', Detail);
  if V.LinkCount = 0 then Exit;
  { a click on the answer's link, as the mouse makes it }
  I := V.LinkCount - 1;
  Pt := Point(0, 0);
  CheckD(V.LinkPoint(I, Pt), 'transcript: the answer''s link is shown', Detail);
  ClickAt(V, Pt);
  View := TopView;
  CheckD((View <> nil) and SameText(View.Buffer.FileName, Unit1) and (View.CursorPos.Line = 3),
    'transcript: a link clicked shows its file at its line',
    Format('(%d,%d) ', [Pt.X, Pt.Y]) + Detail);
end;

{ The transcript's blocks: a new chat's suggestions; a chat opened - the user's card, a row of the calls that read and
  its summary, a change open on its lines, the code block -; Insert at Cursor clicked as the mouse clicks it, the code
  then in the editor at its cursor (the unit's text put back afterwards) }
procedure TSelfTest.TestTranscriptBlocks;
const
  Code = 'Caption := ''Hello'';';
  { the input panel's height as the window makes it: AiChatWin.dfm's 111 less half its message box's 95 }
  InputDesignHeight = 64;
var
  F, Unit1, Before, After, Detail: string;
  V: TAiBlockView;
  B, Tools, Change, CodeBlock: TAiViewBlock;
  Pt: TPoint;
  E: IOTASourceEditor;
  Box: TAiNewTextBox;
  Need, W, H, I: Integer;
  R: TRect;
  Fillers: TList;
begin
  V := NewChat.Transcript;
  B := FindBlock(V, 'welcome');
  { the project's saved chats come first, if it has any }
  CheckD((V.BlockCount = 1) and (B <> nil) and (B.ButtonCount >= 7) and
    (B.ButtonCaption(B.ButtonCount - 7) = 'Explain the selected code'), 'transcript: a new chat shows its suggestions',
    IntToStr(V.BlockCount));
  { the window's height the welcome needs at its first size: the window's own less the transcript's - the input box at
    its designed height, which a saved splitter may have changed -, plus the welcome laid out as wide as the transcript
    is then }
  Need := 0;
  if KitDesignSize(AiChatWindow, W, H) then
    Need := AiChatWindow.Height - V.ClientHeight + (InputDesignHeight - AiChatWindow.InputPanel.Height) +
      V.ContentHeightAt(V.ClientWidth + W - AiChatWindow.Width);
  CheckD((Need > 0) and (Need <= H), 'transcript: a new chat''s welcome whole in the window''s first size',
    Format('needs %d of %d (window %d x %d, first %d x %d, transcript %d x %d)', [Need, H, AiChatWindow.Width,
    AiChatWindow.Height, W, H, V.ClientWidth, V.ClientHeight]));
  Say(Format('NOTE welcome: needs %d of %d (window %d x %d, first %d x %d, transcript %d x %d)', [Need, H,
    AiChatWindow.Width, AiChatWindow.Height, W, H, V.ClientWidth, V.ClientHeight]));
  CheckD((V.LinkCount = 1) and (V.LinkTarget(0) = 'https://github.com/tony2u/rad6studio'),
    'transcript: a new chat links the repository', IntToStr(V.LinkCount));
  F := FDir + 'blocks-chat.json';
  WriteSampleChat(F);
  AiChatWindow.OpenChat(F);
  B := FindBlock(V, 'user');
  Tools := FindBlock(V, 'tools');
  Change := FindBlock(V, 'edit_file');
  CodeBlock := FindBlock(V, 'code');
  Detail := '';
  if Tools <> nil then Detail := WideToUtf8(Tools.Header.Text);
  CheckD((FindBlock(V, 'welcome') = nil) and (B <> nil) and (B.Tag = 0) and (FindBlock(V, 'thinking') <> nil),
    'transcript: a chat opened - the user''s card, the reasoning, no suggestions', IntToStr(V.BlockCount));
  CheckD((Tools <> nil) and (Tools.ChildCount = 3) and (Detail = 'Read 1 file, searched once, ran 1 tool') and
    (Tools.Glyph = kyOk) and not Tools.Expanded, 'transcript: the calls that read in one row, closed', Detail);
  CheckD((Change <> nil) and Change.Expanded and (Change.Body.ParaCount = 5) and (Change.Glyph = kyOk) and
    (Pos('+1', WideToUtf8(Change.Header.Text)) > 0), 'transcript: a change open on its lines and their counts', '');
  CheckD((CodeBlock <> nil) and (WideToUtf8(CodeBlock.Body.Text) = Code) and (CodeBlock.ButtonCount = 2),
    'transcript: the code block and its buttons', '');
  B := nil;
  if AiChatWindow.Todos.BlockCount = 1 then B := AiChatWindow.Todos.Blocks[0];
  CheckD(AiChatWindow.Todos.Visible and AiChatWindow.Todos.TopLine and (B <> nil) and (B.ChildCount = 1) and
    (B.Children[0].ChildCount = 3) and (B.Children[0].Children[1].Glyph = kyRunning) and not B.Children[0].Expanded and
    (Pos('1 of 3 done', WideToUtf8(B.Children[0].Header.Text)) > 0),
    'transcript: the task list above the input box, under a line, closed', '');
  { opened and closed again: it grows and shrinks upwards, above the input box }
  if B <> nil then
  begin
    B.Children[0].Expanded := True;
    B.Children[0].Changed;
    { open: the card as far from the line above it (the view's first pixel) as from the splitter under it }
    CheckD(AiChatWindow.Todos.BlockRect(B, R) and (R.Top - 1 = AiChatWindow.Todos.ClientHeight - R.Bottom) and
      (AiChatWindow.Todos.Top + AiChatWindow.Todos.Height = AiChatWindow.Splitter.Top),
      'transcript: the task list''s card evenly in its room',
      Format('card %d..%d in %d high (%d..%d), the splitter at %d', [R.Top, R.Bottom, AiChatWindow.Todos.ClientHeight,
      AiChatWindow.Todos.Top, AiChatWindow.Todos.Top + AiChatWindow.Todos.Height, AiChatWindow.Splitter.Top]));
    Pt.X := AiChatWindow.Todos.Top + AiChatWindow.Todos.Height;
    Pt.Y := AiChatWindow.Todos.Height;
    B.Children[0].Expanded := False;
    B.Children[0].Changed;
    CheckD((Pt.X <= AiChatWindow.Splitter.Top) and (AiChatWindow.Todos.Top + AiChatWindow.Todos.Height <=
      AiChatWindow.Splitter.Top) and (Pt.Y > AiChatWindow.Todos.Height),
      'transcript: the task list opened and closed, above the input box',
      Format('opened: bottom %d, %d high; closed: bottom %d; the splitter at %d', [Pt.X, Pt.Y,
      AiChatWindow.Todos.Top + AiChatWindow.Todos.Height, AiChatWindow.Splitter.Top]));
  end;
  { text that comes while the reader is at the top: the New lines box over the transcript's foot, in the middle - the
    transcript made longer than the view first, so that its top is not its end }
  Fillers := TList.Create;
  try
    while (V.BlockCount > 0) and (Fillers.Count < 40) do
    begin
      V.ScrollToBlock(V.GetBlock(0));
      if not V.AtEnd then Break;
      B := V.Add(ksPlain);
      B.Body.Add('filler', kfText, ktText);
      Fillers.Add(B);
    end;
    B := V.Add(ksPlain);
    B.Body.Add('more', kfText, ktText);
    Box := V.NewTextBox;
    Pt := Point(-1, -1);
    if Box <> nil then Pt := V.ScreenToClient(Box.ClientToScreen(Point(0, 0)));
    CheckD((Box <> nil) and Box.Visible and (Pt.Y > V.ClientHeight div 2) and (Pt.Y + Box.Height <= V.ClientHeight) and
      (Abs(Pt.X + Box.Width div 2 - V.ClientWidth div 2) <= 2), 'transcript: the New lines box over its foot, centred',
      Format('(%d,%d) in %d x %d, %d block(s) added', [Pt.X, Pt.Y, V.ClientWidth, V.ClientHeight, Fillers.Count]));
    V.Remove(B);
    for I := 0 to Fillers.Count - 1 do V.Remove(TAiViewBlock(Fillers[I]));
  finally
    Fillers.Free;
  end;
  V.ScrollToEnd;
  AiChatWindow.aNewChat.Execute;
  CheckD(not AiChatWindow.Todos.Visible, 'transcript: a new chat has no task list', '');
  AiChatWindow.OpenChat(F);
  DeleteFile(F);
  CodeBlock := FindBlock(V, 'code');
  if CodeBlock = nil then Exit;
  Unit1 := FDir + 'Unit1.pas';
  ShowFileAt(Unit1, 1, 1);
  E := FindSourceEditor(Unit1);
  if E = nil then Exit;
  Before := EditorText(E);
  ClickBlockButton(V, CodeBlock, 1, Pt);
  After := EditorText(E);
  CheckD(Copy(After, 1, Length(Code)) = Code, 'transcript: Insert at Cursor puts the code into the editor',
    Format('(%d,%d) ', [Pt.X, Pt.Y]) + Copy(After, 1, 60));
  RestoreText(E, Before);
end;

{ the assistant's window, whose picture the test takes with the dialogs' }
procedure TSelfTest.PrepareForPictures;
var
  F: string;
  V: TAiBlockView;
  Tools: TAiViewBlock;
begin
  F := FDir + 'pictures-chat.json';
  WriteSampleChat(F);
  ShowChatWindow;
  AiChatWindow.OpenChat(F);
  DeleteFile(F);
  V := AiChatWindow.Transcript;
  Tools := FindBlock(V, 'tools');
  if Tools <> nil then Tools.Expanded := True;
  V.ScrollToEnd;
  { the find bar over it, with matches }
  AiChatWindow.aFind.Execute;
  AiChatWindow.FindEdit.Text := 'unit';
end;

{ the change approval, with a change of the scratch project's unit, and Settings }
procedure TSelfTest.ShowDialogs;
const
  Change0 = 'unit Unit1;'#13#10#13#10'interface'#13#10;
var
  Change: TAiChangePreview;
  Reason: string;
  EditList: Boolean;
  Points: TAiCheckpoints;
  Files: TAiTextAccess;
begin
  Change := TAiChangePreview.Create;
  try
    Change.Title := 'Edit Unit1.pas, lines 27-29';
    Change.FileName := FDir + 'Unit1.pas';
    Change.Before := 'procedure TForm1.FormCreate(Sender: TObject);'#13#10'begin'#13#10'end;';
    Change.After := 'procedure TForm1.FormCreate(Sender: TObject);'#13#10'begin'#13#10 +
      '  Caption := ''Hello'';'#13#10'end;';
    Change.EditName := 'new_text';
    Change.EditText := '  Caption := ''Hello'';';
    if FTools = nil then FTools := NewTools;
    TAiApproveDialog.Execute(FTools.Find('edit_file'), Change, akEdit, Reason);
  finally
    Change.Free;
  end;
  TAiSettingsDialog.Execute(HarnessSettings, EditList);
  { the review of a chat's changes: a file changed in the first message, a form in the second }
  Points := TAiCheckpoints.Create;
  Files := NewTextAccess;
  try
    Points.BeginTurn('Make the form say hello');
    Points.FileBefore(FDir + 'Unit1.pas', True, IdeToUtf8(Change0));
    Points.BeginTurn('And give the button a caption');
    Points.AddOther('form_set_property', 'Set Button1.Caption of Form1', 'form_set_property',
      '{"path":"Unit1.pas","component":"Button1","property":"Caption","value":"Button1"}');
    Points.AddOther('close_project', 'Close the projects');
    TAiChangesDialog.Execute(Points, Files, nil);
  finally
    Files.Free;
    Points.Free;
  end;
end;

procedure TSelfTest.TestTools;
var
  Unit1, Buf, Disk, Expected: string;
  Line: Integer;
  E: IOTASourceEditor;
  B: TAiClaudeBackend;
  O: TAiOpenAIBackend;
  C: TAiConversation;
  Settings: TAiMemorySettings;
  Files: TStringList;
begin
  Unit1 := FDir + 'Unit1.pas';
  { reading }
  Check(Tool('get_ide_state', '{}') and Has('Active project: ' + FDir + 'Project1.dpr'), 'get_ide_state');
  Check(Tool('list_project_files', '{}') and Has('Unit1.pas') and Has('(form Form1)'), 'list_project_files');
  Check(Tool('read_file', '{"path":"Unit1.pas"}') and Has(#9'  TForm1 = class(TForm)') and
    (Has('from disk') or Has('from the editor)')), 'read_file');
  Check(Tool('read_file', '{"path":"Unit1.pas","offset":3,"limit":2}') and Has('lines 3-4 of') and
    Has('more lines: call read_file with offset 5'), 'read_file part');
  Check(not Tool('read_file', '{"path":"NoSuch.pas"}') and Has('There is no file'), 'read_file missing');
  Check(Tool('search_code', '{"text":"TForm1"}') and Has('Unit1.pas(') and Has('Project1.dpr('), 'search_code');
  Check(Tool('search_code', '{"text":"form1","whole_word":true,"case_sensitive":true}') and Has('No match'),
    'search_code whole word, case');
  Check(Tool('search_code', '{"text":"^\\s*TForm\\d+ = class","regex":true}') and Has('Unit1.pas('),
    'search_code regex');
  Check(Tool('search_code', '{"text":"orm\\d","regex":true,"whole_word":true}') and Has('No match'),
    'search_code regex whole word');
  Check(not Tool('search_code', '{"text":"(TForm","regex":true}') and Has('not valid'), 'search_code bad regex');
  Check(Tool('list_folder', '{}') and Has('Unit1.dfm'), 'list_folder');
  Check(Tool('list_folder', '{"mask":"Unit?.p*"}') and Has('Unit1.pas') and not Has('Unit1.dfm') and
    not Has('Project1.dpr'), 'list_folder with wildcards');
  Check(Tool('search_code', '{"text":"TForm1","file_mask":"Proj*.dpr"}') and Has('Project1.dpr(') and
    not Has('Unit1.pas('), 'search_code with wildcards');
  { outside the project: the installed packages, a component's unit and source, a unit by its name, the library }
  Check(Tool('list_packages', '{}') and Has('component(s)'), 'list_packages');
  Check(Tool('find_component', '{"class":"TButton"}') and Has('Unit: ') and Has('StdCtrls') and
    Has('StdCtrls.pas') and Has('Ancestors: ') and Has('TButtonControl ('), 'find_component');
  Check(Tool('find_unit', '{"unit":"Forms"}') and Has('Forms.pas'), 'find_unit');
  Check(not Tool('find_unit', '{"unit":"NoSuchUnitAtAll"}') and Has('No file of the unit'), 'find_unit missing');
  Check(Tool('search_code', '{"text":"TCustomForm = class(","scope":"library","include_delphi":true}') and
    (Pos('forms.pas(', LowerCase(FText)) > 0), 'search_code library');
  Check(Tool('open_file', '{"path":"Unit1.pas","line":9}') and (FindSourceEditor(Unit1) <> nil), 'open_file');
  Check(Tool('update_todos', '{"todos":[{"content":"Read it","status":"completed"},{"content":"Change it",' +
    '"status":"in_progress"}]}') and Has('2 tasks, 1 done') and Has('In progress: Change it'), 'update_todos');
  Check(not Tool('update_todos', '{"todos":[{"content":"Read it","status":"later"}]}'),
    'update_todos: a state it does not know');
  { editing: in the buffer, not on disk }
  Check(Tool('edit_file', '{"path":"Unit1.pas","old_text":"    { Private declarations }","new_text":' +
    '"    { Private declarations }\n    FCount: Integer;"}') and Has('1 occurrence'), 'edit_file');
  E := FindSourceEditor(Unit1);
  Buf := EditorText(E);
  Disk := ReadFileBytes(Unit1);
  CheckD(Contains(Buf, '    { Private declarations }'#13#10'    FCount: Integer;'#13#10), 'edit_file in the buffer, CR LF', Buf);
  CheckD(not Contains(Disk, 'FCount'), 'edit_file not saved', Disk);
  CheckD(E.Modified, 'edit_file marks the buffer modified', '');
  Check(not Tool('edit_file', '{"path":"Unit1.pas","old_text":"end","new_text":"x"}') and Has('times in the file'),
    'edit_file ambiguous');
  Check(not Tool('edit_file', '{"path":"Unit1.pas","old_text":"no such text","new_text":"x"}') and Has('was not found'),
    'edit_file not found');
  Check(Tool('insert_text', '{"path":"Unit1.pas","line":1,"text":"// AI harness self-test\n"}'), 'insert_text');
  Buf := EditorText(E);
  CheckD(Copy(Buf, 1, 25) = '// AI harness self-test'#13#10, 'insert_text at line 1', Copy(Buf, 1, 60));
  { compiling what the editor holds }
  Check(Tool('compile_project', '{}') and Has('successfully') and Has('unsaved changes of 1 file(s) were compiled'),
    'compile_project with unsaved changes');
  Check(Tool('edit_file', '{"path":"Unit1.pas","old_text":"FCount: Integer;","new_text":"FCount: Intger;"}'),
    'edit_file error in');
  Buf := EditorText(E);
  Line := LineOfPos(Buf, Pos('FCount: Intger;', Buf));
  { RAD Studio's compiler gives its message's code first }
  Expected := Format('Unit1.pas(%d): Error: Undeclared identifier: ''Intger''', [Line]);
  {$IFDEF UNICODE}
  Expected := Format('Unit1.pas(%d): Error: E2003 Undeclared identifier: ''Intger''', [Line]);
  {$ENDIF}
  Check(Tool('compile_project', '{}') and Has('failed') and Has(Expected),
    Format('compile_project reports the error at line %d of Unit1.pas', [Line]));
  Check(Tool('edit_file', '{"path":"Unit1.pas","old_text":"FCount: Intger;","new_text":"FCount: Integer;"}'),
    'edit_file error out');
  { forms }
  Check(Tool('form_list_components', '{"path":"Unit1.pas"}') and Has('Button1: TButton'), 'form_list_components');
  Check(Tool('form_get_properties', '{"path":"Unit1.pas","component":"Button1","filter":"Cap"}') and
    Has('Caption: TCaption = Button1'), 'form_get_properties');
  Check(Tool('form_set_property', '{"path":"Unit1.pas","component":"Button1","property":"Caption","value":"Go"}'),
    'form_set_property');
  Check(Tool('form_get_properties', '{"path":"Unit1.pas","component":"Button1","filter":"Caption"}') and Has('= Go'),
    'form_set_property took');
  Check(Tool('form_set_property', '{"path":"Unit1.pas","component":"Button1","property":"Font.Style","value":"[fsBold]"}'),
    'form_set_property nested');
  Check(Tool('form_get_properties', '{"path":"Unit1.pas","component":"Button1","object":"Font","filter":"Style"}') and
    Has('[fsBold]'), 'form_set_property nested took');
  Check(not Tool('form_set_property', '{"path":"Unit1.pas","component":"Button1","property":"DragKind","value":"dkNowhere"}') and
    Has('not a value'), 'form_set_property bad value');
  Check(Tool('form_get_properties', '{"path":"Unit1.pas","component":"Button1"}') and Has('Anchors: TAnchors = [akLeft,akTop]') and
    Has('OnClick: TNotifyEvent = '), 'form_get_properties all');
  Check(Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TLabel","name":"Label9","left":16,"top":60,' +
    '"properties":{"Caption":"Hello"}}') and Has('Added Label9: TLabel'), 'form_add_component');
  Check(Tool('form_list_components', '{"path":"Unit1.pas"}') and Has('Label9: TLabel') and Has('Caption=''Hello'''),
    'form_add_component listed');
  Check(Tool('form_delete_component', '{"path":"Unit1.pas","component":"Label9"}'), 'form_delete_component');
  Check(Tool('form_list_components', '{"path":"Unit1.pas"}') and not Has('Label9'), 'form_delete_component gone');
  Check(Tool('compile_project', '{}') and Has('successfully'), 'compile_project with the changed form');
  { settings: read, a project option set and set back }
  Check(Tool('get_settings', '{}') and Has('Project options of ' + FDir + 'Project1.dpr') and Has('    Defines = ') and
    Has('    LibraryPath = ') and Has('  BlockIndent = ') and Has('Warnings turned off: '), 'get_settings');
  Check(Tool('get_settings', '{"names":["defines","LibraryPath","NoSuchOption"]}') and
    Has('Defines = ') and Has('(project option)') and Has('LibraryPath = ') and Has('(environment option)') and
    Has('NoSuchOption: no such option'), 'get_settings names');
  Check(Tool('get_settings', '{"scope":"project","list_all":true}') and Has('  WarnUnsafeCode = ') and
    not Has('LibraryPath'), 'get_settings list_all');
  Check(Tool('set_project_option', '{"name":"Defines","value":"AITEST;TRACE"}') and Has('is now AITEST;TRACE'),
    'set_project_option text');
  Check(Tool('get_settings', '{"names":["Defines"]}') and Has('Defines = AITEST;TRACE'), 'set_project_option took');
  Check(Tool('set_project_option', '{"name":"RangeChecks","value":"on"}') and Has('is now 1 (it was '),
    'set_project_option switch');
  Check(Tool('set_project_option', '{"name":"IncludeVersionInfo","value":"True"}') and Has('is now True'),
    'set_project_option flag');
  Check(not Tool('set_project_option', '{"name":"RangeChecks","value":"maybe"}') and Has('takes a whole number'),
    'set_project_option bad value');
  Check(not Tool('set_project_option', '{"name":"NoSuchOption","value":"1"}') and Has('There is no project option'),
    'set_project_option unknown');
  Check(not Tool('set_project_option', '{"name":"Keys","value":"x"}') and Has('is a list or a set'),
    'set_project_option list');
  Check(Tool('set_project_option', '{"name":"Defines","value":""}') and Tool('set_project_option',
    '{"name":"RangeChecks","value":"0"}') and Tool('set_project_option', '{"name":"IncludeVersionInfo","value":"False"}'),
    'set_project_option back');
  { a new unit in the project }
  Check(Tool('create_file', '{"path":"Unit2.pas","add_to_project":true,"content":"unit Unit2;\n\ninterface\n\n' +
    'function Twice(X: Integer): Integer;\n\nimplementation\n\nfunction Twice(X: Integer): Integer;\nbegin\n' +
    '  Result := 2 * X;\nend;\n\nend.\n"}') and FileExists(FDir + 'Unit2.pas'), 'create_file');
  Check(not Tool('create_file', '{"path":"Unit2.pas","content":"x"}') and Has('exists already'), 'create_file existing');
  Check(not Tool('create_file', '{"path":"Other.dpr","content":"program Other;\n\nbegin\nend.\n"}') and
    Has('new_project') and not FileExists(FDir + 'Other.dpr'), 'create_file refuses a project file');
  Check(not Tool('create_file', '{"path":"Other.dfm","content":"object Form2: TForm2\nend\n"}') and
    Has('new_module') and not FileExists(FDir + 'Other.dfm'), 'create_file refuses a form file');
  Check(Tool('list_project_files', '{}') and Has('Unit2.pas'), 'create_file added to the project');
  Check(Tool('compile_project', '{}') and Has('successfully'), 'compile_project with the new unit');
  { saving }
  Check(Tool('save_files', '{}') and Has('Unit1.pas'), 'save_files');
  Disk := ReadFileBytes(Unit1);
  CheckD(Contains(Disk, 'FCount: Integer;') and Contains(Disk, '// AI harness self-test'), 'save_files on disk', Disk);
  Disk := ReadFileBytes(FDir + 'Unit1.dfm');
  CheckD(Contains(Disk, 'Go'), 'save_files wrote the form', Disk);
  Check(not Tool('save_files', '{}') and Has('None of these'), 'save_files nothing left');
  { the project's instruction files: found beside the project, in the system prompt, last of all
    (the folders above the scratch project may hold files of their own) }
  WriteFileBytes(FDir + 'AGENTS.md', '# Self-test'#13#10'Name every new unit Sample.'#13#10);
  Files := TStringList.Create;
  try
    Disk := SystemPrompt(IdeName, ProjectInstructions(FDir + 'Project1.dpr', Files));
    CheckD((Files.Count > 0) and SameText(Files[Files.Count - 1], FDir + 'AGENTS.md') and
      Contains(Disk, 'Name every new unit Sample.') and Contains(Disk, 'The project''s instructions'),
      'the project''s AGENTS.md in the system prompt', Files.Text);
  finally
    Files.Free;
    DeleteFile(FDir + 'AGENTS.md');
  end;
  { the tool definitions as the backends send them: Claude's custom tools, OpenAI's function tools
    (the Responses API) }
  Settings := TAiMemorySettings.Create;
  B := TAiClaudeBackend.Create(Settings);
  O := TAiOpenAIBackend.Create(Settings);
  C := TAiConversation.Create;
  try
    C.Add(TAiMessage.Create(arUser));
    C.Last.AddText(IdeContext);
    C.Last.AddText('Hello');
    CheckRequest(B.BuildRequest(C, SystemPrompt(IdeName), FTools), '', '', 'input_schema', 'messages');
    CheckRequest(O.BuildRequest(C, SystemPrompt(IdeName), FTools), ' (OpenAI)', 'function', 'parameters', 'input');
  finally
    C.Free;
    O.Free;
    B.Free;
    Settings.Free;
  end;
end;

{ ---------------------------------------------------------------- dialogs the IDE asks }

type
  { what a timer of its own does every Interval ms - from a loop the test waits in: a message dialog's, a menu's, the
    transcript's question; Enabled False: not before its Timer is switched on }
  TTimedAction = class
  private
    FTimer: TTimer;
  protected
    procedure Tick(Sender: TObject); virtual; abstract;
  public
    constructor Create(Interval: Integer; Enabled: Boolean = True);
    destructor Destroy; override;
    property Timer: TTimer read FTimer;
  end;

  { presses a button of the IDE's next message dialog (its caption, e.g. '&Yes') while a tool waits for it }
  TDialogAnswer = class(TTimedAction)
  private
    FButton: string;
  protected
    procedure Tick(Sender: TObject); override;
  public
    constructor Create(const AButton: string);
  end;

constructor TTimedAction.Create(Interval: Integer; Enabled: Boolean);
begin
  inherited Create;
  FTimer := TTimer.Create(nil);
  FTimer.Enabled := Enabled;
  FTimer.Interval := Interval;
  FTimer.OnTimer := Tick;
end;

destructor TTimedAction.Destroy;
begin
  FTimer.Free;
  inherited;
end;

var
  AnswerButton: string;
  AnswerFound: HWND;

function FindAnswerButton(Wnd: HWND; Param: LPARAM): BOOL; stdcall;
var
  Buf: array[0..63] of Char;
begin
  Result := True;
  if (GetWindowText(Wnd, Buf, Length(Buf)) > 0) and SameText(StrPas(Buf), AnswerButton) and IsWindowVisible(Wnd) then
  begin
    AnswerFound := Wnd;
    Result := False;
  end;
end;

function FindAnswerDialog(Wnd: HWND; Param: LPARAM): BOOL; stdcall;
begin
  Result := True;
  if IsWindowVisible(Wnd) then EnumChildWindows(Wnd, @FindAnswerButton, 0);
  if AnswerFound <> 0 then Result := False;
end;

constructor TDialogAnswer.Create(const AButton: string);
begin
  FButton := AButton;
  inherited Create(200);
end;

procedure TDialogAnswer.Tick(Sender: TObject);
begin
  AnswerButton := FButton;
  AnswerFound := 0;
  EnumThreadWindows(GetCurrentThreadId, @FindAnswerDialog, 0);
  if AnswerFound <> 0 then PostMessage(AnswerFound, BM_CLICK, 0, 0);
end;

{ the number after Prefix in Text; 0 when there is none }
function NumberAfter(const Text, Prefix: string): Integer;
var
  P, Q: Integer;
begin
  Result := 0;
  P := Pos(Prefix, Text);
  if P = 0 then Exit;
  P := P + Length(Prefix);
  Q := P;
  while (Q <= Length(Text)) and (Text[Q] in ['0'..'9']) do Inc(Q);
  Result := StrToIntDef(Copy(Text, P, Q - P), 0);
end;

{ a path as a JSON string }
function JPath(const F: string): string;
begin
  Result := JsonQuote(IdeToUtf8(F));
end;

{ the IDE's action Name (an expert's too) is enabled after its update; False when there is none }
function ActionEnabled(const Name: string): Boolean;
var
  A: TBasicAction;
begin
  A := KitIdeAction(Name);
  if A <> nil then A.Update;
  Result := (A is TCustomAction) and TCustomAction(A).Enabled;
end;

{ the project's resource file, its build into its own output, its program run on its own and under
  the debugger: a breakpoint, its stop, the state, an evaluation, a step, the end }
procedure TSelfTest.TestBuildAndDebug;
var
  Dpr, Unit1, Text: string;
  Line, Pid: Integer;
  H: THandle;
  Start: Cardinal;
  Shot: Boolean;
begin
  Dpr := FDir + 'Project1.dpr';
  Unit1 := FDir + 'Unit1.pas';
  Check(Tool('add_project_resource', '{}') and Has('links its resource file'), 'add_project_resource');
  CheckD(Contains(ReadFileBytes(Dpr), '{$R *.res}'), 'add_project_resource saved', ReadFileBytes(Dpr));
  Check(not Tool('add_project_resource', '{}') and Has('links its .res already'), 'add_project_resource twice');
  { the IDE's build into the project's folder }
  Check(Tool('build_project', '{}') and Has('Built ') and FileExists(FDir + 'Project1.exe'), 'build_project');
  CheckD(FileExists(FDir + 'Project1.res'), 'build_project wrote the .res', '');
  Check(Tool('edit_file', '{"path":"Unit1.pas","old_text":"FCount: Integer;","new_text":"FCount: Intger;"}'),
    'edit_file error in for the build');
  Check(not Tool('build_project', '{}') and Has('The IDE''s build failed') and Has('Undeclared identifier: ''Intger'''),
    'build_project reports the error');
  Check(Tool('edit_file', '{"path":"Unit1.pas","old_text":"FCount: Intger;","new_text":"FCount: Integer;"}') and
    Tool('save_files', '{}'), 'edit_file error out for the build');
  { without the debugger: waited for and ended at the time limit, then left running and ended here }
  Check(Tool('run_program', '{"wait_for_exit":true,"timeout_seconds":2}') and Has('did not end within 2 seconds'),
    'run_program waits');
  Check(Tool('run_program', '{}') and Has('is running (process id '), 'run_program');
  Pid := NumberAfter(FText, 'process id ');
  { its window's picture once it shows one (it lies off the screen: PrintWindow draws it there too) }
  Start := GetTickCount;
  repeat
    KitPause(200);
    Shot := Tool('program_screenshot', '{}');
  until Shot or (GetTickCount - Start > 10000);
  Check(Shot and Has('The picture of the window "Form1"'), 'program_screenshot');
  Check(not Tool('program_screenshot', '{"window_title":"no such window"}') and Has('no window whose title'),
    'program_screenshot: a title it does not have');
  { input posted to its windows (it lies off the screen), then its picture; the button by its class (TestTools gave it
    another caption) }
  Shot := Tool('program_input', '{"steps":[{"action":"click","control":"TButton"},{"action":"key","keys":"Ctrl+A"},' +
    '{"action":"key","keys":"Right","count":2},{"action":"text","text":"ab"},{"action":"wheel","delta":-1},' +
    '{"action":"drag","x":30,"y":120,"to_x":150,"to_y":120},{"action":"click","x":200,"y":150,"button":"right"},' +
    '{"action":"key","keys":"Esc"},{"action":"wait","ms":50}]}');
  CheckD(Shot and Has('Did 9 of 9 steps') and Has('The picture of the window "Form1"'), 'program_input', FText);
  Check(not Tool('program_input', '{"steps":[{"action":"key","keys":"Ctrl+Nokey"}]}') and Has('is no key'),
    'program_input: a key it does not know');
  Check(not Tool('program_input', '{"steps":[{"action":"click","control":"No such control"}]}') and
    Has('has no control'), 'program_input: a control the window does not have');
  Check(not Tool('program_input', '{"steps":[{"action":"click","x":5000,"y":10}]}') and Has('outside the window'),
    'program_input: a point outside the window');
  { Alt+F4 posted: Alt from the key state and the context code, the window's system command closes the program }
  Check(Tool('program_input', '{"steps":[{"action":"key","keys":"Alt+F4"}],"picture":false}') and Has('Did 1 of 1'),
    'program_input Alt+F4');
  if Pid <> 0 then
  begin
    H := OpenProcess(SYNCHRONIZE, False, Pid);
    if H <> 0 then
    begin
      CheckD(WaitForSingleObject(H, 5000) = WAIT_OBJECT_0, 'program_input Alt+F4 closed the program', '');
      CloseHandle(H);
    end;
  end;
  if Pid <> 0 then
  begin
    H := OpenProcess(PROCESS_TERMINATE, False, Pid);
    if H <> 0 then
    begin
      TerminateProcess(H, 0);
      WaitForSingleObject(H, 5000);
      CloseHandle(H);
    end;
  end;
  Check(not Tool('program_screenshot', '{}') and Has('No program runs'), 'program_screenshot: no program');
  { under the debugger }
  Text := ReadFileBytes(Dpr);
  Line := LineOfPos(Text, Pos('Application.CreateForm', Text));
  Check(Tool('debug_breakpoint', Format('{"action":"add","path":"Project1.dpr","line":%d}', [Line])) and
    Has('Application.CreateForm'), 'debug_breakpoint add');
  Check(Tool('debug_breakpoint', '{"action":"list"}') and Has(Format('Project1.dpr(%d)', [Line])), 'debug_breakpoint list');
  Check(Tool('run_program', '{"debug":true,"timeout_seconds":60}') and Has(Format('Project1.dpr(%d)', [Line])) and
    Has('Call stack'), 'run_program under the debugger stops at the breakpoint');
  Check(Tool('debug_state', '{}') and Has('is stopped') and Has('runs next'), 'debug_state');
  Check((KitFindMenuItem((BorlandIDEServices as INTAServices).MainMenu.Items, 'AiExceptionItem') <> nil) and
    ActionEnabled('AiRunExceptionCommand') and ActionEnabled('AiExceptionCommand'),
    'Ask About the Exception: in the Run menu, enabled while the program is stopped');
  { RAD Studio's 64-bit IDE writes a Boolean in small letters }
  Check(Tool('debug_evaluate', '{"expression":"Form1 = nil"}') and (Has('= True') or Has('= true')), 'debug_evaluate');
  Check(not Tool('debug_evaluate', '{"expression":"NoSuchName"}'), 'debug_evaluate error');
  Check(Tool('debug_control', '{"action":"step_over","timeout_seconds":30}') and Has(Format('Project1.dpr(%d)', [Line + 1])),
    'debug_control step_over');
  Check(not Tool('run_program', '{"debug":true}') and Has('already'), 'run_program while debugging');
  Check(Tool('debug_control', '{"action":"reset","timeout_seconds":30}') and Has('The program ended'), 'debug_control reset');
  Check(Tool('debug_state', '{}') and Has('runs no program'), 'debug_state after the end');
  Check(not ActionEnabled('AiRunExceptionCommand'), 'Ask About the Exception: disabled without a stopped program');
  Check(Tool('debug_breakpoint', Format('{"action":"remove","path":"Project1.dpr","line":%d}', [Line])) and
    Tool('debug_breakpoint', '{"action":"list"}') and Has('no source breakpoints'), 'debug_breakpoint remove');
end;

{ new units, renamed, taken out and deleted; a new project, the projects closed, one compiled from disk
  and opened again }
procedure TSelfTest.TestProjectTools;
var
  Dpr, NewDir: string;
  A: TDialogAnswer;
  P: IOTAProject;
begin
  Dpr := FDir + 'Project1.dpr';
  Check(Tool('new_module', '{"path":"Unit3.pas","form_name":"Form3"}') and FileExists(FDir + 'Unit3.pas') and
    FileExists(FDir + 'Unit3.dfm'), 'new_module form');
  Check(Tool('list_project_files', '{}') and Has('Unit3.pas') and Has('(form Form3)'), 'new_module in the project');
  Check(Tool('new_module', '{"path":"Unit5.pas","kind":"unit"}') and FileExists(FDir + 'Unit5.pas') and
    not FileExists(FDir + 'Unit5.dfm'), 'new_module unit');
  Check(Tool('new_module', '{"path":"Unit6.pas","kind":"data_module"}') and FileExists(FDir + 'Unit6.dfm'),
    'new_module data module');
  CheckD(Contains(ReadFileBytes(FDir + 'Unit6.pas'), '= class(TDataModule)') and
    not Contains(ReadFileBytes(FDir + 'Unit6.dfm'), 'Caption'), 'new_module data module''s unit and form',
    ReadFileBytes(FDir + 'Unit6.pas') + ReadFileBytes(FDir + 'Unit6.dfm'));
  Check(Tool('new_module', '{"path":"Unit7.pas","kind":"frame","form_name":"Frame7"}') and
    FileExists(FDir + 'Unit7.dfm'), 'new_module frame');
  CheckD(Contains(ReadFileBytes(FDir + 'Unit7.pas'), 'TFrame7 = class(TFrame)'), 'new_module frame''s unit',
    ReadFileBytes(FDir + 'Unit7.pas'));
  Check(Tool('compile_project', '{}') and Has('successfully'), 'compile_project with the data module and the frame');
  Check(Tool('rename_file', '{"path":"Unit3.pas","new_path":"Unit4.pas"}') and FileExists(FDir + 'Unit4.pas') and
    FileExists(FDir + 'Unit4.dfm') and not FileExists(FDir + 'Unit3.pas') and not FileExists(FDir + 'Unit3.dfm'),
    'rename_file');
  CheckD(Contains(ReadFileBytes(FDir + 'Unit4.pas'), 'unit Unit4;'), 'rename_file renamed the unit',
    ReadFileBytes(FDir + 'Unit4.pas'));
  Check(Tool('list_project_files', '{}') and Has('Unit4.pas') and not Has('Unit3.pas'), 'rename_file in the project');
  Check(Tool('compile_project', '{}') and Has('successfully'), 'compile_project with the new units');
  Check(not Tool('delete_file', '{"path":"Unit4.pas"}') and Has('remove_from_project'),
    'delete_file refuses a unit of the project');
  A := TDialogAnswer.Create('&Yes');
  try
    Check(Tool('remove_from_project', '{"path":"Unit4.pas"}') and Has('Removed'), 'remove_from_project');
    Check(Tool('remove_from_project', '{"path":"Unit5.pas"}'), 'remove_from_project unit');
  finally
    A.Free;
  end;
  Check(Tool('list_project_files', '{}') and not Has('Unit4.pas') and not Has('Unit5.pas'), 'remove_from_project took');
  Check(Tool('delete_file', '{"path":"Unit4.pas","to_recycle_bin":false}') and not FileExists(FDir + 'Unit4.pas') and
    not FileExists(FDir + 'Unit4.dfm'), 'delete_file');
  Check(Tool('delete_file', '{"path":"Unit5.pas","to_recycle_bin":false}') and not FileExists(FDir + 'Unit5.pas'),
    'delete_file unit');
  Check(Tool('save_files', '{}') or Has('None of these'), 'save_files before the new project');
  { a new application with its main form, in a group of its own }
  NewDir := FDir + 'np\';
  Check(Tool('new_project', '{"path":' + JPath(NewDir + 'Hello.dpr') + '}') and FileExists(NewDir + 'Hello.dpr') and
    FileExists(NewDir + 'Unit1.pas') and FileExists(NewDir + 'Unit1.dfm'), 'new_project');
  CheckD(FileExists(NewDir + 'Hello.res'), 'new_project with its .res', '');
  CheckD((ActiveProject <> nil) and SameText(KitProjectFile(ActiveProject), NewDir + 'Hello.dpr'), 'new_project active', '');
  { RAD Studio's project group is an IOTAProject too: never the active project, nor a project of the modules }
  CheckD((ProjectGroup = nil) or not KitAsProject(ProjectGroup, P), 'a project group is no project', '');
  CheckD(Contains(ReadFileBytes(NewDir + 'Hello.dpr'), 'CreateForm'), 'new_project with its main form',
    ReadFileBytes(NewDir + 'Hello.dpr'));
  Check(Tool('compile_project', '{}') and Has('successfully'), 'compile_project of the new project');
  { the program where the build puts it: RAD Studio's .\$(Platform)\$(Config) for a new project - run_program runs it }
  CheckD(Tool('build_project', '{}') and FileExists(ProjectOutputFile(ActiveProject)),
    'the new project''s program built where it is looked for', ProjectOutputFile(ActiveProject));
  {$IFDEF UNICODE}
  { RAD Studio's defaults for the platform built (Win32 in the 32-bit IDE): the program has its manifest, visual styles }
  CheckD(FileExists(ProjectOutputFile(ActiveProject)) and Contains(ReadFileBytes(ProjectOutputFile(ActiveProject)),
    'Microsoft.Windows.Common-Controls'), 'the new project''s program has its manifest', ProjectOutputFile(ActiveProject));
  {$ENDIF}
  Check(not Tool('new_project', '{"path":' + JPath(NewDir + 'Hello.dpr') + '}') and Has('exists already'),
    'new_project existing');
  Check(Tool('close_project', '{}') and (ActiveProject = nil), 'close_project');
  Check(Tool('compile_project', '{"project":' + JPath(NewDir + 'Hello.dpr') + '}') and Has('successfully'),
    'compile_project of a project not open');
  Check(Tool('open_project', '{"path":' + JPath(Dpr) + '}') and (ActiveProject <> nil) and
    SameText(KitProjectFile(ActiveProject), Dpr), 'open_project');
  Check(Tool('open_project', '{"path":' + JPath(Dpr) + '}') and Has('open already'), 'open_project again');
end;

{ a backend's request (Body): every tool, with unique names, each of the type ToolType (''
  none) with an object schema in SchemaMember, and the IDE's state first in the history
  (HistoryMember); the checks' names end with Backend }
procedure TSelfTest.CheckRequest(const Body, Backend, ToolType, SchemaMember, HistoryMember: string);
var
  Req, T: TJson;
  Names: TStringList;
  I: Integer;
begin
  Req := TJson.Parse(Body);
  Names := TStringList.Create;
  try
    CheckD(Req.Arr('tools').Count = FTools.Count, 'every tool' + Backend, IntToStr(Req.Arr('tools').Count));
    for I := 0 to Req.Arr('tools').Count - 1 do
    begin
      T := Req.Arr('tools').Item(I);
      Names.Add(T.Str('name'));
      { a tool the provider runs (web_search) is declared in its API's own form, by OpenAI without a name }
      if (T.Str('name') = '') or (FTools.Find(T.Str('name')) is TAiServerTool) then Continue;
      if ((ToolType <> '') and (T.Str('type') <> ToolType)) or (T.Obj(SchemaMember) = nil) or
        (T.Obj(SchemaMember).Str('type') <> 'object') then
        CheckD(False, 'tool schema' + Backend, T.ToJson);
    end;
    Names.Sorted := True;
    Names.Duplicates := dupIgnore;
    CheckD(Names.Count = FTools.Count, 'tool names unique' + Backend, Names.CommaText);
    CheckD(Contains(Req.Arr(HistoryMember).Item(0).Arr('content').Item(0).Str('text'), '<ide_context>'),
      'ide context in the request' + Backend, Req.Arr(HistoryMember).Item(0).ToJson);
  finally
    Names.Free;
    Req.Free;
  end;
end;

{ a whole turn: the scripted backend calls read_file, gets its result and answers }

{ a session's turn run to its end, the IDE's messages and the worker's calls handled meanwhile }
procedure WaitSession(S: TAiSession; Limit: Cardinal = 20000);
var
  Start: Cardinal;
begin
  Start := GetTickCount;
  while S.Busy and (GetTickCount - Start < Limit) do
  begin
    Application.ProcessMessages;
    CheckSynchronize;               // Delphi 6's takes no timeout (Delphi 6's does)
  end;
  S.DrainEvents;
end;

{ what needs no IDE: the regular expressions, the line diff, a chat as JSON, the checkpoints }
{ the text of S's first tool result: the conversation's third message's first block, after the request and the call
  ('' when there is none) }
function FirstResultText(S: TAiSession): string;
begin
  Result := '';
  if (S.Conversation.Count >= 3) and (S.Conversation[2].Count > 0) then Result := S.Conversation[2][0].Text;
end;

{ the agent rows under a run_agents call's row that ended well and, with Child, hold a row of that call }
function AgentRows(Call: TAiViewBlock; const Child: string): Integer;
var
  I: Integer;
  Agent: TAiViewBlock;
begin
  Result := 0;
  if Call = nil then Exit;
  for I := 0 to Call.ChildCount - 1 do
  begin
    Agent := Call.Children[I];
    if (Agent.Data = 'agent') and (Agent.Glyph = kyOk) and ((Child = '') or (FindIn(Agent, Child) <> nil)) then
      Inc(Result);
  end;
end;

procedure TSelfTest.TestCore;
type
  TCase = record
    Pattern, Text: string;
    IgnoreCase, Match: Boolean;
  end;
const
  Cases: array[0..17] of TCase = (
    (Pattern: 'Form\d+'; Text: 'TForm1 = class'; IgnoreCase: False; Match: True),
    (Pattern: '^unit\s+\w+;$'; Text: 'unit Unit1;'; IgnoreCase: False; Match: True),
    (Pattern: '^unit'; Text: ' unit'; IgnoreCase: False; Match: False),
    (Pattern: '\bend\b'; Text: 'ending'; IgnoreCase: False; Match: False),
    (Pattern: '\bend\b'; Text: '  end;'; IgnoreCase: False; Match: True),
    (Pattern: 'colou?r'; Text: 'color'; IgnoreCase: False; Match: True),
    (Pattern: '(?:ab|cd){2}x'; Text: '--abcdx'; IgnoreCase: False; Match: True),
    (Pattern: '(?:ab|cd){2}x'; Text: 'abx'; IgnoreCase: False; Match: False),
    (Pattern: '[^a-z]'; Text: 'abc'; IgnoreCase: False; Match: False),
    (Pattern: '[A-Z]+'; Text: 'abc'; IgnoreCase: True; Match: True),
    (Pattern: '[A-Z]+'; Text: 'abc'; IgnoreCase: False; Match: False),
    (Pattern: 'a{2,3}b'; Text: 'xaab'; IgnoreCase: False; Match: True),
    (Pattern: '^a{2,3}b'; Text: 'ab'; IgnoreCase: False; Match: False),
    (Pattern: 'x*'; Text: ''; IgnoreCase: False; Match: True),
    (Pattern: '\.pas$'; Text: 'Unit1.pas'; IgnoreCase: False; Match: True),
    (Pattern: '(a*)*b'; Text: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaac'; IgnoreCase: False; Match: False),
    (Pattern: 'Begin|End'; Text: 'end;'; IgnoreCase: True; Match: True),
    (Pattern: '[\d_]x'; Text: 'a_x'; IgnoreCase: False; Match: True));
  Bad: array[0..4] of string = ('(abc', '[a-', 'a{3,1}', '\q', '*a');
var
  I, Removed, Added: Integer;
  Re: TAiRegex;
  Failed: string;
  L: TStringList;
  C, C2: TAiConversation;
  J: TJson;
  B: TAiBlock;
  P, P2: TAiCheckpoints;
begin
  Failed := '';
  for I := Low(Cases) to High(Cases) do
  begin
    Re := TAiRegex.Create(Cases[I].Pattern, Cases[I].IgnoreCase);
    try
      if Re.Matches(Cases[I].Text) <> Cases[I].Match then Failed := Failed + ' ' + Cases[I].Pattern;
    finally
      Re.Free;
    end;
  end;
  CheckD(Failed = '', 'regular expressions', Failed);
  Failed := '';
  for I := Low(Bad) to High(Bad) do
    try
      TAiRegex.Create(Bad[I], False).Free;
      Failed := Failed + ' ' + Bad[I];
    except
      on EAiRegexError do ;
    end;
  { nesting: refused before the parser's recursion runs out of stack; 50 groups still taken }
  for I := 0 to 1 do
    try
      if I = 0 then TAiRegex.Create(StringOfChar('(', 5000) + 'a' + StringOfChar(')', 5000), False).Free
      else TAiRegex.Create('a' + StringOfChar('*', 5000), False).Free;
      Failed := Failed + ' nesting ' + IntToStr(I);
    except
      on EAiRegexError do ;
    end;
  Re := TAiRegex.Create(StringOfChar('(', 50) + 'a' + StringOfChar(')', 50), False);
  try
    if not Re.Matches('xa') then Failed := Failed + ' 50 groups';
  finally
    Re.Free;
  end;
  CheckD(Failed = '', 'regular expressions refused', Failed);
  { the line diff }
  L := TStringList.Create;
  try
    DiffTexts('a'#13#10'b'#13#10'c'#13#10'd', 'a'#13#10'x'#13#10'c'#13#10'd'#13#10'e', -1, L, Removed, Added);
    CheckD((Removed = 1) and (Added = 2) and (L.Count = 6) and (Integer(L.Objects[1]) = DiffRemoved) and
      (Integer(L.Objects[2]) = DiffAdded), 'DiffTexts', L.Text);
    DiffTexts('1'#13#10'2'#13#10'3'#13#10'4'#13#10'5'#13#10'6'#13#10'7'#13#10'8'#13#10'9',
      '1'#13#10'2'#13#10'3'#13#10'4'#13#10'5'#13#10'6'#13#10'7'#13#10'8'#13#10'X', 1, L, Removed, Added);
    CheckD((L.Count = 4) and (L[0] = '...') and (L[1] = '8'), 'DiffTexts context', L.Text);
  finally
    L.Free;
  end;
  { a chat as JSON and back }
  C := TAiConversation.Create;
  C2 := TAiConversation.Create;
  try
    C.Add(TAiMessage.Create(arUser));
    C.Last.AddText('Active project: x').IsContext := True;
    C.Last.AddText('Hello');
    C.Add(TAiMessage.Create(arAssistant));
    C.Last.Usage.InputTokens := 123;
    C.Last.Usage.Cost := 0.25;
    C.Last.StopReason := asToolUse;
    B := C.Last.AddText('Reading.');
    B.Native := TJson.Parse('{"type":"text","text":"Reading.","x":[1,2.50]}');
    B.NativeOwner := 'Claude';
    B := TAiBlock.Create(abToolCall);
    B.Id := 'c1';
    B.Name := 'read_file';
    B.InputText := '{"path":"a.pas"}';
    B.Input := TJson.Parse(B.InputText);
    C.Last.Add(B);
    C.Add(TAiMessage.Create(arUser));
    C.Last.AddToolResult('c1', 'unit a;', False).Summary := 'lines 1-1 of 1';
    J := TJson.Parse(ConversationToJson(C).ToJson);
    try
      ConversationFromJson(J, C2);
    finally
      J.Free;
    end;
    CheckD((C2.Count = 3) and C2[0][0].IsContext and not C2[0][1].IsContext and (C2[0][1].Text = 'Hello') and
      (C2[1].Usage.InputTokens = 123) and (Abs(C2[1].Usage.Cost - 0.25) < 1E-9) and (C2[1].StopReason = asToolUse) and
      (C2[1][0].Native <> nil) and (C2[1][0].Native.ToJson = C[1][0].Native.ToJson) and
      (C2[1][0].NativeOwner = 'Claude') and (C2[1][1].Kind = abToolCall) and (C2[1][1].Input.Str('path') = 'a.pas') and
      (C2[2][0].Summary = 'lines 1-1 of 1') and (C2[2][0].Id = 'c1'), 'a chat as JSON', ConversationToJson(C2).ToJson);
  finally
    C2.Free;
    C.Free;
  end;
  { the checkpoints }
  P := TAiCheckpoints.Create;
  P2 := TAiCheckpoints.Create;
  L := TStringList.Create;
  try
    P.BeginTurn('first');
    P.FileBefore('a.pas', True, 'x');
    P.FileBefore('a.pas', True, 'not kept');
    P.FileAfter('a.pas', True, 'y');
    P.BeginTurn('second'#10'line');
    P.FileBefore('b.pas', False, '');
    P.FileAfter('b.pas', True, 'new');
    P.FileBefore('c.pas', True, 'same');
    P.FileAfter('c.pas', True, 'same');
    P.FileBefore('a.pas', True, 'y');
    P.FileAfter('a.pas', True, 'z');
    P.AddOther('form_set_property', 'Set Caption');
    P.FilesFrom(1, L);
    CheckD((L.Count = 2) and (L[0] = 'a.pas') and (L[1] = 'b.pas'), 'checkpoints: the files', L.Text);
    CheckD((P.FirstFrom(1, 'a.pas').Before = 'x') and (P.LastFrom(1, 'a.pas').After = 'z') and
      (P.FirstFrom(2, 'a.pas').Before = 'y') and (P.TurnLabel(2) = 'second ...'), 'checkpoints: before and after', '');
    J := TJson.NewObject;
    try
      P.WriteTo(J);
      P2.ReadFrom(J);
    finally
      J.Free;
    end;
    CheckD((P2.Count = P.Count) and (P2.Turn = 2) and (P2.FirstFrom(2, 'b.pas') <> nil) and
      not P2.FirstFrom(2, 'b.pas').Existed, 'checkpoints as JSON', '');
    P.Forget(2, 'a.pas');
    CheckD((P.FirstFrom(1, 'a.pas') <> nil) and (P.LastFrom(1, 'a.pas').After = 'y'), 'checkpoints: a file put back', '');
  finally
    L.Free;
    P2.Free;
    P.Free;
  end;
end;

{ the approval dialog's buttons as the user clicks them: Allow, Allow all and Deny give their answers (a ModalResult of
  the .dfm is a number, and RAD Studio numbers mrAll otherwise than Delphi 6) }
procedure TSelfTest.TestApproveButtons;
var
  D: TAiApproveDialog;

  function Clicked(B: TButton): TAiApproval;
  begin
    D.ModalResult := mrNone;
    B.Click;
    Result := ApprovalOf(D.ModalResult);
  end;

begin
  D := TAiApproveDialog.Create(nil);
  try
    CheckD((Clicked(D.AllowButton) = aaAllow) and (Clicked(D.AllowAllButton) = aaAllowAll) and
      (Clicked(D.DenyButton) = aaDeny), 'the approval dialog: Allow, Allow all, Deny',
      Format('Allow all gives %d', [D.AllowAllButton.ModalResult]));
  finally
    D.Free;
  end;
end;

{ an edit allowed for all edits of the chat with the user's own text, kept by the checkpoints and
  put back as it was }
procedure TSelfTest.TestChanges;
var
  S: TAiSession;
  Ap: TYesApprover;
  Unit1, Text, Problem: string;
  C: TAiCheckpoint;
  E: IOTASourceEditor;
begin
  Unit1 := FDir + 'Unit1.pas';
  Ap := TYesApprover.Create;
  Ap.Answer := aaAllowAll;
  Ap.EditTo := '// AI harness self-test (by the user)';
  S := ScriptSession(1);
  try
    S.Approver := Ap;
    S.Files := NewTextAccess;
    S.Send('Mark the unit.', IdeContext);
    WaitSession(S);
    CheckD(S.LastResult = atrDone, 'edit session done', IntToStr(Ord(S.LastResult)));
    CheckD((Ap.Asked = 1) and (Ap.LastKind = akEdit) and (S.Allowed = [akEdit]), 'allowed: all edits',
      IntToStr(Ap.Asked));
    E := FindSourceEditor(Unit1);
    if E <> nil then Text := EditorText(E) else Text := '';
    CheckD(Contains(Text, '(by the user)') and not Contains(Text, '(by the assistant)'), 'the user''s own text',
      Text);
    CheckD(Contains(FirstResultText(S), 'the user changed your proposed new_text'), 'the model told of the user''s text',
      FirstResultText(S));
    C := S.Checkpoints.FirstFrom(1, Unit1);
    CheckD((S.Checkpoints.Count = 1) and (C <> nil) and C.Existed and Contains(C.Before, '// AI harness self-test') and
      not Contains(C.Before, '(by the user)') and Contains(C.After, '(by the user)'), 'the checkpoint of the edit', '');
    if C <> nil then
    begin
      CheckD(PutBackFile(Unit1, C, Problem), 'PutBackFile', Problem);
      if E <> nil then Text := EditorText(E);
      CheckD(Contains(Text, '// AI harness self-test') and not Contains(Text, '(by the user)'), 'the file put back',
        Text);
    end;
  finally
    S.Free;
    Ap.Free;
  end;
end;

{ a result far larger than the round's share of the context window: cut, with the note }
procedure TSelfTest.TestCap;
var
  S: TAiSession;
  B: TScriptBackend;
  T: TAiToolList;
  R: TAiBlock;
begin
  B := TScriptBackend.Create(nil);
  B.Mode := 2;
  T := NewTools;
  T.Add(TBigTool.Create);
  S := TAiSession.Create(B, T, SystemPrompt(IdeName));
  try
    S.Send('Get the big result.', '');
    WaitSession(S);
    CheckD(S.LastResult = atrDone, 'cap session done', IntToStr(Ord(S.LastResult)));
    if (S.Conversation.Count >= 3) and (S.Conversation[2].Count = 1) then
    begin
      R := S.Conversation[2][0];
      CheckD((Length(R.Text) < 100000) and Contains(R.Text, 'The result was cut here') and
        (R.Summary = 'big (cut)'), 'a large result cut', Format('%d bytes, %s', [Length(R.Text), R.Summary]));
    end
    else
      CheckD(False, 'a large result cut', IntToStr(S.Conversation.Count));
  finally
    S.Free;
  end;
end;

{ the IDE's local menus, the files @ names, the slash commands, and what Ask mode and the check after a turn ask
  of the real tools }
procedure TSelfTest.TestEntryPoints;
var
  I, Menus_, Sub, Msgs: Integer;
  M: TComponent;
  Notes, Rows: TStringList;
  L: TObjectList;
  S, Note: string;
  T: TAiTool;
  Input: TJson;
  Res: TAiToolResult;
  Ctx: TDirectContext;

  function ReadsOnly(const Name, Json: string): Boolean;
  var
    J: TJson;
  begin
    J := TJson.Parse(Json);
    try
      Result := FTools.Find(Name).ReadsOnly(J);
    finally
      J.Free;
    end;
  end;

  function ChangesCode(const Name, Json: string): Boolean;
  var
    J: TJson;
  begin
    J := TJson.Parse(Json);
    try
      Result := FTools.Find(Name).ChangesCode(J);
    finally
      J.Free;
    end;
  end;

begin
  { the AI Assistant submenu in every edit window's local menu; Fix with AI Assistant in the Messages view's,
    where the IDE made it (Delphi 6 makes its view when it is first shown) }
  Menus_ := 0;
  Sub := 0;
  Msgs := 0;
  for I := 0 to Screen.FormCount - 1 do
  begin
    M := Screen.Forms[I].FindComponent('EditorLocalMenu');
    if M is TPopupMenu then
    begin
      Inc(Menus_);
      if (M.FindComponent('AiEditorMenu') is TMenuItem) and (TMenuItem(M.FindComponent('AiEditorMenu')).Count = 8) then
        Inc(Sub);
    end;
    M := Screen.Forms[I].FindComponent('MsgViewPopupMenu');
    if M = nil then M := Screen.Forms[I].FindComponent('MsgPopup');
    if (M is TPopupMenu) and (M.FindComponent('AiMessagesMenu0') is TMenuItem) then Inc(Msgs);
  end;
  CheckD((Menus_ > 0) and (Sub = Menus_), 'the editor''s AI Assistant submenu', Format('%d of %d', [Sub, Menus_]));
  if Pos('D6 Studio', IdeName) > 0 then CheckD(Msgs = 1, 'Fix with AI Assistant in the Messages view', IntToStr(Msgs))
  else Say(Format('the Messages view''s menus with Fix with AI Assistant: %d', [Msgs]));

  { @ names: a project file by its name, punctuation after it no part of it; another by a path; an unknown
    name nothing }
  Notes := TStringList.Create;
  try
    S := MentionContext('Look at @Unit1.pas, then at @' + FDir + 'Project1.dpr and @NoSuch.pas.', Notes);
    CheckD(Contains(S, '<file mentioned="@Unit1.pas,">') and Contains(S, 'unit Unit1;') and
      Contains(S, 'program Project1;') and (Notes.Count = 2) and Contains(Notes[0], 'Attached: Unit1.pas'),
      'files named with @ attached', S + ' | ' + Notes.Text);
    Notes.Clear;
    CheckD((MentionContext('mail me@Unit1.pas', Notes) = '') and (Notes.Count = 0), '@ inside a word names nothing',
      Notes.Text);
    { a path with a space: quoted }
    ForceDirectories(FDir + 'with space');
    Notes.Text := 'a note of the test';
    Notes.SaveToFile(FDir + 'with space\note.txt');
    Notes.Clear;
    S := MentionContext('See @' + MentionWord(FDir + 'with space\note.txt') + ' now.', Notes);
    CheckD(Contains(S, 'a note of the test') and (Notes.Count = 1) and
      (MentionWord('a b.txt') = '"a b.txt"') and (MentionWord('ab.txt') = 'ab.txt'), 'a quoted @ path with a space',
      S + ' | ' + Notes.Text);
  finally
    Notes.Free;
  end;

  { a built-in slash command's prompt, with its arguments }
  L := TObjectList.Create(True);
  try
    ListCommands(FDir + 'Project1.dpr', L);
    S := CommandContext(L, '/explain the loop', Note);
    CheckD(Contains(S, '<command name="explain" source="built in">') and Contains(S, 'the loop') and
      Contains(Note, '/explain'), 'a slash command''s prompt', S);
    CheckD(CommandContext(L, 'no command', Note) = '', 'no slash command', Note);
    { the list's rows: the descriptions in one column }
    Rows := TStringList.Create;
    try
      Rows.Add('/fix'#9'Find bugs');
      Rows.Add('/fix-errors'#9'Compile');
      Rows.Add('Unit1.pas');
      AlignColumns(Rows);
      CheckD((Rows[0] = '/fix          Find bugs') and (Rows[1] = '/fix-errors   Compile') and (Rows[2] = 'Unit1.pas'),
        'the command list''s descriptions in one column', Rows.Text);
    finally
      Rows.Free;
    end;
    S := CommandContext(L, '/agents check the forms', Note);
    CheckD(Contains(S, '<command name="agents" source="built in">') and Contains(S, 'run_agents') and
      Contains(S, 'check the forms'), '/agents: the work handed to sub-agents', S);
  finally
    L.Free;
  end;

  { Ask mode runs what reads; the check after a turn follows what changes code and what compiles it }
  if FTools = nil then FTools := NewTools;
  CheckD(ReadsOnly('read_file', '{}') and ReadsOnly('compile_project', '{}') and ReadsOnly('debug_state', '{}') and
    ReadsOnly('debug_breakpoint', '{"action":"list"}') and ReadsOnly('debug_control', '{"action":"pause"}') and
    ReadsOnly('debug_evaluate', '{"expression":"X"}') and ReadsOnly('run_agents', '{}'), 'Ask mode: the tools that read', '');
  CheckD(not ReadsOnly('edit_file', '{}') and not ReadsOnly('build_project', '{}') and not ReadsOnly('save_files', '{}') and
    not ReadsOnly('debug_breakpoint', '{"action":"add"}') and not ReadsOnly('debug_control', '{"action":"continue"}') and
    not ReadsOnly('debug_evaluate', '{"expression":"X","allow_side_effects":true}') and
    not ReadsOnly('form_set_property', '{}') and not ReadsOnly('new_project', '{}'), 'Ask mode: the tools that change', '');
  CheckD(ChangesCode('edit_file', '{}') and ChangesCode('form_set_property', '{}') and ChangesCode('set_project_option', '{}') and
    ChangesCode('delete_file', '{}') and not ChangesCode('save_files', '{}') and not ChangesCode('close_project', '{}') and
    not ChangesCode('read_file', '{}'), 'the check: the tools that change code', '');
  CheckD(FTools.Find('compile_project').ChecksCode and FTools.Find('build_project').ChecksCode and
    FTools.Find('run_program').ChecksCode and not FTools.Find('debug_control').ChecksCode, 'the check: the tools that compile', '');
  { the real compile tells a project that compiles from one that does not }
  T := FTools.Find('compile_project');
  Input := TJson.Parse('{"show_in_ide":false}');
  Res := TAiToolResult.Create;
  Ctx := TDirectContext.Create;
  try
    T.Execute(Ctx, Input, Res);
    CheckD(not Res.IsError and not Res.Problems, 'compile_project: no problems', Res.Text);
  finally
    Ctx.Free;
    Res.Free;
    Input.Free;
  end;
end;

procedure TUndoContext.AddUndo(const ToolName: string; Input: TJson);
begin
  UndoTool := ToolName;
  UndoInput := Input.ToJson;
end;

function TSelfTest.UndoableTool(const Name, InputJson: string; out UndoTool, UndoInput: string): Boolean;
var
  Ctx: TUndoContext;
begin
  Ctx := TUndoContext.Create;
  try
    Result := FTools.RunDirect(Name, InputJson, Ctx, FText);
    UndoTool := Ctx.UndoTool;
    UndoInput := Ctx.UndoInput;
  finally
    Ctx.Free;
  end;
end;

function TSelfTest.RunUndo(const UndoTool, UndoInput: string): Boolean;
var
  Ctx: TDirectContext;
begin
  Ctx := TDirectContext.Create;
  try
    Result := FTools.RunDirect(UndoTool, UndoInput, Ctx, FText);
  finally
    Ctx.Free;
  end;
end;

{ event handlers made through the designer; each change of a form or an option undone by the call it gives, as
  Changes does; the form's picture }
{ the component Name of FileName's form, as the designer has it (nil: none) }
function FormComponent(const FileName, Name: string): TComponent;
var
  M: IOTAModule;
  FE: IOTAFormEditor;
  C: IOTAComponent;
begin
  Result := nil;
  M := FindModuleOf(FileName);
  if M = nil then Exit;
  FE := FormEditorOf(M);
  if FE = nil then Exit;
  C := FE.FindComponent(Name);
  if C <> nil then Result := TComponent(C.GetComponentHandle);
end;

procedure TSelfTest.TestFormChanges;
var
  ShownBefore: IOTAEditor;
  UT, UI, Unit1: string;
  E: IOTASourceEditor;
  T: TAiTool;
  Input: TJson;
  Res: TAiToolResult;
  Ctx: TDirectContext;
  Png, Problem: string;
  Comp: TComponent;
  Image: TAiImage;
begin
  if FTools = nil then FTools := NewTools;
  Unit1 := FDir + 'Unit1.pas';
  { a new handler: the method made in the unit }
  Check(UndoableTool('form_set_property', '{"path":"Unit1.pas","component":"Button1","property":"OnClick",' +
    '"value":"Button1Click"}', UT, UI) and Has('a new method'), 'an event handler made');
  E := FindSourceEditor(Unit1);
  CheckD((E <> nil) and Contains(EditorText(E), 'procedure TForm1.Button1Click(Sender: TObject);'),
    'the handler in the unit', '');
  Check(Tool('form_get_properties', '{"path":"Unit1.pas","component":"Button1","filter":"OnClick"}') and
    Has('Button1Click'), 'the handler assigned');
  CheckD((UT = 'form_set_property') and Contains(UI, '"value":""'), 'the handler''s undo: none', UT + ' ' + UI);
  Check(RunUndo(UT, UI) and Tool('form_get_properties', '{"path":"Unit1.pas","component":"Button1","filter":' +
    '"OnClick"}') and not Has('Button1Click'), 'the handler taken away again');
  Check(Tool('form_set_property', '{"path":"Unit1.pas","component":"Button1","property":"OnClick","value":' +
    '"Button1Click"}') and not Has('a new method'), 'an existing method assigned');
  Check(not Tool('form_set_property', '{"path":"Unit1.pas","component":"Button1","property":"OnClick","value":' +
    '"not a name"}') and Has('not a method name'), 'a handler''s name checked');
  { a property put back }
  Check(UndoableTool('form_set_property', '{"path":"Unit1.pas","component":"Button1","property":"Caption",' +
    '"value":"Undo me"}', UT, UI) and RunUndo(UT, UI) and Tool('form_get_properties', '{"path":"Unit1.pas",' +
    '"component":"Button1","filter":"Caption"}') and not Has('Undo me'), 'a property put back');
  { a component added, deleted again }
  Check(UndoableTool('form_add_component', '{"path":"Unit1.pas","class_name":"TLabel","name":"Label7"}', UT, UI) and
    (UT = 'form_delete_component') and RunUndo(UT, UI) and Tool('form_list_components', '{"path":"Unit1.pas"}') and
    not Has('Label7'), 'a component added taken away');
  { a component deleted, made again with its handler }
  Check(UndoableTool('form_delete_component', '{"path":"Unit1.pas","component":"Button1"}', UT, UI) and
    (UT = 'form_restore_component'), 'a deleted component''s undo');
  Check(Tool('form_list_components', '{"path":"Unit1.pas"}') and not Has('Button1'), 'the component deleted');
  Check(RunUndo(UT, UI) and Tool('form_list_components', '{"path":"Unit1.pas"}') and Has('Button1: TButton'),
    'the component made again');
  Check(Tool('form_get_properties', '{"path":"Unit1.pas","component":"Button1","filter":"OnClick"}') and
    Has('Button1Click'), 'its handler set again');
  Check(Tool('compile_project', '{}') and Has('successfully'), 'the form compiles after it');
  { a project option put back }
  Check(UndoableTool('set_project_option', '{"name":"Defines","value":"AITEST_UNDO"}', UT, UI) and RunUndo(UT, UI) and
    Tool('get_settings', '{"names":["Defines"]}') and not Has('AITEST_UNDO'), 'a project option put back');
  CheckD(Contains(UI, '"value":""'), 'an empty option put back empty', UI);
  { a list's text put back as it was, a backslash-n in a line kept }
  Check(Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TMemo","name":"Memo7"}') and
    RunUndo('form_set_property', '{"path":"Unit1.pas","component":"Memo7","property":"Lines","value":"C:\\new\\data",' +
    '"raw":true}'), 'a memo with a backslash-n in its line (raw: only the undoing call''s)');
  Check(UndoableTool('form_set_property', '{"path":"Unit1.pas","component":"Memo7","property":"Lines","value":"other"}',
    UT, UI) and Contains(UI, '"raw":true') and RunUndo(UT, UI), 'its lines changed and put back');
  Comp := FormComponent(Unit1, 'Memo7');
  CheckD((Comp is TMemo) and (TMemo(Comp).Lines.Count = 1) and (TMemo(Comp).Lines[0] = 'C:\new\data'),
    'the line as it was', '');
  Check(Tool('form_delete_component', '{"path":"Unit1.pas","component":"Memo7"}'), 'the memo deleted');
  { a deleted control's references and the handlers of what it held made again }
  { the label first: Delphi 6's IDE puts a new component into the container chosen last }
  Check(Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TLabel","name":"Label8"}') and
    Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TPanel","name":"Panel7"}') and
    Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TButton","name":"Button7","parent":"Panel7"}') and
    Tool('form_set_property', '{"path":"Unit1.pas","component":"Button7","property":"OnClick","value":"Button1Click"}') and
    Tool('form_set_property', '{"path":"Unit1.pas","component":"Label8","property":"FocusControl","value":"Panel7"}'),
    'a panel with a button, a label that refers to it');
  Check(UndoableTool('form_delete_component', '{"path":"Unit1.pas","component":"Panel7"}', UT, UI), 'the panel deleted');
  CheckD(Contains(UI, 'Button7.OnClick=Button1Click') and Contains(UI, 'Label8.FocusControl=Panel7'),
    'the panel''s undo: its button''s handler, the label''s reference', UI);
  Check(RunUndo(UT, UI) and Tool('form_get_properties', '{"path":"Unit1.pas","component":"Button7","filter":"OnClick"}') and
    Has('Button1Click') and Tool('form_get_properties', '{"path":"Unit1.pas","component":"Label8","filter":' +
    '"FocusControl"}') and Has('Panel7'), 'the panel made again: the handler and the reference set again');
  Check(Tool('form_delete_component', '{"path":"Unit1.pas","component":"Label8"}') and
    Tool('form_delete_component', '{"path":"Unit1.pas","component":"Panel7"}'), 'the test''s components deleted');
  { menu items in a menu and in an item, actions in an action list: components that lie in another that is no control }
  Check(Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TMainMenu","name":"MainMenu7"}') and
    Has('Menus added to the uses clause of Unit1.pas') and
    Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TMenuItem","name":"mnuFile7","parent":"MainMenu7",' +
    '"properties":{"Caption":"&File"}}') and Has('Added mnuFile7: TMenuItem to MainMenu7') and
    Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TMenuItem","name":"mnuOpen7","parent":"mnuFile7",' +
    '"properties":{"Caption":"&Open","OnClick":"Button1Click"}}') and
    Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TMenuItem","parent":"mnuFile7",' +
    '"properties":{"Caption":"&Save"}}') and Has('Added MenuItem1: TMenuItem'), 'menu items added to a menu and an item');
  Comp := FormComponent(Unit1, 'mnuOpen7');
  CheckD((Comp is TMenuItem) and (TMenuItem(Comp).Parent = FormComponent(Unit1, 'mnuFile7')) and
    (TMenuItem(Comp).MenuIndex = 0) and (FormComponent(Unit1, 'MenuItem1') is TMenuItem) and
    (TMenuItem(FormComponent(Unit1, 'MenuItem1')).MenuIndex = 1), 'the items in their menus, in their order', '');
  Check(not Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TMenuItem","name":"mnuLost7"}') and
    Has('goes into a menu'), 'a menu item without a menu refused');
  Check(not Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TButton","parent":"MainMenu7"}') and
    Has('no container of controls'), 'a control in a menu refused');
  Check(Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TActionList","name":"ActionList7"}') and
    Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TAction","name":"actOpen7","parent":"ActionList7",' +
    '"properties":{"Caption":"Open","Category":"File"}}') and Has('Added actOpen7: TAction to ActionList7'),
    'an action added to an action list');
  Comp := FormComponent(Unit1, 'actOpen7');
  CheckD((Comp is TAction) and (TAction(Comp).ActionList = FormComponent(Unit1, 'ActionList7')),
    'the action in its list', '');
  Check(not Tool('form_add_component', '{"path":"Unit1.pas","class_name":"TAction","name":"actLost7"}') and
    Has('goes into an action list'), 'an action without a list refused');
  Check(Tool('compile_project', '{}') and Has('successfully'), 'the form with its menu items and action compiles');
  Check(UndoableTool('form_delete_component', '{"path":"Unit1.pas","component":"mnuOpen7"}', UT, UI) and
    Contains(UI, '"parent":"mnuFile7"') and Contains(UI, '"index":0') and RunUndo(UT, UI), 'a menu item deleted and made again');
  Comp := FormComponent(Unit1, 'mnuOpen7');
  CheckD((Comp is TMenuItem) and (TMenuItem(Comp).Parent = FormComponent(Unit1, 'mnuFile7')) and
    (TMenuItem(Comp).MenuIndex = 0), 'the item made again at its place', UI);
  Check(Tool('form_delete_component', '{"path":"Unit1.pas","component":"MainMenu7"}') and
    Tool('form_delete_component', '{"path":"Unit1.pas","component":"ActionList7"}') and
    Tool('form_list_components', '{"path":"Unit1.pas"}') and not Has('mnuOpen7') and not Has('actOpen7'),
    'the menu and the action list deleted with what they held');
  { the form's picture: a PNG; the unit shows the editor it showed before (RAD Studio shows the designer for it) }
  T := FTools.Find('form_screenshot');
  Input := TJson.Parse('{"path":"Unit1.pas"}');
  Res := TAiToolResult.Create;
  Ctx := TDirectContext.Create;
  try
    ShownBefore := FindModuleOf(Unit1).CurrentEditor;
    T.Execute(Ctx, Input, Res);
    Png := Base64Decode(Res.ImageData);
    CheckD((ShownBefore = nil) or ((FindModuleOf(Unit1).CurrentEditor as IUnknown) = (ShownBefore as IUnknown)),
      'the form''s picture: the unit shows its editor of before', '');
    CheckD(not Res.IsError and (Res.ImageMime = 'image/png') and (Copy(Png, 1, 4) = #$0089'PNG') and
      Contains(Res.Text, 'Form1'), 'the form''s picture', Res.Text);
  finally
    Ctx.Free;
    Res.Free;
    Input.Free;
  end;
  { a PNG named .jpg goes as what its bytes are }
  WriteFileBytes(FDir + 'shot.jpg', Png);
  CheckD(FileImage(FDir + 'shot.jpg', Image, Problem) and (Image.Mime = 'image/png'), 'a picture''s type from its bytes',
    Image.Mime + ' ' + Problem);
end;

{ the git tools on a repository made in the scratch project's folder (skipped without git.exe) }
procedure TSelfTest.TestGitTools;
var
  Exe: WideString;
  Dir, Output, Errors: string;
begin
  Exe := KitFindGitExe('');
  if Exe = '' then
  begin
    Say('git.exe not found: the git tools not checked');
    Exit;
  end;
  if FTools = nil then FTools := NewTools;
  Dir := IdeToUtf8(ExcludeTrailingPathDelimiter(FDir));
  KitRunGit(Exe, Dir, ['init', '-q'], Output, Errors, 30000, nil);
  KitRunGit(Exe, Dir, ['add', '.'], Output, Errors, 30000, nil);
  CheckD(KitRunGit(Exe, Dir, ['-c', 'user.name=AI Test', '-c', 'user.email=ai@test.invalid', 'commit', '-q', '-m',
    'First commit'], Output, Errors, 30000, nil) = 0, 'a scratch repository', Errors);
  Check(Tool('git_status', '{}') and Has('## '), 'git_status');
  Check(Tool('git_log', '{}') and Has('First commit'), 'git_log');
  Check(Tool('git_log', '{"path":"Unit1.pas","max_count":5}') and Has('First commit'), 'git_log of a file');
  Check(Tool('git_diff', '{"commit":"HEAD","stat":true}') and Has('Unit1.pas'), 'git_diff of a commit');
  Check(not Tool('git_log', '{"revision":"--all"}') and Has('may not begin'), 'git: no options from the model');
  { the changes: a new file staged and committed, a branch made and listed, a stash pushed and popped }
  KitRunGit(Exe, Dir, ['config', 'user.name', 'AI Test'], Output, Errors, 30000, nil);
  KitRunGit(Exe, Dir, ['config', 'user.email', 'ai@test.invalid'], Output, Errors, 30000, nil);
  WriteFileBytes(FDir + 'notes.txt', 'first'#13#10);
  Check(not Tool('git_commit', '{"message":"Nothing yet"}') and Has('Nothing is staged'), 'git_commit: nothing staged');
  Check(Tool('git_stage', '{"paths":["notes.txt"]}') and Has('A  notes.txt'), 'git_stage');
  Check(Tool('git_unstage', '{"paths":["notes.txt"]}') and Has('?? notes.txt'), 'git_unstage');
  Check(not Tool('git_stage', '{}') and Has('Name the paths'), 'git_stage: paths or all');
  Check(Tool('git_stage', '{"all":true}') and Tool('git_commit', '{"message":"Add the notes\n\nWhy: a test."}') and
    Has('Add the notes'), 'git_commit');
  Check(Tool('git_log', '{"max_count":1}') and Has('Add the notes'), 'git_commit: in the log');
  Check(Tool('git_branch', '{"action":"create","name":"ai-test"}') and Tool('git_branch', '{"action":"list"}') and
    Has('* ai-test'), 'git_branch: made and switched to');
  Check(not Tool('git_branch', '{"action":"switch","name":"--orphan"}') and Has('may not begin'),
    'git_branch: no options from the model');
  WriteFileBytes(FDir + 'notes.txt', 'second'#13#10);
  Check(Tool('git_stash', '{"action":"push","message":"wip notes"}') and
    (ReadFileBytes(FDir + 'notes.txt') = 'first'#13#10), 'git_stash: pushed');
  Check(Tool('git_stash', '{"action":"list"}') and Has('wip notes'), 'git_stash: listed');
  Check(Tool('git_stash', '{"action":"pop"}') and (ReadFileBytes(FDir + 'notes.txt') = 'second'#13#10),
    'git_stash: popped');
  Check(FTools.Find('git_branch').ReadsOnly(TJson.Parse('{"action":"list"}')) and
    (FTools.Find('git_commit').ApprovalKind(nil) = akGit), 'git: list reads, the changes are Git changes');
  DeleteFile(FDir + 'notes.txt');
end;

{ the line (1-based) of Text that holds Sub; 0 none }
function LineHolding(const Text, Sub: string): Integer;
var
  L: TStringList;
  I: Integer;
begin
  Result := 0;
  L := TStringList.Create;
  try
    L.Text := Text;
    for I := 0 to L.Count - 1 do
      if Pos(Sub, L[I]) > 0 then
      begin
        Result := I + 1;
        Exit;
      end;
  finally
    L.Free;
  end;
end;

{ D6 Studio's own tools (code insight, Error Insight, Rename, the Test Explorer); none in Delphi 6's IDE }
{ The IDE's commands: listed with their module, the harness's own left out, one run by the id the list gives (the main
  form's in Delphi 6, the Project Manager's in RAD Studio's 64-bit IDE), one the IDE does not have refused }
procedure TSelfTest.TestIdeCommands;
var
  Id: string;
  Lines: TStringList;
begin
  Check(Tool('list_ide_commands', '{"filter":"viewprjmgrcommand"}') and Has('.ViewPrjMgrCommand |'),
    'list_ide_commands');
  Lines := TStringList.Create;
  try
    Lines.Text := FText;
    if Lines.Count > 1 then Id := Copy(Lines[1], 1, Pos(' | ', Lines[1]) - 1) else Id := '';
  finally
    Lines.Free;
  end;
  Check(Tool('list_ide_commands', '{"module":"aiharness"}') and Has('No command matches'),
    'list_ide_commands: the harness''s own left out');
  Check((Id <> '') and Tool('run_ide_command', '{"id":"' + Id + '"}') and Has('Ran ' + Id), 'run_ide_command');
  Check(not Tool('run_ide_command', '{"id":"AppBuilder.NoSuchCommand"}') and Has('has no command'),
    'run_ide_command: one the IDE does not have');
end;

procedure TSelfTest.TestStudioTools;
var
  S: IKitStudioServices;
  E: IOTASourceEditor;
  Line: Integer;
  Place: string;
begin
  if FTools = nil then FTools := NewTools;
  if not StudioServices(S) then
  begin
    CheckD((FTools.Find('find_declaration') = nil) and (FTools.Find('run_tests') = nil),
      'no D6 Studio tools in this IDE', '');
    Exit;
  end;
  E := FindSourceEditor(FDir + 'Unit1.pas');
  if E = nil then E := OpenSourceEditor(FDir + 'Unit1.pas');
  Line := 0;
  if E <> nil then Line := LineHolding(EditorText(E), 'Form1: TForm1;');
  CheckD(Line > 0, 'the line of Form1', '');
  if Line = 0 then Exit;
  Place := Format('"path":"Unit1.pas","line":%d,"name":"TForm1"', [Line]);
  Check(Tool('find_declaration', '{' + Place + '}') and Has('Declared at Unit1.pas(') and Has('TForm1'),
    'find_declaration');
  Check(not Tool('find_declaration', '{"path":"Unit1.pas","line":1,"name":"NoSuchName"}') and Has('has no name'),
    'find_declaration: no such name on the line');
  Check(Tool('find_references', '{' + Place + '}') and Has('[declaration]') and Has('places'), 'find_references');
  Check(Tool('get_diagnostics', '{"path":"Unit1.pas"}') and Has('Unit1.pas'), 'get_diagnostics');
  Check(not Tool('get_diagnostics', '{"path":"Unit1.dfm"}') and Has('no unit, program or package'),
    'get_diagnostics: a form file');
  Check(not Tool('get_diagnostics', '{"path":"Unit1.inc"}') and Has('no unit, program or package'),
    'get_diagnostics: an include file');
  Check(not Tool('rename_symbol', '{' + Place + ',"new_name":"not a name"}'), 'rename_symbol: a bad name refused');
  Check(Tool('rename_symbol', '{' + Place + ',"new_name":"TMainForm"}') and Has('Refactorings view'),
    'rename_symbol: shown in the Refactorings view');
  CheckD(Contains(EditorText(E), 'TForm1 = class'), 'rename_symbol changes nothing itself', '');
  Check(not Tool('run_tests', '{}') and Has('no DUnit tests'), 'run_tests: a project without tests');
  { the scratch DUnit project (run.ps1): one test passes, one fails }
  Place := FDir + 'tests\TestProject1.dpr';
  if not FileExists(Place) then
  begin
    Say('no DUnit test project: run_tests not run');
    Exit;
  end;
  Check(Tool('open_project', '{"path":' + JPath(Place) + ',"add_to_group":true}'), 'the test project in the group');
  Check(Tool('run_tests', '{"project":' + JPath(Place) + '}') and Has('2 tests: 1 passed, 1 failed') and
    Has('passed ') and Has('TTestSample.TestPass') and Has('failed ') and Has('TTestSample.TestFail'),
    'run_tests: the results');
  Check(Tool('run_tests', '{"project":' + JPath(Place) + ',"test":"TTestSample.TestPass"}') and
    Has('1 tests: 1 passed, 0 failed'), 'run_tests: one test');
  Check(Tool('run_tests', '{"project":' + JPath(Place) + ',"test":"TestUnit1.TTestSample.TestPass"}') and
    Has('1 tests: 1 passed, 0 failed'), 'run_tests: one test by the name the results give');
  Check(Tool('run_tests', '{"project":' + JPath(Place) + ',"test":"TTestSample"}') and
    Has('2 tests: 1 passed, 1 failed') and not Has('not run'), 'run_tests: a class');
end;

{ D6 Studio's Android programs (IKitStudioAndroid): a scratch program of the Android platform added to the group as
  the active project -
  compile_project through D6 Studio's Android compiler, an error at its line, build_project's package, find_unit and
  search_code in its runtime; with AIHARNESS_SELFTEST_ANDROID (run.ps1 -Android) run_program on the device, alone and
  under the debugger to a breakpoint -, then the scratch project again }
procedure TSelfTest.TestAndroidTools;
const
  Src = 'program Droid1;'#13#10#13#10'uses'#13#10'  SysUtils;'#13#10#13#10'var'#13#10'  N: Integer;'#13#10#13#10 +
    'begin'#13#10'  N := 6 * 7;'#13#10'  Writeln(IntToStr(N));'#13#10'end.'#13#10;
  WriteLine = 11;            // the line of Writeln in Src
var
  S: IKitStudioAndroid;
  Dir, Dpr, Apk: string;
  I: Integer;
begin
  if FTools = nil then FTools := NewTools;
  if not StudioAndroid(S) or (S.AndroidRuntime = '') then
  begin
    Say('no Android programs in this IDE: their tools not checked');
    Exit;
  end;
  Dir := FDir + 'droid\';
  Dpr := Dir + 'Droid1.dpr';
  ForceDirectories(Dir);
  WriteFileBytes(Dpr, Src);
  WriteFileBytes(Dir + 'Droid1.dof', '[D6 Studio]'#13#10'Platform=Android'#13#10);
  DeleteFile(Dir + 'Droid1.apk');
  { in the group, which is not closed: D6 Studio would ask about its unsaved changes in a box of Windows' own }
  Check(Tool('open_project', '{"path":' + JPath(Dpr) + ',"add_to_group":true}') and (ActiveProject <> nil) and
    SameText(KitProjectFile(ActiveProject), Dpr), 'an Android program open');
  CheckD(AndroidProjectFile(Dpr, Apk) and SameText(ExtractFileExt(Apk), '.apk') and
    SameText(ProjectOutputFile(ActiveProject), Apk), 'an Android program''s output is its package', Apk);
  Check(Tool('compile_project', '{}') and Has('successfully') and Has('Android compiler'),
    'compile_project of an Android program');
  CheckD(not FileExists(Apk), 'compile_project leaves the Android program''s package alone', Apk);
  SetFileText(Dpr, StringReplace(Src, 'IntToStr', 'IntToStrX', []), feAnsi);
  Check(Tool('compile_project', '{}') and Has('failed') and Has(Format('Droid1.dpr(%d)', [WriteLine])) and
    Has('IntToStrX'), 'compile_project: the Android program''s error at its line');
  SetFileText(Dpr, Src, feAnsi);
  Check(Tool('build_project', '{}') and FileExists(Apk), 'build_project of an Android program writes its package');
  if GetEnvironmentVariable('AIHARNESS_SELFTEST_ANDROID') <> '' then
  begin
    Check(Tool('run_program', '{}') and Has('installed it on the device and started it'),
      'run_program: the Android program on the device');
    { run_program returns once the program started: its line comes a moment later }
    for I := 1 to 20 do
    begin
      if Tool('read_android_log', '{}') and Has(' D7      : 42') then Break;
      Sleep(500);
    end;
    Check(Has(' D7      : 42'), 'read_android_log: what the Android program wrote');
    Check(Tool('debug_breakpoint', Format('{"action":"add","path":"Droid1.dpr","line":%d}', [WriteLine])),
      'debug_breakpoint in the Android program');
    Check(Tool('run_program', '{"debug":true,"timeout_seconds":120}') and Has(Format('Droid1.dpr(%d)', [WriteLine])),
      'run_program: the Android program under the debugger stops at the breakpoint');
    Check(Tool('debug_state', '{}') and Has('is stopped'), 'debug_state of the Android program');
    Check(Tool('debug_evaluate', '{"expression":"N"}') and Has('42'), 'debug_evaluate in the Android program');
    Check(Tool('debug_control', '{"action":"reset","timeout_seconds":60}') and Has('The program ended'),
      'debug_control reset of the Android program');
    Check(Tool('debug_breakpoint', Format('{"action":"remove","path":"Droid1.dpr","line":%d}', [WriteLine])),
      'debug_breakpoint removed from the Android program');
  end;
  if S.AndroidGuide <> '' then
  begin
    Check(Tool('read_android_guide', '{}') and Has('## The language') and not Has('Delphi 7 evaluates'),
      'read_android_guide: the headings');
    Check(Tool('read_android_guide', '{"section":"not available"}') and Has('### What is not available') and
      Has('asm') and not Has('### Unlike Delphi 7'), 'read_android_guide: a section to the next heading');
    Check(not Tool('read_android_guide', '{"section":"no such heading"}') and Has('has no section'),
      'read_android_guide: a section not there');
  end
  else Say('the guide to Android programs is not installed: read_android_guide not checked');
  Check(Tool('find_unit', '{"unit":"StdCtrls"}') and Has(IdeToUtf8(IncludeTrailingPathDelimiter(S.AndroidRuntime))),
    'find_unit: the Android runtime''s unit');
  Check(Tool('search_code', '{"text":"TComboBox = class","scope":"library"}') and Has('StdCtrls.pas'),
    'search_code library: the Android runtime');
  Check(Tool('save_files', '{}') or Has('None of these'), 'save_files after the Android program');
  Check(Tool('open_project', '{"path":' + JPath(FDir + 'Project1.dpr') + '}') and (ActiveProject <> nil) and
    SameText(KitProjectFile(ActiveProject), FDir + 'Project1.dpr'), 'the scratch project active again');
end;

{ A turn of the scripted backend's (an edit of Unit1.pas, allowed) told to the assistant's window as it happens: the
  work strip while it runs, the change's row with its lines once it is made, the suggestions gone; the unit's text put
  back afterwards }
procedure TSelfTest.TestTranscriptTurn;
var
  S: TAiSession;
  Ap: TYesApprover;
  V: TAiBlockView;
  Row: TAiViewBlock;
  E: IOTASourceEditor;
  Before: string;
  WasWorking: Boolean;
begin
  E := OpenSourceEditor(FDir + 'Unit1.pas');
  if E = nil then Exit;
  Before := EditorText(E);
  V := NewChat.Transcript;
  Ap := TYesApprover.Create;
  S := ScriptSession(1);
  try
    S.Approver := Ap;
    S.OnEvent := AiChatWindow.SessionEvent;
    S.Send('Mark the unit as the assistant''s.', IdeContext);
    { the turn's first events: the strip is there, Stop enabled beside Send }
    KitPause(300);
    AiChatWindow.aStop.Update;
    WasWorking := (V.Working and AiChatWindow.StopButton.Visible and AiChatWindow.aStop.Enabled and
      AiChatWindow.SendButton.Visible) or not S.Busy;
    WaitSession(S);
    Row := FindBlock(V, 'edit_file');
    CheckD(WasWorking and not V.Working, 'transcript: the work strip while a turn runs, gone after it', '');
    AiChatWindow.aStop.Update;
    CheckD(AiChatWindow.SendButton.Visible and AiChatWindow.StopButton.Visible and not AiChatWindow.aStop.Enabled,
      'composer: Stop still there after a turn, disabled, beside Send', '');
    CheckD((Row <> nil) and (Row.Glyph = kyOk) and Row.Expanded and (Row.Body.ParaCount >= 2) and
      (Pos('+1', WideToUtf8(Row.Header.Text)) > 0) and (FindBlock(V, 'welcome') = nil),
      'transcript: a change made in a turn shows its lines', RowDetail(V, Row));
  finally
    S.Free;
    Ap.Free;
  end;
  RestoreText(E, Before);
end;

type
  { Clicks button Index of the change the assistant's window asks about, once its row shows it, as the mouse clicks
    (ApproveInline waits in a loop of its own, under the test's code: a timer of the test acts there); Seen: the row's
    lines then. A click the row has not taken by the next tick (it moved meanwhile) is made again }
  TInlineClicker = class(TTimedAction)
  protected
    procedure Tick(Sender: TObject); override;
  public
    Index: Integer;
    Call: string;         // the call whose row asks ('': edit_file)
    Clicked: Boolean;
    Clicks: Integer;
    OneLine: Boolean;     // the row's buttons on one line, when it was seen
    Seen: string;
    Picture: string;      // the view's picture of that name taken first (TKitSelfTest.ViewPicture; '' none)
  end;

procedure TInlineClicker.Tick(Sender: TObject);
var
  B: TAiViewBlock;
  Pt: TPoint;
begin
  if AiChatWindow = nil then Exit;
  if Call = '' then B := FindBlock(AiChatWindow.Transcript, 'edit_file')
  else B := FindBlock(AiChatWindow.Transcript, Call);
  if (B = nil) or (B.Glyph <> kyAsk) or (B.ButtonCount <= Index) then Exit;
  Seen := WideToUtf8(B.Body.Text);
  OneLine := B.ButtonRect(0).Top = B.ButtonRect(B.ButtonCount - 1).Top;
  if Picture <> '' then
  begin
    Timer.Enabled := False;
    AiChatWindow.Transcript.ScrollToEnd;
    Test.ViewPicture(Picture);
  end;
  if ClickBlockButton(AiChatWindow.Transcript, B, Index, Pt) then
  begin
    Clicked := True;
    Inc(Clicks);
  end;
end;

{ The scripted edit of Unit1.pas asked about in the transcript (the window's approver): Allow clicked in the call's
  row, which showed the lines first - the edit made; then Deny with a reason typed in the input box - the reason goes to
  the model, the box emptied. The unit's text put back }
procedure TSelfTest.TestInlineApproval;
var
  S: TAiSession;
  V: TAiBlockView;
  Row: TAiViewBlock;
  E: IOTASourceEditor;
  Clicker: TInlineClicker;
  Before, After, Got: string;
  Pass: Integer;
begin
  E := OpenSourceEditor(FDir + 'Unit1.pas');
  if E = nil then Exit;
  Before := EditorText(E);
  for Pass := 0 to 1 do
  begin
    V := NewChat.Transcript;
    if Pass = 1 then AiChatWindow.Input.Text := 'Not in this unit';
    S := ScriptSession(1);
    Clicker := TInlineClicker.Create(50);
    try
      if Pass = 0 then Clicker.Index := 0 else Clicker.Index := 2;
      S.Approver := AiChatWindow.Approver;
      S.OnEvent := AiChatWindow.SessionEvent;
      S.Send('Mark the unit as the assistant''s.', IdeContext);
      WaitSession(S);
      Clicker.Timer.Enabled := False;
      Row := FindBlock(V, 'edit_file');
      After := EditorText(E);
      if Pass = 0 then
      begin
        CheckD(Clicker.Clicked and (Pos('+ // AI harness self-test (by the assistant)', Clicker.Seen) > 0),
          'transcript: a change asked about in its row, its lines shown', Clicker.Seen);
        CheckD((Row <> nil) and (Row.Glyph = kyOk) and (Row.ButtonCount = 0) and (After <> Before) and
          (Pos('(by the assistant)', After) > 0), 'transcript: Allow clicked in the row makes the change',
          RowDetail(V, Row));
      end
      else
      begin
        Got := FirstResultText(S);
        CheckD(Clicker.Clicked and (Pos('(by the assistant)', After) = 0) and (Pos('Not in this unit', Got) > 0) and
          (AiChatWindow.Input.GetTextLen = 0) and (Row <> nil) and (Row.Glyph = kyFailed),
          'transcript: Deny clicked in the row, the input box''s text the reason', Got + ' | ' + RowDetail(V, Row));
      end;
      { the turn ended in the window: its status line's links enabled again at once, with no update asked for }
      CheckD(AiChatWindow.aModel.Enabled and AiChatWindow.aMode.Enabled,
        'composer: the links enabled again when a turn ends', Format('mode %d, model %d',
        [Ord(AiChatWindow.aMode.Enabled), Ord(AiChatWindow.aModel.Enabled)]));
    finally
      Clicker.Free;
      S.Free;
    end;
    RestoreText(E, Before);
  end;
end;

{ The project's hooks (AiCommandTools.RunHooks): afterSave after save_files - not while the settings file is untrusted,
  then for the unit saved, its path in $FILE -; a failing beforeCommit stops git_commit; a failing afterTurn hook sends
  the model its output after a scripted turn's edit, and the turn goes on. The settings file, its trust, the log and
  the unit's text put back }
procedure TSelfTest.TestHooks;
var
  F, Log, Before, Got: string;
  E: IOTASourceEditor;
  S: TAiSession;
  Ap: TYesApprover;
  I: Integer;
  Told: Boolean;
  Row: TAiViewBlock;
  Pt: TPoint;
begin
  if FTools = nil then FTools := NewTools;
  F := ProjectSettingsFile(FDir);
  Log := FDir + 'hooks.log';
  DeleteFile(Log);
  E := OpenSourceEditor(FDir + 'Unit1.pas');
  if E = nil then Exit;
  Before := EditorText(E);
  ForceDirectories(ExtractFileDir(F));
  WriteFileBytes(F, '{"hooks":{"afterSave":[{"files":"*.pas","command":"echo saved $FILE>>hooks.log"}],' +
    '"beforeCommit":["echo the checks failed & exit /b 3"],"afterTurn":["echo turn>>hooks.log & exit /b 1"]}}');
  TrustSettings(F, False);
  RestoreText(E, Before + '{ hooks }'#13#10);
  Check(Tool('save_files', '{}') and not FileExists(Log), 'hooks: an untrusted file runs none');
  TrustSettings(F, True);
  RestoreText(E, Before);
  Check(Tool('save_files', '{}') and FileExists(Log) and (Pos('saved', ReadFileBytes(Log)) > 0) and
    (Pos('Unit1.pas', ReadFileBytes(Log)) > 0), 'hooks: afterSave for the unit saved');
  if KitFindGitExe('') <> '' then
    Check(Tool('git_stage', '{"paths":["hooks.log"]}') and not Tool('git_commit', '{"message":"Never"}') and
      Has('Nothing was committed') and Has('the checks failed') and Tool('git_unstage', '{"all":true}'),
      'hooks: a failing beforeCommit stops the commit');
  { afterTurn: the scripted edit, the hook fails, the model gets its output }
  S := ScriptSession(1);
  Ap := TYesApprover.Create;
  try
    ApplySessionSettings(S, 1);
    S.CheckCode := False;
    S.Approver := Ap;
    S.Send('Mark the unit.', '');
    WaitSession(S);
    Told := False;
    for I := 0 to S.Conversation.Count - 1 do
      if (S.Conversation[I].Role = arUser) and (Pos(HookCheckOpen, S.Conversation[I].Text) > 0) then Told := True;
    Got := ReadFileBytes(Log);
    CheckD(Told and (Pos('turn', Got) > 0), 'hooks: a failing afterTurn hook goes to the model', Got);
  finally
    S.Free;
    Ap.Free;
  end;
  RestoreText(E, Before);
  { the question of trust in the transcript: a file that changed is asked about, Trust This File clicked trusts it }
  WriteFileBytes(F, '{"commands":{"allow":["build.bat"]}}');
  NewChat;
  AiChatWindow.AskSettingsTrust;
  Row := FindBlock(AiChatWindow.Transcript, 'trust:' + F);
  CheckD((Row <> nil) and (Row.ButtonCount = 2) and (Pos('build.bat', WideToUtf8(Row.Body.Text)) > 0) and
    ClickBlockButton(AiChatWindow.Transcript, Row, 0, Pt) and SettingsTrusted(F) and (Row.ButtonCount = 0),
    'trust: asked in the transcript, Trust This File clicked', Got);
  TrustSettings(F, False);
  DeleteFile(F);
  RemoveDir(ExtractFileDir(F));
  DeleteFile(Log);
end;

{ remember (AiCodeTools): two notes in the project's AGENTS.md, made for the first, under one section; the project's
  instructions then hold them. /init among the commands. The file removed }
procedure TSelfTest.TestRemember;
var
  F, Text, Prompt: string;
  Files: TStringList;
  L: TObjectList;
begin
  if FTools = nil then FTools := NewTools;
  F := FDir + 'AGENTS.md';
  DeleteFile(F);
  Check(Tool('remember', '{"note":"Build with build.bat."}') and FileExists(F), 'remember: AGENTS.md made');
  Check(Tool('remember', '{"note":"Keep the units short."}'), 'remember: a second note');
  Text := ReadFileBytes(F);
  CheckD((Pos('## Notes', Text) > 0) and (Pos('- Build with build.bat.', Text) > 0) and
    (Pos('- Keep the units short.', Text) > Pos('- Build with build.bat.', Text)), 'remember: the notes in order', Text);
  Files := TStringList.Create;
  try
    Prompt := ProjectSystemPrompt(Files);
    CheckD((Pos('Keep the units short.', Prompt) > 0) and (Files.IndexOf(F) >= 0),
      'remember: the next message''s instructions hold it', Files.Text);
  finally
    Files.Free;
  end;
  L := TObjectList.Create(True);
  try
    ListCommands(FDir + 'Project1.dpr', L);
    Check(FindCommand(L, CmdInit) <> nil, '/init among the commands');
  finally
    L.Free;
  end;
  DeleteFile(F);
end;

{ The project's own tools (AiCommandTools' TProjectTool): none from an untrusted settings file; trusted, in the tool
  list - one of the assistant's names left out with a problem -, run with its parameter in quotes, a value it does not
  allow refused, gone with the file. Skills: listed in the system prompt, read by use_skill. The files removed }
procedure TSelfTest.TestOwnTools;
var
  F, Skill, Prompt: string;
  Problems: TStringList;
begin
  if FTools = nil then FTools := NewTools;
  F := ProjectSettingsFile(FDir);
  ForceDirectories(ExtractFileDir(F));
  WriteFileBytes(F, '{"tools":{"greet":{"description":"Greets.","command":"echo hello $WHO",' +
    '"parameters":{"who":{"description":"Whom","values":["world","you"]}}},"read_file":{"command":"echo no"}}}');
  Problems := TStringList.Create;
  try
    TrustSettings(F, False);
    UpdateProjectTools(FTools, Problems);
    Check(FTools.Find('greet') = nil, 'project tools: none from an untrusted file');
    TrustSettings(F, True);
    UpdateProjectTools(FTools, Problems);
    CheckD((FTools.Find('greet') <> nil) and (Problems.Count = 1) and (Pos('read_file', Problems[0]) > 0),
      'project tools: added, one of the assistant''s names left out', Problems.Text);
    Check(Tool('greet', '{"who":"world"}') and Has('exit code 0') and Has('hello "world"'),
      'project tools: run with its parameter');
    Check(not Tool('greet', '{"who":"them"}') and Has('must be one of'), 'project tools: a value not allowed');
    TrustSettings(F, False);
    DeleteFile(F);
    UpdateProjectTools(FTools, nil);
    Check(FTools.Find('greet') = nil, 'project tools: gone with the file');
  finally
    Problems.Free;
  end;
  Skill := FDir + ProjectHarnessFolder + '\skills\naming.md';
  ForceDirectories(ExtractFileDir(Skill));
  WriteFileBytes(Skill, '---'#10'description: How units are named'#10'---'#10'Prefix every unit with Xy.');
  Prompt := ProjectSystemPrompt(nil);
  Check(Pos('naming: How units are named', Prompt) > 0, 'skills: listed in the system prompt');
  Check(Tool('use_skill', '{"name":"naming"}') and Has('Prefix every unit with Xy.'), 'skills: use_skill reads one');
  Check(not Tool('use_skill', '{"name":"nosuch"}') and Has('naming'), 'skills: an unknown one names the others');
  DeleteFile(Skill);
  RemoveDir(ExtractFileDir(Skill));
  RemoveDir(ExtractFileDir(F));
end;

{ the last card of the user's in the transcript, nil none }
function LastUserCard(V: TAiBlockView): TAiViewBlock;
var
  I: Integer;
begin
  for I := V.BlockCount - 1 downto 0 do
  begin
    Result := V.GetBlock(I);
    if Result.Data = 'user' then Exit;
  end;
  Result := nil;
end;

{ a message sent while the assistant works (AiChatWin.SendWhileBusy): its card at once, given to the model with the
  round's results - the card then standing for that message -; one the turn did not take, as it was stopped, back in
  the message box and its card gone. The chat's own session again afterwards }
procedure TSelfTest.TestSendWhileBusy;
var
  S: TAiSession;
  Card: TAiViewBlock;
  M: TAiMessage;
begin
  NewChat;
  S := ScriptSession(0);
  AiChatWindow.UseSession(S);
  AiChatWindow.UseHistory(TAiInputHistory.Create(FDir + 'history.json'));
  try
    S.Send('Read the unit.', '');
    Check(AiChatWindow.SendText('And say which form it holds.'), 'while busy: sent');
    Card := LastUserCard(AiChatWindow.Transcript);
    Check((Card <> nil) and (Card.Tag = -1), 'while busy: its card at once');
    WaitSession(S);
    M := S.Conversation[2];
    CheckD((M.Count >= 2) and (M[0].Kind = abToolResult) and (M[M.Count - 1].Text = 'And say which form it holds.') and
      (Card.Tag = 2), 'while busy: with the round''s results, its card the message''s', IntToStr(Card.Tag));
    Card := FindBlock(AiChatWindow.Transcript, 'turn');
    CheckD((Card <> nil) and (Pos(' in, ', WideToUtf8(Card.Body.Text)) > 0) and (S.Conversation.Last.Turn.Seconds > 0) and
      (S.Conversation.Last.Turn.InTokens + S.Conversation.Last.Turn.CachedTokens > 0),
      'turn: its figures under the answer, kept with it',
      WideToUtf8(Card.Body.Text));
    AiChatWindow.Input.Clear;
    S.Send('Read it again.', '');
    AiChatWindow.SendText('Never mind.');
    S.Cancel;
    WaitSession(S);
    Card := LastUserCard(AiChatWindow.Transcript);
    CheckD((Pos('Never mind.', AiChatWindow.Input.Text) > 0) and ((Card = nil) or
      (Pos('Never mind', WideToUtf8(Card.Body.Text)) = 0)), 'while busy: not taken, back in the message box',
      AiChatWindow.Input.Text);
    AiChatWindow.Input.Clear;
  finally
    NewChat;
    AiChatWindow.UseSession(NewSession);
    AiChatWindow.UseHistory(TAiInputHistory.Create(HistoryFile));
    DeleteFile(FDir + 'history.json');
  end;
end;

{ /help alone: the guide in the transcript - its topics' headings -, nothing sent to the model }
procedure TSelfTest.TestHelp;
var
  W: TAiChatWindow;
  I, Before: Integer;
  Found: Boolean;
begin
  W := NewChat;
  if W.Session <> nil then Before := W.Session.Conversation.Count else Before := 0;
  Check(W.SendText('/help'), 'help: /help taken');
  Found := False;
  for I := 0 to W.Transcript.BlockCount - 1 do
    if Pos('AI Assistant Settings dialog box', WideToUtf8(W.Transcript.GetBlock(I).Body.Text)) > 0 then Found := True;
  CheckD(Found and ((W.Session = nil) or (W.Session.Conversation.Count = Before)) and
    ((W.Session = nil) or not W.Session.Busy), 'help: the guide shown, nothing sent', IntToStr(W.Transcript.BlockCount));
end;

{ Find in the conversation (Ctrl+F's bar over a reopened chat): the matches counted, any case, the current one
  selected; Next goes round them all and opens the folded row of the tools whose result holds one; Esc closes the bar
  and takes the marks away }
procedure TSelfTest.TestFind;
var
  F, Count: string;
  C: TAiConversation;
  B: TAiBlock;
  V: TAiBlockView;
  W: TAiChatWindow;
  Tools, Table: TAiViewBlock;
  I, N: Integer;
  Key: Word;
begin
  F := FDir + 'find-chat.json';
  C := TAiConversation.Create;
  try
    C.Add(TAiMessage.Create(arUser));
    C.Last.AddText('Where is the needle?');
    C.Add(TAiMessage.Create(arAssistant));
    C.Last.AddText('I will look.');
    B := TAiBlock.Create(abToolCall);
    B.Id := 'call_find';
    B.Name := 'read_file';
    B.InputText := '{"path":"Unit1.pas"}';
    B.Input := TJson.Parse(B.InputText);
    C.Last.Add(B);
    C.Add(TAiMessage.Create(arUser));
    C.Last.AddToolResult('call_find', 'line 1'#10'a NEEDLE in the result'#10'line 3', False);
    C.Add(TAiMessage.Create(arAssistant));
    C.Last.AddText('The Needle is in Unit1.pas.'#10#10'| File | Holds |'#10'|---|---|'#10'| Unit1.pas | a **needle** |'#10 +
      #10'Done.');
    WriteTestChat(F, 'Find', C);
  finally
    C.Free;
  end;
  W := NewChat;
  V := W.Transcript;
  W.OpenChat(F);
  DeleteFile(F);
  Table := FindBlock(V, 'table');
  CheckD((Table <> nil) and (Table.Columns = 2) and (Table.HeaderRows = 1) and (Table.CellCount = 4) and
    (WideToUtf8(Table.Cell(3).Text) = 'a needle') and (FindBlock(V, 'answer') <> nil),
    'table: an answer''s table drawn as one, its header, its cells', '');
  Tools := FindBlock(V, 'tools');
  if Tools <> nil then Tools.Expanded := False;
  W.aFind.Execute;
  W.FindEdit.Text := 'needle';
  N := V.FindCount;
  Count := W.FindCountLabel.Caption;
  CheckD(W.FindPanel.Visible and (N >= 4) and (Count = Format('1 of %d', [N])) and
    SameText(WideToUtf8(V.SelectedText), 'needle'), 'find: the matches counted, any case, the first selected', Count);
  for I := 1 to N do W.aFindNext.Execute;
  CheckD(V.FindIndex = 0, 'find: Next goes round them all', IntToStr(V.FindIndex));
  CheckD((Tools <> nil) and Tools.Expanded, 'find: a match in a folded row opens it', '');
  Key := VK_ESCAPE;
  W.FindEditKeyDown(W.FindEdit, Key, []);
  CheckD(not W.FindPanel.Visible and (V.FindCount = 0), 'find: Esc closes the bar, the marks go', '');
end;

{ the next message's attachments as chips above the input box: a picture and a file named with @ each a chip with its
  size; the file's x takes its name out of the message, the picture's takes it away, and the strip goes }
procedure TSelfTest.TestChips;
var
  W: TAiChatWindow;
  B: TBitmap;
  Image: TAiImage;
  Problem, Caps: string;
  Row: TAiViewBlock;
  Pt: TPoint;
  I: Integer;
begin
  W := NewChat;
  W.Input.Clear;
  B := TBitmap.Create;
  try
    B.Width := 64;
    B.Height := 48;
    if not BitmapImage(B, Image, Problem) then Exit;
  finally
    B.Free;
  end;
  W.AddPicture(Image);
  W.Input.Text := 'Look at @Unit1.pas please';
  Row := FindBlock(W.Chips, 'attachments');
  Caps := '';
  if Row <> nil then
    for I := 0 to Row.ButtonCount - 1 do Caps := Caps + WideToUtf8(Row.ButtonCaption(I)) + '|';
  CheckD(W.Chips.Visible and (Row <> nil) and (Row.ButtonCount = 2) and (Pos('Picture 64 x 48', Caps) = 1) and
    (Pos('Unit1.pas' + IdeToUtf8(KitDot), Caps) > 0) and ((Pos(' KB', Caps) > 0) or (Pos(' bytes', Caps) > 0)),
    'chips: a picture and a file named with @', Caps);
  CheckD((Row <> nil) and ClickBlockButton(W.Chips, Row, 1, Pt) and (W.Input.Text = 'Look at please'),
    'chips: the file''s x takes its name out of the message', W.Input.Text);
  Row := FindBlock(W.Chips, 'attachments');
  CheckD((Row <> nil) and (Row.ButtonCount = 1) and ClickBlockButton(W.Chips, Row, 0, Pt) and not W.Chips.Visible,
    'chips: the picture''s x takes it away, the strip goes', IntToStr(W.Chips.BlockCount));
  W.Input.Clear;
end;

{ the message box's history (AiHistory, a scratch file): Up on the box's first line the message sent last, again the
  one before, Down back to the text typed; an edit ends the walk. The user's own history again afterwards }
procedure TSelfTest.TestComposerHistory;
var
  W: TAiChatWindow;
  H: TAiInputHistory;

  procedure Press(Key: Word);
  begin
    W.InputKeyDown(W.Input, Key, []);
  end;

begin
  W := NewChat;
  H := TAiInputHistory.Create(FDir + 'history.json');
  H.Add('First message');
  H.Add('Second message');
  W.UseHistory(H);
  try
    CheckD(W.Input.ClientHeight >= 2 * KitTextHeight(W.Input.Font), 'composer: the input box at least two lines high',
      Format('%d x %d', [W.Input.ClientWidth, W.Input.ClientHeight]));
    W.Input.Text := 'typed';
    W.Input.SelStart := 0;
    Press(VK_UP);
    CheckD(W.Input.Text = 'Second message', 'history: Up shows the message sent last', W.Input.Text);
    Press(VK_UP);
    CheckD(W.Input.Text = 'First message', 'history: Up again, the one before', Format('%s (the box %d x %d, the ' +
      'caret''s line %d of %d)', [W.Input.Text, W.Input.Width, W.Input.Height,
      SendMessage(W.Input.Handle, EM_LINEFROMCHAR, WPARAM(-1), 0), SendMessage(W.Input.Handle, EM_GETLINECOUNT, 0, 0)]));
    Press(VK_DOWN);
    Press(VK_DOWN);
    CheckD(W.Input.Text = 'typed', 'history: Down back to the text typed', W.Input.Text);
    Press(VK_UP);
    W.Input.SelText := ' changed';
    Press(VK_DOWN);
    CheckD(Pos('changed', W.Input.Text) > 0, 'history: an edit ends the walk', W.Input.Text);
    W.Input.Clear;
  finally
    W.UseHistory(TAiInputHistory.Create(HistoryFile));
    DeleteFile(FDir + 'history.json');
  end;
end;

{ A search of the provider's web_search in a reopened chat: shown as the harness's calls are, its row's header saying
  what it was, finished with the result's summary }
procedure TSelfTest.TestServerBlocks;
var
  Turn: TAiViewBlock;
  C: TAiConversation;
  B: TAiBlock;
  V: TAiBlockView;
  Row: TAiViewBlock;
  F, Detail: string;
begin
  F := FDir + 'search-chat.json';
  C := TAiConversation.Create;
  try
    C.Add(TAiMessage.Create(arUser));
    C.Last.AddText('What does TList hold?');
    C.Add(TAiMessage.Create(arAssistant));
    B := TAiBlock.Create(abServerCall);
    B.Id := 'srvtoolu_1';
    B.Name := 'web_search';
    B.Text := 'delphi 6 tlist';
    C.Last.Add(B);
    B := TAiBlock.Create(abServerResult);
    B.Id := 'srvtoolu_1';
    B.Text := 'TList - https://docwiki.example/TList'#10;
    B.Summary := '1 results';
    C.Last.Add(B);
    C.Last.AddText('Pointers.');
    C.Last.Model := 'claude-sonnet-5-5';
    C.Last.Turn.Seconds := 125;
    C.Last.Turn.InTokens := 1200;
    C.Last.Turn.CachedTokens := 47600;
    C.Last.Turn.OutTokens := 1100;
    C.Last.Turn.Cost := 0.06;
    WriteTestChat(F, 'Search', C);
  finally
    C.Free;
  end;
  V := NewChat.Transcript;
  AiChatWindow.OpenChat(F);
  Row := FindBlock(V, 'tools');
  Detail := '';
  if Row <> nil then Detail := WideToUtf8(Row.Header.Text);
  CheckD((Row <> nil) and (Row.ChildCount = 1) and (Detail = 'Searched the web once') and (Row.Glyph = kyOk) and
    (Pos('1 results', WideToUtf8(Row.Children[0].Header.Text)) > 0) and
    (Pos('delphi 6 tlist', WideToUtf8(Row.Children[0].Header.Text)) > 0),
    'transcript: a search of the provider''s shown as a call', Detail);
  Turn := FindBlock(V, 'turn');
  if Turn <> nil then Detail := WideToUtf8(Turn.Body.Text) else Detail := '';
  CheckD(Detail = IdeToUtf8('2 min 5 s' + KitDot + '1.2k in, 1.1k out, 47.6k cached'),
    'turn: a reopened chat''s figures under its answer', Detail);
  DeleteFile(F);
end;

{ run_command (AiCommandTools): its output and exit code, the time limit, a command the project's rules deny; then the
  scripted call asked about (a command's kind), Always Allow in This Project clicked in its row - the command written
  into the project's .d7ai\settings.json -, and the same call again run without asking. The settings file removed }
procedure TSelfTest.TestCommandTool;
var
  S: TAiSession;
  Ap: TYesApprover;
  Clicker: TInlineClicker;
  F, Enc8: string;
  Enc: TKitFileEncoding;
begin
  if FTools = nil then FTools := NewTools;
  F := ProjectSettingsFile(FDir);
  DeleteFile(F);
  Check(Tool('run_command', '{"command":"echo hello from cmd"}') and Has('exit code 0') and Has('hello from cmd'),
    'run_command: output and exit code');
  Check(Tool('run_command', '{"command":"exit /b 3"}') and Has('exit code 3'), 'run_command: an exit code');
  Check(Tool('run_command', '{"command":"ping -n 6 127.0.0.1 >nul","timeout_seconds":1}') and
    Has('did not end within 1 seconds'), 'run_command: the time limit');
  Check(not Tool('run_command', '{"command":"echo x","folder":"no such folder"}') and Has('There is no folder'),
    'run_command: a folder that is not there');
  ForceDirectories(ExtractFileDir(F));
  WriteFileBytes(F, '{"commands":{"deny":["del *"]}}');
  Check(not Tool('run_command', '{"command":"echo x & del nothing.txt"}') and Has('Refused'),
    'run_command: a command the project''s rules deny');
  DeleteFile(F);
  { asked as a command }
  S := ScriptSession(7);
  Ap := TYesApprover.Create;
  try
    S.Approver := Ap;
    S.Send('Run it.', '');
    WaitSession(S);
    CheckD((Ap.Asked = 1) and (Ap.LastKind = akCommand) and (Pos('scripted command', FirstResultText(S)) > 0),
      'run_command: asked about as a command', FirstResultText(S));
  finally
    S.Free;
    Ap.Free;
  end;
  { Always Allow in This Project, clicked in the call's row }
  NewChat;
  S := ScriptSession(7);
  Clicker := TInlineClicker.Create(50);
  try
    Clicker.Call := 'run_command';
    Clicker.Index := 1;
    S.Approver := AiChatWindow.Approver;
    S.OnEvent := AiChatWindow.SessionEvent;
    S.Send('Run it.', IdeContext);
    WaitSession(S);
    Clicker.Timer.Enabled := False;
    if FileExists(F) then Enc8 := ReadTextFile(F, Enc) else Enc8 := '';
    CheckD(Clicker.Clicked and (Pos('"echo scripted command"', Enc8) > 0) and
      (Pos('scripted command', FirstResultText(S)) > 0), 'run_command: Always Allow in This Project remembers it',
      Enc8 + ' | ' + FirstResultText(S));
  finally
    Clicker.Free;
    S.Free;
  end;
  { allowed by the rule now: nobody asked }
  S := ScriptSession(7);
  Ap := TYesApprover.Create;
  try
    S.Approver := Ap;
    S.Send('Run it.', '');
    WaitSession(S);
    CheckD((Ap.Asked = 0) and (Pos('scripted command', FirstResultText(S)) > 0),
      'run_command: a command the rules allow runs without asking', FirstResultText(S));
  finally
    S.Free;
    Ap.Free;
  end;
  DeleteFile(F);
  RemoveDir(ExtractFileDir(F));
end;

{ Sub-agents (run_agents of AiAgents): two that read Unit1.pas at the same time - each a row under the call's with its
  own call under it, their answers the call's result -; then one that edits the unit, its change asked about in its
  row under the agent's and allowed there - made, and in the chat's checkpoints. The unit's text put back }
procedure TSelfTest.TestAgents;
var
  S: TAiSession;
  V: TAiBlockView;
  Call: TAiViewBlock;
  E: IOTASourceEditor;
  Clicker: TInlineClicker;
  Before, Got: string;
begin
  E := OpenSourceEditor(FDir + 'Unit1.pas');
  if E = nil then Exit;
  Before := EditorText(E);
  V := NewChat.Transcript;
  S := ScriptSession(4);
  try
    S.Approver := AiChatWindow.Approver;
    S.OnEvent := AiChatWindow.SessionEvent;
    S.Send('Read the unit twice.', IdeContext);
    WaitSession(S);
    Got := FirstResultText(S);
    CheckD((S.LastResult = atrDone) and (Pos('Agent 1 (Read the unit), done', Got) > 0) and
      (Pos('Agent 2 (Read it too), done', Got) > 0) and (Pos('The unit declares TForm1.', Got) > 0),
      'agents: two sub-agents ran, their answers the call''s result', Got);
    Call := FindBlock(V, RunAgentsToolName);
    CheckD((Call <> nil) and (Call.Glyph = kyOk) and (AgentRows(Call, '') = 2) and (AgentRows(Call, 'read_file') = 2),
      'agents: each a row under the call''s, its own call under it', RowDetail(V, Call));
    CheckD(S.TotalUsage.InputTokens > 300, 'agents: their usage counted to the chat''s',
      IntToStr(S.TotalUsage.InputTokens));
  finally
    S.Free;
  end;
  { an agent's change, asked about in its row and allowed there }
  V := NewChat.Transcript;
  S := ScriptSession(5);
  TScriptBackend(S.Backend).ChildMode := 1;
  Clicker := TInlineClicker.Create(50);
  try
    Clicker.Index := 0;
    S.Approver := AiChatWindow.Approver;
    S.OnEvent := AiChatWindow.SessionEvent;
    S.Files := NewTextAccess;
    S.Send('Mark the unit through an agent.', IdeContext);
    WaitSession(S);
    Clicker.Timer.Enabled := False;
    if Clicker.Clicks > 1 then Say(Format('NOTE agents: Allow clicked %d times', [Clicker.Clicks]));
    Got := EditorText(E);
    CheckD(Clicker.Clicked and (Pos('(by the assistant)', Got) > 0) and (S.Checkpoints.Count > 0),
      'agents: a sub-agent''s change asked about in its row, made, in the chat''s checkpoints',
      Format('clicks %d | ', [Clicker.Clicks]) + Clicker.Seen + ' | ' + RowDetail(V, FindBlock(V, 'agent')));
  finally
    Clicker.Free;
    S.Free;
  end;
  RestoreText(E, Before);
end;
{ The assistant's question (ask_user, the scripted mode 6) in the row of its call: an answer clicked goes to the model;
  then an answer of the user's own, written in the input box, with Other - the box emptied. The chat has the tool, a
  sub-agent does not }
procedure TSelfTest.TestAsk;
var
  S: TAiSession;
  V: TAiBlockView;
  Clicker: TInlineClicker;
  L, Chat: TAiToolList;
  Got, Detail: string;
  Pass: Integer;
begin
  for Pass := 0 to 1 do
  begin
    V := NewChat.Transcript;
    if Pass = 1 then AiChatWindow.Input.Text := 'FHits';
    S := ScriptSession(6);
    Clicker := TInlineClicker.Create(50);
    try
      Clicker.Call := AskToolName;
      { the second answer, else Other (after the three answers) }
      if Pass = 0 then Clicker.Index := 1 else Clicker.Index := 3;
      S.Approver := AiChatWindow.Approver;
      S.OnEvent := AiChatWindow.SessionEvent;
      S.Send('Add a click counter.', IdeContext);
      WaitSession(S);
      Clicker.Timer.Enabled := False;
      Got := FirstResultText(S);
      Detail := Clicker.Seen + ' | ' + Got + ' | ' + RowDetail(V, FindBlock(V, AskToolName));
      if Pass = 0 then
        CheckD(Clicker.Clicked and (S.LastResult = atrDone) and
          (Pos('Which name should the counter have?', Clicker.Seen) > 0) and
          (Pos('The user chose: FClicks', Got) > 0) and Clicker.OneLine,
          'ask_user: the question in its row, its short answers on one line, an answer clicked', Detail)
      else
        CheckD(Clicker.Clicked and (Pos('The user answered in their own words: FHits', Got) > 0) and
          (AiChatWindow.Input.GetTextLen = 0), 'ask_user: an answer of the user''s own with Other', Detail);
    finally
      Clicker.Free;
      S.Free;
    end;
  end;
  L := NewAgentTools;
  Chat := NewTools;
  try
    CheckD((Chat.Find(AskToolName) <> nil) and (L.Find(AskToolName) = nil), 'ask_user: the chat''s tool, not a sub-agent''s',
      '');
  finally
    Chat.Free;
    L.Free;
  end;
end;

{ With AIHARNESS_SELFTEST_LIVE set: a real turn of Claude's (its key from ANTHROPIC_API_KEY, nothing saved) asked to
  use run_agents with two sub-agents that read the project; changes are denied. The turn done, the call's row with two
  agents that ended well, the answer naming the form's class }
procedure TSelfTest.TestLiveAgents;
var
  P: TAiProvider;
  Settings: TAiMemorySettings;
  Denier: TYesApprover;
  S: TAiSession;
  V: TAiBlockView;
  Call: TAiViewBlock;
  Agents: Integer;
  Answer: string;
begin
  P := FindAiProvider('Claude');
  if P = nil then
  begin
    CheckD(False, 'live: Claude''s provider registered', '');
    Exit;
  end;
  Settings := TAiMemorySettings.Create;
  Denier := TYesApprover.Create;
  Denier.Answer := aaDeny;
  V := NewChat.Transcript;
  S := TAiSession.Create(P.NewBackend(Settings), NewTools, SystemPrompt(IdeName));
  try
    S.Files := NewTextAccess;
    S.MaxRounds := 10;
    S.Approver := Denier;
    S.OnEvent := AiChatWindow.SessionEvent;
    S.Send('Use the run_agents tool once, with two sub-agents: the first reads Unit1.pas and reports the name of the ' +
      'form class it declares, the second lists the files of the active project. Change nothing. Then answer in one ' +
      'line with both results.', IdeContext);
    WaitSession(S, 300000);
    Answer := S.LastAnswer;
    Call := FindBlock(V, RunAgentsToolName);
    Agents := AgentRows(Call, '');
    CheckD((S.LastResult = atrDone) and (Call <> nil) and (Agents = 2) and (Pos('TForm1', Answer) > 0),
      'live: Claude''s turn ran two sub-agents through run_agents',
      Format('result %d, agents %d, changes asked %d | ', [Ord(S.LastResult), Agents, Denier.Asked]) + Answer + ' | ' +
      RowDetail(V, Call));
    Say(Format('NOTE live: %d input and %d output tokens', [S.TotalUsage.InputTokens, S.TotalUsage.OutputTokens]));
  finally
    S.Free;
    Denier.Free;
    Settings.Free;
  end;
end;
{ the note a chat opened again shows (its date, in the machine's format) taken out of V, for the pictures }
procedure DropNote(V: TAiBlockView);
var
  B: TAiViewBlock;
begin
  B := FindBlock(V, 'note');
  if B <> nil then V.Remove(B);
end;

{ The front page's pictures of the assistant's window: a change asked about in its row (the scripted edit, denied once
  its picture is taken), an answer with its code block and the task list, the calls that read and the reasoning opened,
  a new chat }
{ the window's task list opened or closed, as a click does (the assistant's updates keep it so) }
procedure ShowTodosOpen(Open: Boolean);
var
  B: TAiViewBlock;
begin
  B := AiChatWindow.FindTodosRow;
  if B = nil then Exit;
  B.Expanded := Open;
  B.Changed;
end;

{ the window in the dark or the light colours (the setting Colours, as Settings writes it) }
procedure ShowColours(Dark: Boolean);
begin
  HarnessSettings.WriteString(ColoursName, ColoursValues[Dark]);
  AiChatWindow.LookChanged;
end;

procedure TSelfTest.ShowViews;
var
  F: string;
  V: TAiBlockView;
  S: TAiSession;
  Clicker: TInlineClicker;
  B: TAiViewBlock;
  G: IOTAProjectGroup;
  I: Integer;
  Colours: string;
begin
  { the scratch project the active one again (the tests leave its test project active): the change's file is its }
  G := ProjectGroup;
  if G <> nil then
    for I := 0 to G.ProjectCount - 1 do
      if SameText(G.Projects[I].FileName, FDir + 'Project1.dpr') then G.ActiveProject := G.Projects[I];
  F := FDir + 'showcase-chat.json';
  ShowChatWindow;
  { every picture in the light colours; the colours as they were afterwards }
  Colours := HarnessSettings.ReadString(ColoursName, '');
  ShowColours(False);
  V := AiChatWindow.Transcript;
  WriteShowcaseChat(F, False);
  AiChatWindow.OpenChat(F);
  DropNote(V);
  if OpenSourceEditor(FDir + 'Unit1.pas') <> nil then
  begin
    S := ScriptSession(3);
    Clicker := TInlineClicker.Create(100);
    try
      Clicker.Index := 2;
      Clicker.Picture := 'approve';
      S.Approver := AiChatWindow.Approver;
      S.OnEvent := AiChatWindow.SessionEvent;
      S.Send('Go on.', IdeContext);
      WaitSession(S);
    finally
      Clicker.Free;
      S.Free;
    end;
  end;
  DeleteFile(F);
  { the chat done, in a file of its own (the window does not open the chat it shows again) }
  F := FDir + 'showcase-done.json';
  WriteShowcaseChat(F, True);
  AiChatWindow.OpenChat(F);
  DeleteFile(F);
  DropNote(V);
  ShowTodosOpen(True);
  V.ScrollToEnd;
  ViewPicture('code');
  ShowTodosOpen(False);
  B := FindBlock(V, 'tools');
  if B <> nil then B.Expanded := True;
  B := FindBlock(V, 'thinking');
  if B <> nil then B.Expanded := True;
  if V.BlockCount > 0 then V.ScrollToBlock(V.GetBlock(0));
  ViewPicture('tools');
  AiChatWindow.aNewChat.Execute;
  ViewPicture('welcome');
  HarnessSettings.WriteString(ColoursName, Colours);
  AiChatWindow.LookChanged;
end;

function EndMenu: BOOL; stdcall; external user32 name 'EndMenu';

type
  { closes the menu that shows, once, from the menu's own loop }
  TMenuCloser = class(TTimedAction)
  protected
    procedure Tick(Sender: TObject); override;
  end;

procedure TMenuCloser.Tick(Sender: TObject);
begin
  TTimer(Sender).Enabled := False;
  EndMenu;
end;

{ The composer under the input box: its row after a line; Agent and Ask switch the mode button's caption; Send and
  Attach while the assistant waits, not Stop; the mode's and the model's buttons drop their menus under them, as a
  click does (a timer closes them); Attach names a file that is no picture with @ in the input box }
procedure TSelfTest.TestComposer;
var
  W: TAiChatWindow;
  Closer: TMenuCloser;
  L, Levels: TStringList;
  Dropped, Effort: string;
  P: TAiProvider;
  I, IconsH: Integer;
  R: TRect;

  procedure Drop(Action: TAction; Menu: TPopupMenu);
  begin
    Menu.PopupComponent := nil;
    Closer.Timer.Enabled := True;
    Action.Execute;
    if Menu.PopupComponent <> W.Status then Dropped := Dropped + Action.Name + ' ';
  end;

begin
  W := NewChat;
  IconsH := AiToolButtonsHeight(W.ActionBar);
  { over the box's bottom right corner, as far from the panel's edges as the box }
  CheckD((W.ActionBar.Parent = W.InputPanel) and (W.Input.Parent = W.InputPanel) and (W.ActionBar.Align = alNone) and
    (W.ActionBar.Left + W.ActionBar.Width = W.InputPanel.ClientWidth - W.InputPanel.BorderWidth) and
    (W.ActionBar.Top + IconsH = W.InputPanel.ClientHeight - W.InputPanel.BorderWidth),
    'composer: Attach, Stop and Send over the input box''s bottom right corner',
    Format('bar %d,%d %d x %d, icons %d, panel %d x %d', [W.ActionBar.Left, W.ActionBar.Top, W.ActionBar.Width,
    W.ActionBar.Height, IconsH, W.InputPanel.ClientWidth, W.InputPanel.ClientHeight]));
  CheckD((W.Status.Parent = W) and (W.Status.Align = alBottom) and W.Status.Visible,
    'composer: the status line at the window''s foot', '');
  { each link as wide as its caption: shown where its action is visible; while the assistant waits, the links the status
    line updates (as the VCL's idle update does) enabled }
  W.Status.InitiateAction;
  CheckD(((W.Session = nil) or not W.Session.Busy) and W.aMode.Enabled and W.aModel.Enabled and (W.aEffort.Enabled or not W.aEffort.Visible),
    'composer: the links enabled while the assistant waits', Format('mode %d, model %d, effort %d (visible %d)',
    [Ord(W.aMode.Enabled), Ord(W.aModel.Enabled), Ord(W.aEffort.Enabled), Ord(W.aEffort.Visible)]));
  CheckD(W.Status.LinkRect(W.aMode, R) and W.Status.LinkRect(W.aModel, R) and (R.Right <= W.Status.ClientWidth) and
    (W.Status.LinkRect(W.aEffort, R) = W.aEffort.Visible), 'composer: a link at the status line''s right for each visible action', '');
  W.aAskMode.Execute;
  W.aMode.Update;
  CheckD(W.aMode.Caption = 'Ask', 'composer: Ask mode on the mode''s link', W.aMode.Caption);
  W.aAgentMode.Execute;
  W.aMode.Update;
  CheckD(W.aMode.Caption = 'Agent', 'composer: Agent mode on the mode''s link', W.aMode.Caption);
  W.aSend.Update;
  W.aStop.Update;
  W.aModel.Update;
  CheckD(W.SendButton.Visible and W.StopButton.Visible and not W.aStop.Enabled and W.AttachButton.Visible and
    W.aModel.Enabled and (W.aModel.Caption <> ''),
    'composer: Send, Attach, the model and Stop (disabled) while the assistant waits', W.aModel.Caption);
  Dropped := '';
  Closer := TMenuCloser.Create(300, False);
  try
    Drop(W.aMode, W.ModeMenu);
    Drop(W.aModel, W.ProviderMenu);
    W.aEffort.Update;
    if W.aEffort.Visible then Drop(W.aEffort, W.EffortMenu);
  finally
    Closer.Free;
  end;
  CheckD(Dropped = '', 'composer: the mode''s, the model''s and the effort''s menus drop under their links', Dropped);
  { the effort: shown for a provider with levels, another chosen in its menu, then the one of before again }
  Effort := '';
  if W.Session <> nil then P := W.Session.Backend.Provider else P := SelectedProvider;
  if P <> nil then Effort := P.EffortSetting(HarnessSettings);
  Levels := TStringList.Create;
  try
    if P <> nil then P.BackendClass.ListEfforts(Levels);
    CheckD(W.aEffort.Visible = (Levels.Count > 0), 'composer: the effort''s link where the provider has levels',
      Levels.CommaText);
    if (Levels.Count > 1) and (W.EffortMenu.Items.Count = Levels.Count) then
    begin
      I := 0;
      if SameText(Levels[0], Effort) then I := 1;
      W.EffortMenu.Items[I].Click;
      W.aEffort.Update;
      CheckD((P.EffortSetting(HarnessSettings) = Levels[I]) and (Pos(Levels[I], W.aEffort.Caption) > 0),
        'composer: an effort chosen in its menu', W.aEffort.Caption);
      HarnessSettings.WriteString(P.Id + '.Effort', Effort);
      W.aEffort.Update;
    end;
  finally
    Levels.Free;
  end;
  W.Input.Clear;
  L := TStringList.Create;
  try
    L.Add(FDir + 'Unit1.pas');
    W.AttachFiles(L);
  finally
    L.Free;
  end;
  CheckD(Pos('@Unit1.pas', W.Input.Text) > 0, 'composer: Attach names a file with @', W.Input.Text);
  W.Input.Clear;
end;

type
  { the inline completion engine asks it, and the test answers }
  TFakeCompletion = class(TInterfacedObject, IInlineProvider)
  public
    Request, Asked, Shown: Integer;    // the request wanted, how many were asked, how many shown before it
    FileName, Before, After, Context: string;
    procedure CompletionRequested(const AFileName, ABefore, AAfter, AContext: string; AAvoid: TStrings;
      ARequest: Integer);
    procedure CompletionCancelled(ARequest: Integer);
  end;

procedure TFakeCompletion.CompletionRequested(const AFileName, ABefore, AAfter, AContext: string; AAvoid: TStrings;
  ARequest: Integer);
begin
  Request := ARequest;
  Inc(Asked);
  FileName := AFileName;
  Before := ABefore;
  After := AAfter;
  Context := AContext;
  Shown := 0;
  if AAvoid <> nil then Shown := AAvoid.Count;
end;

procedure TFakeCompletion.CompletionCancelled(ARequest: Integer);
begin
  if Request = ARequest then Request := 0;
end;

{ the window of the code editor that shows the top view (0: none) }
function EditorWindow: HWND;
var
  V: IOTAEditView;
  W: INTAEditWindow;
  C: TComponent;
begin
  Result := 0;
  V := TopView;
  if V = nil then Exit;
  W := V.GetEditWindow;
  if (W = nil) or (W.Form = nil) then Exit;
  C := W.Form.FindComponent('Editor');
  if C is TWinControl then Result := TWinControl(C).Handle;
end;

{ an annotation's text (Msg: Scintilla's message that gets it) of line Line (0-based) }
function AnnotationText(W: HWND; Msg: Cardinal; Line: Integer): string;
var
  N: Integer;
begin
  N := SendMessage(W, Msg, Line, 0);
  if N < 0 then N := 0;
  SetLength(Result, N);
  if N > 0 then SendMessage(W, Msg, Line, Integer(PChar(Result)));
end;


{ a key pressed in window W with Ctrl or Alt held, as this thread sees them: Ctrl in the thread's key state (no other
  thread's), Alt as a system key }
procedure SendKeyWith(W: HWND; Key: Word; Ctrl, Alt: Boolean);
var
  State, Was: TKeyboardState;
begin
  GetKeyboardState(Was);
  State := Was;
  if Ctrl then State[VK_CONTROL] := $80;
  if Alt then State[VK_MENU] := $80;
  SetKeyboardState(State);
  try
    if Alt then SendMessage(W, WM_SYSKEYDOWN, Key, Integer($20000000))
    else SendMessage(W, WM_KEYDOWN, Key, 0);
  finally
    SetKeyboardState(Was);
  end;
end;

{ messages handled for Ms, or until Fake (nil: none) was asked }
procedure Pump(Ms: Cardinal; Fake: TFakeCompletion = nil);
var
  T: Cardinal;
begin
  T := GetTickCount;
  while (GetTickCount - T < Ms) and ((Fake = nil) or (Fake.Request = 0)) do
  begin
    Application.ProcessMessages;
    Sleep(20);
  end;
end;

{ messages handled until the fake was asked or Ms went by }
procedure WaitAsked(Fake: TFakeCompletion; Ms: Cardinal);
begin
  Pump(Ms, Fake);
end;

{ inline completion: the answer cleaned, the request's text and settings (both IDEs); in D6 Studio, typing at a line's
  end asks with the code around the caret, a part of the answer shows before the whole, a new statement goes on a line
  of its own at the code's indentation, Tab puts in what was shown, typing what a suggestion goes on with shows the
  rest with no request, another is asked for with the ones shown, Esc takes it away }
{ the editor's geometry as the host draws by it, with the caret on line Line after its Len characters. RAD Studio: the
  character after the line's last one lies where its painted text ends (its columns count as the caret's). Delphi 6:
  the caret one line down moves by the host's line height, one column right by its character width }
function TSelfTest.ColumnsAsCaret(Line, Len: Integer; out Detail: string): Boolean;
var
{$IFDEF UNICODE}
  Svc: INTACodeEditorServices;
  Ed: TWinControl;
  St: INTACodeEditorState;
  LS: INTACodeEditorLineState;
  Vis: Integer;
begin
  Result := False;
  Detail := 'no editor state';
  if not Supports(BorlandIDEServices, INTACodeEditorServices, Svc) then Exit;
  Ed := Svc.TopEditor;
  if Ed = nil then Exit;
  St := Svc.EditorState[Ed];
  if St = nil then Exit;
  LS := St.GetLogicalLineState(Line);
  if LS = nil then Exit;
  Vis := LS.EditorLineNum;
  Detail := Format('column %d at %d, its text ends at %d, the code''s edge %d, column 1 at %d', [Len + 1,
    St.GetCharacterPosPx(Len + 1, Vis).Left, LS.GetVisibleTextRect.Right, St.GetCodeLeftEdge,
    St.GetCharacterPosPx(1, Vis).Left]);
  Result := St.GetCharacterPosPx(Len + 1, Vis).Left = LS.GetVisibleTextRect.Right;
end;
{$ELSE}
  V: IOTAEditView;
  P0, P: TOTAEditPos;
  A, B, C: TPoint;
  LH, CW: Integer;
begin
  Result := False;
  Detail := 'no caret';
  V := TopView;
  if (V = nil) or (InlineEngine = nil) or not (InlineEngine.Bridge is TD7Bridge) then Exit;
  { the moves seen by the host's timer, which measures a line's height by them }
  P0 := V.CursorPos;
  GetCaretPos(A);
  P := P0;
  P.Line := P0.Line + 1;
  V.CursorPos := P;
  V.Paint;
  KitPause(250);
  GetCaretPos(B);
  P := P0;
  P.Col := P0.Col + 1;
  V.CursorPos := P;
  V.Paint;
  KitPause(250);
  GetCaretPos(C);
  V.CursorPos := P0;
  V.Paint;
  KitPause(250);
  TD7Bridge(InlineEngine.Bridge).EditorCells(LH, CW);
  Detail := Format('a line down %d (the host''s height %d), a column right %d (its width %d)', [B.Y - A.Y, LH,
    C.X - A.X, CW]);
  Result := (B.Y - A.Y = LH) and (C.X - A.X = CW) and (B.X = A.X);
end;
{$ENDIF}

{ the harness's own host of inline completion in RAD Studio's and Delphi 6's code editor, through the editor as the
  developer uses it: keys and characters posted to its window - asked after typing and a pause (the timer reads the
  buffer), after Enter on the new line; an answer laid out, drawn after the editor's painting, put in by Tab through the
  key binding, taken away by Esc; a caret moved before Tab, typing through while the answer comes, a caret past the
  line's end; the unit given back }
procedure TSelfTest.TestHostInline;
var
  EN: TInlineEngine;
  H: TOtaBridge;
  Fake: TFakeCompletion;
  Ref: IInlineProvider;
  E: IOTASourceEditor;
  {$IFDEF UNICODE}
  Svc: INTACodeEditorServices;
  {$ENDIF}
  Ed: TWinControl;
  W: HWND;
  Was, T, Pad, Detail: string;
  Line, I, Req, Painted: Integer;
  P: TOTAEditPos;
  Geometry: Boolean;

  procedure Key(VK: Word);
  begin
    PostMessage(W, WM_KEYDOWN, VK, 1);
    PostMessage(W, WM_KEYUP, VK, LPARAM($C0000001));
    KitPause(150);
  end;

  procedure Chars(const Text: string);
  var
    K: Integer;
  begin
    for K := 1 to Length(Text) do PostMessage(W, WM_CHAR, Ord(Text[K]), 1);
    KitPause(150);
  end;

  { asked: the fake provider got a request within Ms }
  function Asked(Ms: Integer): Boolean;
  var
    T0: Cardinal;
  begin
    T0 := GetTickCount;
    while (Fake.Request = 0) and (GetTickCount - T0 < Cardinal(Ms)) do KitPause(50);
    Result := Fake.Request <> 0;
  end;

  procedure Restore;
  begin
    if EditorText(E) <> Was then ReplaceText(E, 0, Length(EditorText(E)), Was);
    KitPause(100);
  end;

  procedure CaretAtFormLine(Extra: Integer);
  begin
    ShowFileAt(FDir + 'Unit1.pas', Line, Length(Pad) + Length('Form1: TForm1;') + 1 + Extra);
    if Ed.CanFocus then Ed.SetFocus;
    KitPause(250);
  end;

begin
  {$IFDEF UNICODE}
  if not Supports(BorlandIDEServices, INTACodeEditorServices, Svc) then Exit;
  {$ENDIF}
  E := OpenSourceEditor(FDir + 'Unit1.pas');
  Line := 0;
  if E <> nil then Line := LineHolding(EditorText(E), 'Form1: TForm1;');
  CheckD(Line > 0, 'host inline: the line of Form1', '');
  if Line = 0 then Exit;
  Fake := TFakeCompletion.Create;
  Ref := Fake;
  EN := nil;
  if UseInlineProvider(Ref) then EN := InlineEngine;
  CheckD((EN <> nil) and (EN.Bridge is TOtaBridge), 'host inline: the bridge of the code editor', '');
  if (EN = nil) or not (EN.Bridge is TOtaBridge) then
  begin
    UseInlineProvider(nil);
    UpdateInlineCompletion;
    Exit;
  end;
  H := TOtaBridge(EN.Bridge);
  Was := EditorText(E);
  T := Was;
  I := Pos('Form1: TForm1;', T);
  Pad := '';
  while (I > 1) and (T[I - 1] = ' ') do
  begin
    Pad := Pad + ' ';
    Dec(I);
  end;
  ShowFileAt(FDir + 'Unit1.pas', Line, 1);
  Ed := H.EditorControl;
  CheckD(Ed <> nil, 'host inline: the code editor''s control', '');
  if Ed = nil then Exit;
  W := Ed.Handle;
  try
    CaretAtFormLine(0);
    { the detail read after the call }
    Geometry := ColumnsAsCaret(Line, Length(Pad) + Length('Form1: TForm1;'), Detail);
    CheckD(Geometry, 'host inline: the editor''s geometry as the caret''s', Detail);
    { typing at the line's end, then a pause: asked }
    Fake.Request := 0;
    Chars(' ');
    CheckD(Asked(2000), 'host inline: asked after typing and a pause', '');
    if Fake.Request = 0 then Exit;
    { as long as a model takes to answer: the editor's own work after the typing (RAD Studio trims the line's end) is no
      edit that ends the request }
    KitPause(1000);
    CheckD(Fake.Request <> 0, 'host inline: still wanted a second later', 'keys [' + H.KeyTrace + '] ' + EN.Trail);
    if Fake.Request = 0 then Exit;
    CheckD(SameText(ExtractFileName(Fake.FileName), 'Unit1.pas') and
      (Copy(Fake.Before, Length(Fake.Before) - 14, 15) = 'Form1: TForm1; ') and Contains(Fake.After, 'implementation'),
      'host inline: the code before and after the caret', Copy(Fake.Before, Length(Fake.Before) - 30, 31));
    Req := Fake.Request;
    EN.Answer(Req + 1000, '// stale', True);
    CheckD(EN.Shown = '', 'host inline: an answer not asked for', EN.Shown);
    H.KeyTrace := '';
    EN.Answer(Req, '// first'#13#10'// second', True);
    T := EN.Shown;
    CheckD(T = #13#10 + Pad + '// first'#13#10 + Pad + '// second', 'host inline: under a finished statement', T);
    { drawn by the editor's line events }
    Painted := H.Painted;
    {$IFDEF UNICODE}
    Svc.InvalidateTopEditor;
    {$ELSE}
    InvalidateRect(W, nil, False);
    {$ENDIF}
    Ed.Update;
    KitPause(100);
    CheckD(H.Painted > Painted, 'host inline: drawn in the editor', IntToStr(H.Painted - Painted));
    CheckD(not Contains(EditorText(E), '// first'), 'host inline: shown, not put in', '');
    { Tab, a key of the editor's: put in by the key binding }
    Key(VK_TAB);
    T := EditorText(E);
    { the editor drops the blanks a line break leaves at a line's end }
    CheckD(Contains(StringReplace(T, ' '#13#10, #13#10, [rfReplaceAll]), 'Form1: TForm1;'#13#10 + Pad + '// first'#13#10 +
      Pad + '// second') and not Contains(T, #9),
      'host inline: Tab puts it in', 'keys [' + H.KeyTrace + '] ' + StringReplace(StringReplace(StringReplace(Copy(T, Pos('Form1: TForm1;', T), 60), #9,
      '<TAB>', [rfReplaceAll]), ' ', '_', [rfReplaceAll]), #13#10, '<CRLF>', [rfReplaceAll]));
    CheckD(EN.Shown = '', 'host inline: gone once put in', EN.Shown);
    Restore;
    { Esc takes it away, nothing put in }
    CaretAtFormLine(0);
    Fake.Request := 0;
    EN.Trigger;
    if Fake.Request <> 0 then
    begin
      EN.Answer(Fake.Request, 'X := 1;', True);
      Key(VK_ESCAPE);
      CheckD(EN.Shown = '', 'host inline: Esc takes it away', EN.Shown);
      CheckD(not Contains(EditorText(E), 'X := 1;'), 'host inline: Esc puts nothing in', '');
    end;
    { a part shown, then a whole answer of nothing: the part goes }
    CaretAtFormLine(0);
    Fake.Request := 0;
    EN.Trigger;
    if Fake.Request <> 0 then
    begin
      EN.Answer(Fake.Request, 'Q := 1;', False);
      CheckD(EN.Shown <> '', 'host inline: a part shown', '');
      EN.Answer(Fake.Request, '', True);
      CheckD(EN.Shown = '', 'host inline: a whole answer of nothing takes the part away', EN.Shown);
    end;
    { the caret moved before Tab, the timer not yet told: the key is the editor's, nothing put in }
    CaretAtFormLine(0);
    Fake.Request := 0;
    EN.Trigger;
    if Fake.Request <> 0 then
    begin
      EN.Answer(Fake.Request, 'Y := 2;', True);
      P := TopView.CursorPos;
      P.Line := Line - 1;
      TopView.CursorPos := P;
      CheckD(not H.HandleKey(ShortCut(VK_TAB, [])) and (EN.Shown = '') and
        not Contains(EditorText(E), 'Y := 2;'), 'host inline: a moved caret takes it away, Tab the editor''s', '');
    end;
    Restore;
    { Enter at the line's end: asked on the new line; typing through it while the answer comes }
    CaretAtFormLine(0);
    Fake.Request := 0;
    Key(VK_RETURN);
    Asked(2000);
    CheckD(Fake.Request <> 0, 'host inline: asked on the new line after Enter', Format('caret %d:%d, keys [%s]',
      [TopView.CursorPos.Line, TopView.CursorPos.Col, H.KeyTrace]));
    if Fake.Request <> 0 then
    begin
      Req := Fake.Request;
      EN.Answer(Req, 'Form2: T', False);
      CheckD(EN.Shown = 'Form2: T', 'host inline: a part shown on the new line', EN.Shown);
      Chars('F');
      CheckD(EN.Shown = 'orm2: T', 'host inline: typed through, the rest shown', EN.Shown);
      EN.Answer(Req, 'Form2: TForm1;', True);
      CheckD(EN.Shown = 'orm2: TForm1;', 'host inline: the whole answer after what was typed',
        EN.Shown);
      Key(VK_TAB);
      T := EditorText(E);
      CheckD(Contains(T, 'Form2: TForm1;') and not Contains(T, 'FForm2'), 'host inline: Tab after typing through',
        Copy(T, Pos('Form1: TForm1;', T), 60));
    end;
    Restore;
    { Enter where the editor completes a block (begin ... end): two lines more at once, the caret on the first - asked }
    CaretAtFormLine(0);
    Fake.Request := 0;
    T := EditorText(E);
    I := Pos('Form1: TForm1;', T) - 1 + Length('Form1: TForm1;');
    ReplaceText(E, I, I, #13#10 + Pad + '  ' + #13#10 + Pad + 'end;');
    P := TopView.CursorPos;
    P.Line := Line + 1;
    P.Col := Length(Pad) + 3;
    TopView.CursorPos := P;
    CheckD(Asked(2000), 'host inline: asked on the new line of a block the editor completed', 'keys [' + H.KeyTrace + ']');
    Restore;
    { a template the editor expanded (if ... then and a line under it), the caret two lines down - asked }
    CaretAtFormLine(0);
    Fake.Request := 0;
    T := EditorText(E);
    I := Pos('Form1: TForm1;', T) - 1 + Length('Form1: TForm1;');
    ReplaceText(E, I, I, #13#10 + Pad + 'if True then' + #13#10 + Pad + '  ');
    P := TopView.CursorPos;
    P.Line := Line + 2;
    P.Col := Length(Pad) + 3;
    TopView.CursorPos := P;
    CheckD(Asked(2000), 'host inline: asked on the line of a template the editor expanded', 'keys [' + H.KeyTrace + ']');
    Restore;
    { a live template: if ... then and a blank line under it put in, the caret in its condition - not asked there -,
      then moved to the line under it, the text as it was (the template's next field) - asked }
    CaretAtFormLine(0);
    Fake.Request := 0;
    T := EditorText(E);
    I := Pos('Form1: TForm1;', T) - 1 + Length('Form1: TForm1;');
    ReplaceText(E, I, I, #13#10 + Pad + 'if True then' + #13#10);
    P := TopView.CursorPos;
    P.Line := Line + 1;
    P.Col := Length(Pad) + 4;
    TopView.CursorPos := P;
    KitPause(700);
    CheckD(Fake.Request = 0, 'host inline: not asked in a template''s condition', 'keys [' + H.KeyTrace + ']');
    P.Line := Line + 2;
    P.Col := Length(Pad) + 3;
    TopView.CursorPos := P;
    CheckD(Asked(2000), 'host inline: asked on the line a template''s next field moved to',
      'keys [' + H.KeyTrace + '] ' + EN.Trail);
    Restore;
    { the caret past the line's end (the editor's virtual space): put in right there }
    CaretAtFormLine(5);
    Fake.Request := 0;
    EN.Trigger;
    if Fake.Request <> 0 then
    begin
      EN.Answer(Fake.Request, 'Z := 3;', True);
      Key(VK_TAB);
      T := EditorText(E);
      I := Pos('Form1: TForm1;', T);
      CheckD((I > 0) and (Pos('Z := 3;', T) > I) and (Pos('Z := 3;', T) - I < 40),
        'host inline: put in at a caret past the line''s end', Copy(T, I, 60));
    end;
  finally
    Restore;
    UseInlineProvider(nil);
    Ref := nil;
    UpdateInlineCompletion;
  end;
  { RAD Studio's buffer written whole keeps a line break at its end: compared without the breaks at the end }
  T := TrimRight(EditorText(E));
  CheckD(T = TrimRight(Was), 'host inline: the unit as it was', Format('%d / %d chars', [Length(T), Length(Was)]));
end;

{ with AIHARNESS_INLINE_REAL set: the engine the IDE's start made, with the real provider, asked at the end of Form1's
  line by a space typed; what it shows, whether a request runs and the provider's last problem logged for 30 s }
procedure TSelfTest.ProbeRealInline;
var
  E: IOTASourceEditor;
  Ed: TWinControl;
  Was, T, Pad, Last, Now: string;
  Line, I: Integer;
  T0: Cardinal;
begin
  if (InlineEngine = nil) or not (InlineEngine.Bridge is TOtaBridge) then
  begin
    Say('NOTE real inline: no engine of the Open Tools API');
    Exit;
  end;
  E := OpenSourceEditor(FDir + 'Unit1.pas');
  Line := 0;
  if E <> nil then Line := LineHolding(EditorText(E), 'Form1: TForm1;');
  if Line = 0 then Exit;
  Was := EditorText(E);
  I := Pos('Form1: TForm1;', Was);
  Pad := '';
  while (I > 1) and (Was[I - 1] = ' ') do
  begin
    Pad := Pad + ' ';
    Dec(I);
  end;
  ShowFileAt(FDir + 'Unit1.pas', Line, Length(Pad) + Length('Form1: TForm1;') + 1);
  Ed := TOtaBridge(InlineEngine.Bridge).EditorControl;
  if Ed = nil then
  begin
    Say('NOTE real inline: no editor control');
    Exit;
  end;
  if Ed.CanFocus then Ed.SetFocus;
  KitPause(300);
  TOtaBridge(InlineEngine.Bridge).KeyTrace := '';
  PostMessage(Ed.Handle, WM_CHAR, Ord(' '), 1);
  T0 := GetTickCount;
  Last := '';
  try
    while GetTickCount - T0 < 30000 do
    begin
      KitPause(200);
      if InlineEngine = nil then Break;
      Now := Format('working %s, shown [%s], problem [%s]', [BoolToStr(InlineEngine.Working, True),
        StringReplace(InlineEngine.Shown, #13#10, '\n', [rfReplaceAll]), InlineProblem]);
      if Now <> Last then Say(Format('NOTE real inline %d ms: %s', [GetTickCount - T0, Now]));
      Last := Now;
      if (InlineEngine.Shown <> '') and not InlineEngine.Working then Break;
    end;
  finally
    if InlineEngine <> nil then Say('NOTE real inline engine: ' + InlineEngine.Trail);
    Say('NOTE real inline provider: ' + InlineTrail);
    Say('NOTE real inline keys: ' + TOtaBridge(InlineEngine.Bridge).KeyTrace);
    if InlineEngine <> nil then InlineEngine.Clear(False);
    T := EditorText(E);
    if T <> Was then ReplaceText(E, 0, Length(T), Was);
    KitPause(100);
  end;
end;

procedure TSelfTest.TestInline;
const
  SciAnnotationGetText = 2541;
  SciGotoPos = 2025;
  SciGetLineEndPosition = 2136;
  SciUndo = 2176;
  SciGetTabWidth = 2121;
var
  T, Was, Pad1, Pad2: string;
  I, Line, Asked, Indent: Integer;
  P: TAiProvider;
  Base: TAiMemorySettings;
  Req: TAiSettings;
  SE: IKitStudioEditor;
  EN: TInlineEngine;
  Fake: TFakeCompletion;
  Ref: IInlineProvider;
  E: IOTASourceEditor;
  W: HWND;
  Ended: Boolean;
  L: TStringList;
begin
  { the engine the IDE's start made, when the settings turn inline completion on and the IDE has an editor for it }
  Say(Format('NOTE inline: enabled %s, available %s, engine %s', [BoolToStr(InlineEnabled, True),
    BoolToStr(InlineAvailable, True), BoolToStr(InlineEngine <> nil, True)]));
  if GetEnvironmentVariable('AIHARNESS_INLINE_REAL') <> '' then ProbeRealInline;
  CheckD(not InlineEnabled or not InlineAvailable or (InlineEngine <> nil), 'inline: the engine runs as the settings say',
    Format('enabled %s, available %s', [BoolToStr(InlineEnabled, True), BoolToStr(InlineAvailable, True)]));
  CheckD(CleanCompletion(NoCompletion, 'begin', '') = '', 'inline: nothing fits', '');
  T := CleanCompletion('```'#10'<none>'#10'```', 'begin', '');
  CheckD(T = '', 'inline: nothing fits, in a fence', T);
  T := CleanCompletion('<none>'#10'</completion>', 'begin', '');
  CheckD(T = '', 'inline: nothing fits, beside a closing tag', T);
  T := CleanCompletion('```'#10'<none>'#10'</', 'begin', '');
  CheckD(T = '', 'inline: nothing fits, a tag streamed in part after it', T);
  { a line past the right margin broken as code is: within the margin, never inside a string, the rest indented }
  T := WrapLine('StatusBar1.SimpleText := Format(''Row %d, Col %d: %s'', [Grid.Row, Grid.Col, Grid.Cells[Grid.Col, ' +
    'Grid.Row]]);', 5, 80, 6);
  L := TStringList.Create;
  try
    SplitText(T, L);
    CheckD((L.Count = 2) and (Length(L[0]) <= 76) and (Pos('''Row %d, Col %d: %s''', L[0]) > 0) and
      (Copy(L[1], 1, 7) = '      [') or ((L.Count = 2) and (Length(L[0]) <= 76) and (Copy(L[1], 1, 6) = '      ') and
      (Pos('''Row %d, Col %d: %s''', L[0] + L[1]) > 0)), 'inline: a line past the right margin broken there',
      StringReplace(T, #13#10, '|', [rfReplaceAll]));
  finally
    L.Free;
  end;
  T := WrapLine('X := ''' + StringOfChar('a', 90) + ''';', 3, 80, 4);
  CheckD(Pos(#13#10, T) = 0, 'inline: a string past the margin left whole', T);
  T := WrapLine('Foo;', 3, 80, 4);
  CheckD(T = 'Foo;', 'inline: a short line as it is', T);
  T := CleanCompletion('<completion>'#10'Foo;'#10'</compl', 'begin'#13#10'  ', '');
  CheckD(T = 'Foo;', 'inline: a closing tag streamed in part is no code', T);
  { the code between its tags, reasoning before it left out, code that begins with < kept }
  T := CleanCompletion('<completion>'#10'Foo;'#10'</completion>', 'begin'#13#10'  ', '');
  CheckD(T = 'Foo;', 'inline: the code between its tags', T);
  T := CleanCompletion('<analysis>A body that fills the grid.</analysis>'#10'Foo;', 'begin'#13#10'  ', '');
  CheckD(T = 'Foo;', 'inline: reasoning before the code left out', T);
  T := CleanCompletion('<analysis>An if block sits at the end of FormCreate'#10'A reasonable body is', 'begin', '');
  CheckD(T = '', 'inline: nothing while the reasoning goes on', T);
  T := CleanCompletion('<analysis>Thinking</analysis>'#10'<completion>'#10'Bar;'#10'</completion>'#10'Then more.',
    'begin'#13#10'  ', '');
  CheckD(T = 'Bar;', 'inline: the completion''s tags after reasoning', T);
  CheckD(CleanCompletion('<compl', 'begin', '') = '', 'inline: a tag streamed in part shows nothing', '');
  T := CleanCompletion('<> nil then', 'if X ', '');
  CheckD(T = '<> nil then', 'inline: code that begins with < kept', T);
  T := CleanCompletion('```pascal'#10'  Caption := ''Hi'';'#10'```', 'begin'#13#10'  ', '');
  CheckD(T = 'Caption := ''Hi'';', 'inline: a fence and the indentation taken off', T);
  T := CleanCompletion('  if A then'#10'    B;', 'begin'#13#10'  if A then', '');
  CheckD(T = #13#10'    B;', 'inline: the caret''s line written again', T);
  T := CleanAnswer('X;'#10'  Y;'#10'end;', '  ', #13#10'end;', Ended);
  CheckD((T = 'X;'#13#10'  Y;') and Ended, 'inline: the code after the caret written again ends it', T);
  T := CleanAnswer('X;'#10'  Y;', '  ', #13#10'end;', Ended);
  CheckD((T = 'X;'#13#10'  Y;') and not Ended, 'inline: an answer that may go on', T);
  T := '';
  for I := 1 to 20 do T := T + 'L' + IntToStr(I) + ';'#10;
  T := CleanAnswer(T, '', '', Ended);
  CheckD((Pos('L12;', T) > 0) and (Pos('L13;', T) = 0) and Ended, 'inline: at most MaxCompletionLines lines', T);
  T := InlineRequest('Unit1.pas', 'begin'#13#10'  ', #13#10'end;', '// Foo, declared in Unit2.pas, line 3:'#13#10 +
    'procedure Foo;', nil);
  CheckD(Contains(T, '<declarations>'#13#10'// Foo, declared in Unit2.pas') and Contains(T, '<code_before_cursor>'),
    'inline: the declarations sent with the code', T);
  L := TStringList.Create;
  try
    L.Add('Foo;');
    T := InlineRequest('Unit1.pas', 'begin'#13#10'  ', #13#10'end;', '', L);
  finally
    L.Free;
  end;
  CheckD(not Contains(T, '<declarations>') and Contains(T, '<suggestion>'#13#10'Foo;'),
    'inline: no declarations, the suggestions shown', T);
  P := SelectedProvider;
  Base := TAiMemorySettings.Create;
  try
    Base.WriteString(P.Id + '.Model', 'chat-model');
    Base.WriteString(P.Id + '.BaseUrl', 'https://example.invalid/');
    Req := InlineSettings(P, Base);
    try
      CheckD(P.ModelSetting(Req) = 'chat-model', 'inline: the chat''s model without one of its own', P.ModelSetting(Req));
    finally
      Req.Free;
    end;
    Base.WriteString(P.Id + '.CompletionModel', 'fast-model');
    Req := InlineSettings(P, Base);
    try
      CheckD(P.ModelSetting(Req) = 'fast-model', 'inline: a model of its own', P.ModelSetting(Req));
      CheckD(Req.ReadString(P.Id + '.CompactAt', '') = '0', 'inline: no summaries', '');
      I := StrToIntDef(Req.ReadString(P.Id + '.MaxTokens', ''), 0);
      CheckD((I > 0) and (I <= 4096), 'inline: a small answer', IntToStr(I));
      CheckD(Req.ReadString(P.Id + '.BaseUrl', '') = 'https://example.invalid/', 'inline: the provider''s address kept',
        Req.ReadString(P.Id + '.BaseUrl', ''));
    finally
      Req.Free;
    end;
  finally
    Base.Free;
  end;
  if not StudioEditor(SE) then
  begin
    TestHostInline;
    Exit;
  end;
  E := FindSourceEditor(FDir + 'Unit1.pas');
  if E = nil then E := OpenSourceEditor(FDir + 'Unit1.pas');
  Line := 0;
  if E <> nil then Line := LineHolding(EditorText(E), 'Form1: TForm1;');
  CheckD(Line > 0, 'inline: the line of Form1', '');
  if Line = 0 then Exit;
  Fake := TFakeCompletion.Create;
  Ref := Fake;
  EN := nil;
  if UseInlineProvider(Ref) then EN := InlineEngine;
  CheckD(EN <> nil, 'inline: the bridge of D6 Studio''s code editor', '');
  if EN = nil then
  begin
    UpdateInlineCompletion;
    Exit;
  end;
  Was := EditorText(E);
  W := 0;
  try
    ShowFileAt(FDir + 'Unit1.pas', Line, 1);
    W := EditorWindow;
    CheckD(W <> 0, 'inline: the code editor''s window', '');
    if W = 0 then Exit;
    SendMessage(W, SciGotoPos, SendMessage(W, SciGetLineEndPosition, Line - 1, 0), 0);
    SendMessage(W, WM_CHAR, Ord(' '), 0);
    WaitAsked(Fake, 5000);
    CheckD(Fake.Request <> 0, 'inline: asked after a pause in the typing', '');
    if Fake.Request = 0 then Exit;
    CheckD(SameText(ExtractFileName(Fake.FileName), 'Unit1.pas'), 'inline: the file asked about', Fake.FileName);
    CheckD(Contains(Fake.Before, 'unit Unit1;') and (Copy(Fake.Before, Length(Fake.Before) - 14, 15) = 'Form1: TForm1; '),
      'inline: the code before the caret', Copy(Fake.Before, Length(Fake.Before) - 40, 41));
    CheckD(Contains(Fake.After, 'implementation'), 'inline: the code after the caret', Copy(Fake.After, 1, 40));
    { Form1's line lies in the interface section, its names declared in the lines sent or in Delphi's own units }
    CheckD(not Contains(Fake.Context, 'Forms.pas') and not Contains(Fake.Context, 'The interface section'),
      'inline: no context the model has or knows', Fake.Context);
    Asked := Fake.Request;
    EN.Answer(Asked + 1000, '// stale', True);
    CheckD(EN.Shown = '', 'inline: an answer not asked for', EN.Shown);
    { a part, then the whole: after a line that ends a statement the answer - from the margin, a tab in it - begins on
      a line of its own, under the line's code, the tab as spaces }
    T := EditorText(E);
    I := Pos('Form1: TForm1;', T);
    Indent := 0;
    while (I - Indent > 1) and (T[I - Indent - 1] = ' ') do Inc(Indent);
    Pad1 := StringOfChar(' ', Indent);
    Pad2 := StringOfChar(' ', Indent + SendMessage(W, SciGetTabWidth, 0, 0));
    EN.Answer(Asked, '// first', False);
    CheckD(EN.Shown = #13#10 + Pad1 + '// first', 'inline: a part shown as it comes', EN.Shown);
    EN.Answer(Asked, '// first'#13#10#9'// second', True);
    T := EN.Shown;
    CheckD(T = #13#10 + Pad1 + '// first'#13#10 + Pad2 + '// second', 'inline: a new statement under the line', T);
    T := AnnotationText(W, SciAnnotationGetText, Line - 1);
    CheckD(Contains(T, Pad1 + '// first'#10) and Contains(T, Pad2 + '// second'), 'inline: its rows at the code''s indentation', T);
    CheckD(not Contains(EditorText(E), '// first'), 'inline: shown, not put in', '');
    { a key's character follows it, as typed }
    SendMessage(W, WM_KEYDOWN, VK_TAB, 0);
    SendMessage(W, WM_CHAR, 9, 0);
    T := EditorText(E);
    CheckD(Contains(T, 'Form1: TForm1; '#13#10 + Pad1 + '// first'#13#10 + Pad2 + '// second') and
      not Contains(T, '// second'#9), 'inline: Tab puts in what was shown, not a tab', Copy(T, Pos('Form1: TForm1;', T), 60));
    CheckD(EN.Shown = '', 'inline: gone once put in', EN.Shown);
    { asked again at the end of what was put in, a comment's line: the answer goes on inside the line }
    Fake.Request := 0;
    SendMessage(W, WM_CHAR, Ord(' '), 0);
    WaitAsked(Fake, 5000);
    CheckD(Fake.Request <> 0, 'inline: asked again', '');
    if Fake.Request <> 0 then
    begin
      EN.Answer(Fake.Request, 'Third;', True);
      CheckD(EN.Shown = 'Third;', 'inline: shown again, inside the line', EN.Shown);
      { typing what it goes on with: the rest at once, no request }
      Asked := Fake.Asked;
      SendMessage(W, WM_CHAR, Ord('T'), 0);
      Pump(60);
      CheckD(EN.Shown = 'hird;', 'inline: typed through, the rest shown', EN.Shown);
      Pump(600);
      CheckD(Fake.Asked = Asked, 'inline: typed through without a request', IntToStr(Fake.Asked - Asked));
      { a character it does not go on with: none shown, asked again }
      SendMessage(W, WM_CHAR, Ord('x'), 0);
      Pump(60);
      CheckD(EN.Shown = '', 'inline: another character takes it away', EN.Shown);
      { deleted again: the rest of the one shown before }
      SendMessage(W, WM_KEYDOWN, VK_BACK, 0);
      Pump(60);
      CheckD(EN.Shown = 'hird;', 'inline: shown again when deleted', EN.Shown);
      { Ctrl+Right: its next word put in, the rest shown }
      SendKeyWith(W, VK_RIGHT, True, False);
      Pump(60);
      CheckD(EN.Shown = ';', 'inline: Ctrl+Right puts in a word', EN.Shown);
      CheckD(Contains(EditorText(E), '// second Third'), 'inline: the word put in', '');
      { Alt+]: another asked for, with the one shown; Alt+[: back to that one }
      Fake.Request := 0;
      SendKeyWith(W, $DD, False, True);
      WaitAsked(Fake, 2000);
      CheckD((Fake.Request <> 0) and (Fake.Shown = 1), 'inline: Alt+] asks for another, with the one shown',
        IntToStr(Fake.Shown));
      if Fake.Request <> 0 then
      begin
        EN.Answer(Fake.Request, ' := 1;', True);
        CheckD(EN.Shown = ' := 1;', 'inline: the other one shown', EN.Shown);
        SendKeyWith(W, $DB, False, True);
        Pump(60);
        CheckD(EN.Shown = ';', 'inline: Alt+[ shows the one before', EN.Shown);
      end;
      SendMessage(W, WM_KEYDOWN, VK_ESCAPE, 0);
      SendMessage(W, WM_CHAR, 27, 0);
      CheckD(EN.Shown = '', 'inline: Esc takes it away', EN.Shown);
      CheckD(not Contains(EditorText(E), 'hird;'), 'inline: Esc puts nothing in', '');
    end;
  finally
    if W <> 0 then
      for I := 1 to 20 do
        if EditorText(E) <> Was then SendMessage(W, SciUndo, 0, 0);
    UseInlineProvider(nil);
    Ref := nil;
    UpdateInlineCompletion;
  end;
  CheckD(EditorText(E) = Was, 'inline: the unit as it was', '');
end;
procedure TSelfTest.TestSession;
var
  S: TAiSession;
  B: TScriptBackend;
  Ap: TYesApprover;
  R: TAiMessage;
begin
  B := TScriptBackend.Create(nil);
  Ap := TYesApprover.Create;
  S := TAiSession.Create(B, NewTools, SystemPrompt(IdeName));
  try
    S.Approver := Ap;
    S.Send('What does Unit1 declare?', IdeContext);
    WaitSession(S);
    CheckD(not S.Busy, 'session ended', '');
    CheckD(S.LastResult = atrDone, 'session done', IntToStr(Ord(S.LastResult)));
    CheckD(S.Conversation.Count = 4, 'session conversation', IntToStr(S.Conversation.Count));
    if S.Conversation.Count >= 3 then
    begin
      R := S.Conversation[2];
      if R.Count = 1 then
        CheckD((R[0].Kind = abToolResult) and not R[0].IsError and Contains(R[0].Text, 'unit Unit1;'),
          'session tool result', R[0].Text)
      else
        CheckD(False, 'session tool result', Format('%d blocks', [R.Count]));
    end;
    CheckD(B.Calls = 2, 'session backend calls', IntToStr(B.Calls));
    CheckD(S.TotalUsage.InputTokens = 200, 'session usage', IntToStr(S.TotalUsage.InputTokens));
  finally
    S.Free;
    Ap.Free;
  end;
end;

initialization
finalization
  FreeAndNil(Test);
end.