{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit AiStudioTools;

{ The harness's tools that D6 Studio's own services make possible (IKitStudioServices of the kit's
  KitStudio.inc, which D6 Studio's BorlandIDEServices answers): find_declaration and find_references
  (code insight), get_diagnostics (Error Insight, without a compile), rename_symbol (D6 Studio's Rename,
  shown in its Refactorings view for the user to apply) and run_tests (the Test Explorer); D6 Studio's Android
  programs for the other tools (IKitStudioAndroid: compile_project, run_program, the units' folders). In Delphi 6's
  IDE there are no such services, and the tools are left out (AddStudioTools adds none). A place is a file,
  a line and the name on it. }

interface

uses
  Classes, AiCore;

{$I ..\kit\KitStudio.inc}

{ the tools, when the IDE offers D6 Studio's services (main thread) }
procedure AddStudioTools(List: TAiToolList);
{ D6 Studio's services; False in another IDE }
function StudioServices(out S: IKitStudioServices): Boolean;
{ D6 Studio's code editor, for inline completion; False in another IDE or a D6 Studio without it }
function StudioEditor(out S: IKitStudioEditor): Boolean;
{ D6 Studio's Android programs; False in another IDE or a D6 Studio without them }
function StudioAndroid(out S: IKitStudioAndroid): Boolean;
{ the project file (an IDE string) is an Android program's, D6 Studio's: Package the .apk its build writes }
function AndroidProjectFile(const ProjectFile: string; out Package: string): Boolean;
{ the folder of D6 Studio's Android runtime units ('' none: another IDE, or not installed) }
function AndroidRuntimeFolder: string;

implementation

uses
  Windows, SysUtils, ToolsAPI, AiJson, AiText, AiIde, AiHttp;

const
  { how long run_tests waits for the Test Explorer's run, and how often it looks }
  TestTimeout = 15 * 60 * 1000;
  TestPoll = 250;

type
  { a tool that works at a place: path, line, name, occurrence }
  TPlaceTool = class(TAiPathTool)
  protected
    FInput: TJson;
    { main thread: the place of FInput: its file (an IDE string) }
    function PlaceFile: string;
  public
    function Summarize(Input: TJson): string; override;
    procedure DefineInput(Schema: TJson); override;
  end;

  TDeclarationTool = class(TPlaceTool)
  public
    function Name: string; override;
    function Description: string; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

  TReferencesTool = class(TPlaceTool)
  public
    function Name: string; override;
    function Description: string; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

  TRenameSymbolTool = class(TPlaceTool)
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    function Summarize(Input: TJson): string; override;
    function ReadsOnly(Input: TJson): Boolean; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

  TDiagnosticsTool = class(TAiPathTool)
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

  TRunTestsTool = class(TAiTool)
  private
    FInput: TJson;
    FProblem: string;
    FDone: Boolean;
    FResults: TStringList;
    FSummary: string;
    procedure Start;
    procedure Poll;
    procedure Collect;
  public
    constructor Create;
    destructor Destroy; override;
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    function Summarize(Input: TJson): string; override;
    function IsChange: Boolean; override;
    function ApprovalKind(Input: TJson): TAiApprovalKind; override;
    function RunsInMainThread: Boolean; override;
    function Preview(Input: TJson; Change: TAiChangePreview; Res: TAiToolResult): Boolean; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

function StudioServices(out S: IKitStudioServices): Boolean;
begin
  Result := (BorlandIDEServices <> nil) and Supports(BorlandIDEServices, IKitStudioServices, S);
end;

function StudioEditor(out S: IKitStudioEditor): Boolean;
begin
  Result := (BorlandIDEServices <> nil) and Supports(BorlandIDEServices, IKitStudioEditor, S);
end;

function StudioAndroid(out S: IKitStudioAndroid): Boolean;
begin
  Result := (BorlandIDEServices <> nil) and Supports(BorlandIDEServices, IKitStudioAndroid, S);
end;

function AndroidProjectFile(const ProjectFile: string; out Package: string): Boolean;
var
  S: IKitStudioAndroid;
begin
  Package := '';
  Result := (ProjectFile <> '') and StudioAndroid(S) and S.AndroidProject(ProjectFile, Package);
end;

function AndroidRuntimeFolder: string;
var
  S: IKitStudioAndroid;
begin
  if StudioAndroid(S) then Result := S.AndroidRuntime else Result := '';
end;

procedure AddStudioTools(List: TAiToolList);
var
  S: IKitStudioServices;
begin
  if not StudioServices(S) then Exit;
  List.Add(TDeclarationTool.Create);
  List.Add(TReferencesTool.Create);
  List.Add(TDiagnosticsTool.Create);
  List.Add(TRenameSymbolTool.Create);
  List.Add(TRunTestsTool.Create);
end;

{ a line 'file'#9'line'#9'column'... of the services as 'file(line,column)' with the file shown short }
function PlaceText(const Line: string; out Rest: string): string;
var
  Parts: TStringList;
  I: Integer;
begin
  Parts := TStringList.Create;
  try
    AiSplitFields(Line, #9, Parts);
    Rest := '';
    if Parts.Count < 3 then
    begin
      Result := Line;
      Exit;
    end;
    Result := DisplayPath(Parts[0]) + '(' + Parts[1] + ',' + Parts[2] + ')';
    for I := 3 to Parts.Count - 1 do
    begin
      if Rest <> '' then Rest := Rest + #9;
      Rest := Rest + Parts[I];
    end;
  finally
    Parts.Free;
  end;
end;

{ ---------------------------------------------------------------- TPlaceTool }

function TPlaceTool.Summarize(Input: TJson): string;
begin
  Result := Input.Str('name') + ' ' + FileNamePart(Input.Str('path')) + Format(':%d', [Input.Int('line', 0)]);
end;

procedure TPlaceTool.DefineInput(Schema: TJson);
begin
  SchemaProp(Schema, 'path', 'string', 'The file: a full path, or relative to the active project''s folder.', True);
  SchemaProp(Schema, 'line', 'integer', 'The line of the name (1-based).', True);
  SchemaProp(Schema, 'name', 'string', 'The name on that line (an identifier).', True);
  SchemaProp(Schema, 'occurrence', 'integer', 'Which occurrence of the name on the line (default 1).', False);
end;

function TPlaceTool.PlaceFile: string;
begin
  Result := ArgPath(FInput, 'path');
end;

{ ---------------------------------------------------------------- find_declaration }

function TDeclarationTool.Name: string;
begin
  Result := 'find_declaration';
end;

function TDeclarationTool.Description: string;
begin
  Result := 'Finds where a name is declared, as Find Declaration (Ctrl+Click) does: give the file, the line and the ' +
    'name on it. Returns the declaring file, line and column and the declaration. Works on unsaved changes. Faster ' +
    'and surer than searching for the name.';
end;

procedure TDeclarationTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  S: IKitStudioServices;
  Location, Text, Problem, Rest: string;
begin
  FInput := Input;
  if not StudioServices(S) then
  begin
    Res.Fail('The IDE has no code insight for this.');
    Exit;
  end;
  if not S.FindDeclaration(PlaceFile, Input.Int('line', 0), Utf8ToIde(Input.Str('name')), Input.Int('occurrence', 1),
    Location, Text, Problem) then
  begin
    Res.Fail(IdeToUtf8(Problem));
    Exit;
  end;
  Res.Ok(IdeToUtf8('Declared at ' + PlaceText(Location, Rest) + ':' + #10 + Text), IdeToUtf8(PlaceText(Location, Rest)));
end;

{ ---------------------------------------------------------------- find_references }

function TReferencesTool.Name: string;
begin
  Result := 'find_references';
end;

function TReferencesTool.Description: string;
begin
  Result := 'Finds every place of a symbol in the project group, the packages beside it and the open files: its ' +
    'declaration and every use, by code insight (not a text search: other symbols of the same name are not ' +
    'mixed in). Give the file, the line and the name on it. Works on unsaved changes.';
end;

procedure TReferencesTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  S: IKitStudioServices;
  Places: TStringList;
  Symbol, Problem, Rest, Where: string;
  B: TStringList;
  I, Decls: Integer;
begin
  FInput := Input;
  if not StudioServices(S) then
  begin
    Res.Fail('The IDE has no code insight for this.');
    Exit;
  end;
  Places := TStringList.Create;
  B := TStringList.Create;
  try
    if not S.FindReferences(PlaceFile, Input.Int('line', 0), Utf8ToIde(Input.Str('name')), Input.Int('occurrence', 1),
      Places, Symbol, Problem) then
    begin
      Res.Fail(IdeToUtf8(Problem));
      Exit;
    end;
    Decls := 0;
    for I := 0 to Places.Count - 1 do
    begin
      Where := PlaceText(Places[I], Rest);
      if KitStartsWith(Rest, 'D'#9) then
      begin
        Inc(Decls);
        B.Add(Where + ' [declaration]: ' + Copy(Rest, 3, MaxInt));
      end
      else B.Add(Where + ': ' + Copy(Rest, 3, MaxInt));
    end;
    B.Insert(0, Format('%s: %d places (%d declaring).', [Symbol, Places.Count, Decls]));
    Res.Ok(IdeToUtf8(B.Text), Format('%d places', [Places.Count]));
  finally
    B.Free;
    Places.Free;
  end;
end;

{ ---------------------------------------------------------------- rename_symbol }

function TRenameSymbolTool.Name: string;
begin
  Result := 'rename_symbol';
end;

function TRenameSymbolTool.Description: string;
begin
  Result := 'Renames a symbol everywhere it is used, with D6 Studio''s Rename refactoring - its declaration, every ' +
    'use in the project group, a component''s name in its form, a handler''s too. Give the file, the line and the ' +
    'name on it, and the new name. The rename is shown in D6 Studio''s Refactorings view, where the user applies ' +
    'it or not: nothing changes until then. Prefer it to editing each place.';
end;

procedure TRenameSymbolTool.DefineInput(Schema: TJson);
begin
  inherited;
  SchemaProp(Schema, 'new_name', 'string', 'The new name.', True);
end;

function TRenameSymbolTool.Summarize(Input: TJson): string;
begin
  Result := inherited Summarize(Input) + ' -> ' + Input.Str('new_name');
end;

{ it proposes a change: not in Ask mode }
function TRenameSymbolTool.ReadsOnly(Input: TJson): Boolean;
begin
  Result := False;
end;

procedure TRenameSymbolTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  S: IKitStudioServices;
  Summary, Problem: string;
begin
  FInput := Input;
  if not StudioServices(S) then
  begin
    Res.Fail('The IDE has no Rename refactoring for this.');
    Exit;
  end;
  if not S.ProposeRename(PlaceFile, Input.Int('line', 0), Utf8ToIde(Input.Str('name')), Input.Int('occurrence', 1),
    Utf8ToIde(Input.Str('new_name')), Summary, Problem) then
  begin
    Res.Fail(IdeToUtf8(Problem));
    Exit;
  end;
  Res.Ok(IdeToUtf8(Format('The rename of %s to %s is shown in the Refactorings view (%s). The user applies it there ' +
    '(Apply) or discards it; nothing is changed until then. Tell the user so, and read the files again before you ' +
    'change them.', [Utf8ToIde(Input.Str('name')), Utf8ToIde(Input.Str('new_name')), Summary])),
    'shown in the Refactorings view');
end;

{ ---------------------------------------------------------------- get_diagnostics }

function TDiagnosticsTool.Name: string;
begin
  Result := 'get_diagnostics';
end;

function TDiagnosticsTool.Description: string;
begin
  Result := 'Checks a unit''s text as Error Insight does, without a compile: its syntax errors and undeclared names, ' +
    'and - when it has no errors - the code inspections'' warnings and the hints of unused code. Works on unsaved ' +
    'changes and on a unit alone; quicker than compile_project, which stays the final check.';
end;

procedure TDiagnosticsTool.DefineInput(Schema: TJson);
begin
  SchemaProp(Schema, 'path', 'string', 'The unit, program or package (default: the file in the code editor).', False);
end;

procedure TDiagnosticsTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  S: IKitStudioServices;
  F, Problem, Rest, Kind: string;
  V: IOTAEditView;
  Found, B: TStringList;
  I, Errors: Integer;
begin
  if not StudioServices(S) then
  begin
    Res.Fail('The IDE has no Error Insight for this.');
    Exit;
  end;
  F := ArgPath(Input, 'path');
  if F = '' then
  begin
    V := TopView;
    if (V <> nil) and (V.Buffer <> nil) then F := V.Buffer.FileName;
  end;
  if F = '' then
  begin
    Res.Fail('Give the path of a unit: the code editor shows no file.');
    Exit;
  end;
  Found := TStringList.Create;
  B := TStringList.Create;
  try
    if not S.Diagnostics(F, Found, Problem) then
    begin
      Res.Fail(IdeToUtf8(Problem));
      Exit;
    end;
    Errors := 0;
    for I := 0 to Found.Count - 1 do
    begin
      Kind := Copy(Found[I], 1, Pos(#9, Found[I]) - 1);
      if Kind = 'error' then Inc(Errors);
      B.Add(PlaceText(F + #9 + Copy(Found[I], Pos(#9, Found[I]) + 1, MaxInt), Rest) + ' ' + Kind + ': ' + Rest);
    end;
    if Found.Count = 0 then B.Add(DisplayPath(F) + ': no errors, warnings or hints.')
    else B.Insert(0, Format('%s: %d errors, %d warnings and hints.', [DisplayPath(F), Errors, Found.Count - Errors]));
    Res.Ok(IdeToUtf8(B.Text), Format('%d errors, %d others', [Errors, Found.Count - Errors]));
  finally
    B.Free;
    Found.Free;
  end;
end;

{ ---------------------------------------------------------------- run_tests }

constructor TRunTestsTool.Create;
begin
  inherited Create;
  FResults := TStringList.Create;
end;

destructor TRunTestsTool.Destroy;
begin
  FResults.Free;
  inherited;
end;

function TRunTestsTool.Name: string;
begin
  Result := 'run_tests';
end;

function TRunTestsTool.Description: string;
begin
  Result := 'Runs the project''s DUnit tests in D6 Studio''s Test Explorer: all of them, a test class (TTestX) or ' +
    'one test (TTestX.TestY), of the active project or the group''s test project. It builds the test project, ' +
    'runs it and returns each test''s result - passed, failed or error, with the message and where it failed. ' +
    'The user is asked to approve it.';
end;

procedure TRunTestsTool.DefineInput(Schema: TJson);
begin
  SchemaProp(Schema, 'project', 'string', 'The test project''s file (default: the active project, else the group''s ' +
    'first test project).', False);
  SchemaProp(Schema, 'test', 'string', 'A test class or Class.Method (default: every test).', False);
end;

function TRunTestsTool.Summarize(Input: TJson): string;
begin
  Result := Input.Str('test');
end;

function TRunTestsTool.IsChange: Boolean;
begin
  Result := True;
end;

function TRunTestsTool.ApprovalKind(Input: TJson): TAiApprovalKind;
begin
  Result := akRun;
end;

function TRunTestsTool.RunsInMainThread: Boolean;
begin
  Result := False;
end;

function TRunTestsTool.Preview(Input: TJson; Change: TAiChangePreview; Res: TAiToolResult): Boolean;
var
  P: string;
begin
  Change.IsAction := True;
  P := ArgPath(Input, 'project');
  if P = '' then P := 'the test project';
  if Input.Str('test') <> '' then Change.Title := 'Run the test ' + Utf8ToIde(Input.Str('test')) + ' of ' + ExtractFileName(P)
  else Change.Title := 'Run the tests of ' + ExtractFileName(P);
  Change.After := 'Builds the test project and runs its tests in the Test Explorer.';
  Result := True;
end;

procedure TRunTestsTool.Start;
var
  S: IKitStudioServices;
begin
  FProblem := '';
  if not StudioServices(S) then FProblem := 'The IDE has no Test Explorer for this.'
  else S.StartTests(ArgPath(FInput, 'project'), Utf8ToIde(FInput.Str('test')), FProblem);
end;

procedure TRunTestsTool.Poll;
var
  S: IKitStudioServices;
begin
  FDone := not StudioServices(S) or S.TestsDone;
end;

procedure TRunTestsTool.Collect;
var
  S: IKitStudioServices;
begin
  FResults.Clear;
  FSummary := '';
  if StudioServices(S) then S.TestResults(FResults, FSummary);
end;

procedure TRunTestsTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  T: Cardinal;
  B: TStringList;
  I: Integer;
  Line, State, Rest: string;
  Parts: TStringList;
begin
  FInput := Input;
  Context.Status('Running the tests ...');
  Context.RunInMainThread(Start);
  if FProblem <> '' then
  begin
    Res.Fail(IdeToUtf8(FProblem));
    Exit;
  end;
  T := GetTickCount;
  repeat
    Sleep(TestPoll);
    if Context.Cancelled then raise EAiCancelled.Create('Cancelled.');
    Context.RunInMainThread(Poll);
  until FDone or (GetTickCount - T > TestTimeout);
  if not FDone then
  begin
    Res.Fail(Format('The tests did not end within %d minutes; they still run in the Test Explorer.',
      [TestTimeout div 60000]));
    Exit;
  end;
  Context.RunInMainThread(Collect);
  B := TStringList.Create;
  Parts := TStringList.Create;
  try
    B.Add(FSummary + '.');
    for I := 0 to FResults.Count - 1 do
    begin
      AiSplitFields(FResults[I], #9, Parts);
      if Parts.Count < 3 then Continue;
      State := Parts[0];
      Line := Format('%s %s (%s ms)', [State, Parts[1], Parts[2]]);
      if State <> 'passed' then
      begin
        Rest := '';
        if Parts.Count > 5 then Rest := Parts[5];
        if (Parts.Count > 4) and (Parts[3] <> '') then
          Line := Line + Format(' at %s(%s)', [DisplayPath(Parts[3]), Parts[4]]);
        Line := Line + ': ' + Rest;
      end;
      B.Add(Line);
    end;
    Res.Ok(IdeToUtf8(B.Text), IdeToUtf8(FSummary));
  finally
    Parts.Free;
    B.Free;
  end;
end;

end.
