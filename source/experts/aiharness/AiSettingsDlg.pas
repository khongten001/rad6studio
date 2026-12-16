{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit AiSettingsDlg;

{ The harness's settings: the provider (AiCore's providers: the backend classes' and those the
  provider catalog defines) and its values - model,
  effort, what is shown of the model's reasoning, the output limit, the prompt's size at which
  the conversation is summarized (backends that can; 0: never), the server's address (Base URL;
  the backend's own when it is left as it is), the wire protocol (backends that let it be
  chosen; the others show theirs), the API key (kept encrypted for the Windows user; empty: the
  backend's environment variable) - and how many tool rounds a message may take before the
  assistant pauses, what a chat may cost before it stops (CostLimit, US dollars; 0: no limit), whether a
  turn that changed code ends with a compile (CheckAfterChanges), whether the taskbar's signal that the assistant
  needs the user comes with a sound (SoundWhenNeeded) - the tools' (AiWebTools: search, read pages, ask
  before reading one, the sites allowed; AiGitTools: git.exe, empty: found) - and which list of providers and models
  applies: the one the harness came with, or the user's own (AiCatalog.ProviderFile), which Edit the List opens after
  the values are saved; the model of sub-agents (AgentModel, empty: the chat's), a cheaper one for their side work;
  D6 Studio's inline completion in the code editor (Completion.Enabled; AiInline), its model (CompletionModel,
  empty: the chat's) and its provider's fill-in-the-middle endpoint (CompletionFim, where the provider's class has one)
  - disabled in an IDE without it -; the chat window's colours (Colours: the dark or the light
  scheme) and its conversation's font (FontName, FontSize: (Default) the code editor's, as in D6 Studio's Options -
  the kit's AiFillFontChoice). In seven group boxes: two columns - Model, Connection, Providers | Limits, Tools,
  Sub-agents -, then Inline completion and Window across both, on clWindow; the buttons in a footer below a flat
  line; the IDE's font (AiUI). }

interface

uses
  Windows, SysUtils, Classes, Graphics, Controls, Forms, StdCtrls, ExtCtrls, AiCore;

type
  TAiSettingsDialog = class(TForm)
    ModelGroup: TGroupBox;
    LimitsGroup: TGroupBox;
    KeyGroup: TGroupBox;
    ProvidersGroup: TGroupBox;
    BackendLabel: TLabel;
    BackendCombo: TComboBox;
    ModelLabel: TLabel;
    ModelCombo: TComboBox;
    EffortLabel: TLabel;
    EffortCombo: TComboBox;
    ReasoningLabel: TLabel;
    ReasoningCombo: TComboBox;
    MaxTokensLabel: TLabel;
    MaxTokensEdit: TEdit;
    RoundsLabel: TLabel;
    RoundsEdit: TEdit;
    CompactLabel: TLabel;
    CompactEdit: TEdit;
    CompactNote: TLabel;
    CostLabel: TLabel;
    CostEdit: TEdit;
    CostNote: TLabel;
    CheckBuildCheck: TCheckBox;
    SoundCheck: TCheckBox;
    UrlLabel: TLabel;
    UrlEdit: TEdit;
    ProtocolLabel: TLabel;
    ProtocolCombo: TComboBox;
    KeyLabel: TLabel;
    KeyEdit: TEdit;
    KeyNote: TLabel;
    ForgetKeyCheck: TCheckBox;
    ToolsGroup: TGroupBox;
    SitesLabel: TLabel;
    GitLabel: TLabel;
    GitEdit: TEdit;
    SearchCheck: TCheckBox;
    FetchCheck: TCheckBox;
    AskCheck: TCheckBox;
    SitesEdit: TEdit;
    ProvidersNote: TLabel;
    EditListButton: TButton;
    AgentsGroup: TGroupBox;
    AgentModelLabel: TLabel;
    AgentModelCombo: TComboBox;
    CompletionGroup: TGroupBox;
    CompletionCheck: TCheckBox;
    CompletionModelLabel: TLabel;
    CompletionModelCombo: TComboBox;
    FimCheck: TCheckBox;
    WindowGroup: TGroupBox;
    ColoursLabel: TLabel;
    ColoursCombo: TComboBox;
    FontLabel: TLabel;
    FontNameCombo: TComboBox;
    FontSizeCombo: TComboBox;
    Footer: TPanel;
    FooterLine: TShape;
    OKButton: TButton;
    CancelButton: TButton;
    procedure BackendComboChange(Sender: TObject);
    procedure OKButtonClick(Sender: TObject);
    procedure EditListButtonClick(Sender: TObject);
    procedure FetchCheckClick(Sender: TObject);
    procedure CompletionCheckClick(Sender: TObject);
  private
    FSettings: TAiSettings;
    FEditList: Boolean;
    function Provider: TAiProvider;
    procedure FillProviders(const Id: string);
    procedure LoadBackend;
    procedure Save;
    procedure Fail(Control: TWinControl; const Msg: string);
  public
    { True when the values were saved (OK, Edit the List); EditList: the user's list of providers
      is to be opened (Edit the List) }
    class function Execute(Settings: TAiSettings; out EditList: Boolean): Boolean;
  end;

implementation

{$R *.dfm}

uses
  AiHttp, AiHost, AiCatalog, AiUI, AiWebTools, AiGitTools, AiInline;

class function TAiSettingsDialog.Execute(Settings: TAiSettings; out EditList: Boolean): Boolean;
var
  D: TAiSettingsDialog;
  FontName: string;
  FontSize: Integer;
begin
  D := TAiSettingsDialog.Create(Application);
  try
    D.FSettings := Settings;
    KitPrepareDialog(D);
    D.FillProviders(SelectedProvider.Id);
    D.RoundsEdit.Text := IntToStr(Settings.ReadInteger('MaxRounds', 60));
    D.CostEdit.Text := DollarText(CostLimitSetting);
    D.CheckBuildCheck.Checked := CheckAfterChangesSetting;
    D.SoundCheck.Checked := SoundWhenNeededSetting;
    { the box: Light theme, then Dark theme }
    D.ColoursCombo.ItemIndex := Ord(ColoursDark(Settings.ReadString(ColoursName, '')));
    AiFillFontChoice(D.FontNameCombo, D.FontSizeCombo, ConversationFontSizes);
    ReadConversationFont(Settings, FontName, FontSize);
    AiShowFontChoice(D.FontNameCombo, D.FontSizeCombo, FontName, FontSize);
    D.SearchCheck.Checked := Settings.ReadBool(WebSearchSetting, True);
    D.FetchCheck.Checked := Settings.ReadBool(WebFetchSetting, True);
    D.AskCheck.Checked := Settings.ReadBool(WebAskSetting, False);
    D.SitesEdit.Text := Settings.ReadString(WebSitesSetting, '');
    KitCueText(D.SitesEdit, 'Any site; or host names, separated by spaces');
    D.GitEdit.Text := Settings.ReadString(GitPathSetting, '');
    KitCueText(D.GitEdit, 'On the PATH, else Git for Windows''');
    D.FetchCheckClick(nil);
    D.CompletionCheck.Checked := Settings.ReadBool(InlineEnabledSetting, False);
    if not InlineAvailable then
    begin
      D.CompletionCheck.Enabled := False;
      D.CompletionCheck.Hint := 'Only in RAD Studio: this IDE does not let an expert complete code in its editor.';
    end
    else if InlineProblem <> '' then D.CompletionCheck.Hint := 'The last request failed: ' + InlineProblem;
    D.CompletionCheck.ShowHint := D.CompletionCheck.Hint <> '';
    { the file's name only; its path in the hint }
    if ProviderFileApplies then D.ProvidersNote.Caption := 'Your own list applies: ' + ExtractFileName(ProviderFile)
    else if FileExists(ProviderFile) then
      D.ProvidersNote.Caption := 'Your own list cannot be used: the list the assistant came with applies.'
    else D.ProvidersNote.Caption := 'The list the assistant came with applies.';
    if FileExists(ProviderFile) then D.ProvidersNote.Hint := ProviderFile
    else D.ProvidersNote.Hint := D.ProvidersNote.Caption;
    if ProviderFileApplies and (ProviderFileUpdate <> '') then
    begin
      D.ProvidersNote.Caption := 'Your own list applies (updated): ' + ExtractFileName(ProviderFile);
      D.ProvidersNote.Hint := D.ProvidersNote.Hint + #13#10#13#10 + ProviderFileUpdate;
    end;
    D.LoadBackend;
    Result := D.ShowModal = mrOk;
    EditList := Result and D.FEditList;
  finally
    D.Free;
  end;
end;

function TAiSettingsDialog.Provider: TAiProvider;
begin
  if BackendCombo.ItemIndex < 0 then Result := nil
  else Result := TAiProvider(BackendCombo.Items.Objects[BackendCombo.ItemIndex]);
end;

{ the providers, the one of Id chosen (else the first) }
procedure TAiSettingsDialog.FillProviders(const Id: string);
var
  I: Integer;
begin
  BackendCombo.Items.BeginUpdate;
  try
    BackendCombo.Items.Clear;
    for I := 0 to AiProviderCount - 1 do
    begin
      BackendCombo.Items.AddObject(AiProvider(I).DisplayName, AiProvider(I));
      if SameText(AiProvider(I).Id, Id) then BackendCombo.ItemIndex := I;
    end;
  finally
    BackendCombo.Items.EndUpdate;
  end;
  if (BackendCombo.ItemIndex < 0) and (BackendCombo.Items.Count > 0) then BackendCombo.ItemIndex := 0;
end;

{ a combo box filled with Choices and showing Value; one that takes typed text stays enabled
  without choices }
procedure FillCombo(C: TComboBox; Choices: TStrings; const Value: string);
begin
  C.Items.Assign(Choices);
  C.Enabled := (Choices.Count > 0) or (C.Style = csDropDown);
  if C.Style = csDropDown then C.Text := Value
  else C.ItemIndex := C.Items.IndexOf(Value);
end;

const
  { the choice of the sub-agents' and the inline completion's model that is the chat's }
  ChatModelChoice = 'The chat''s model';

{ the address the dialog shows: the setting, else the provider's own }
function ShownUrl(Settings: TAiSettings; Prov: TAiProvider): string;
begin
  Result := Trim(Settings.ReadString(Prov.Id + '.BaseUrl', ''));
  if Result = '' then Result := Prov.DefaultBaseUrl;
end;

{ a box of the model of a side use: Choices, Value ('' the chat's) }
procedure FillModelOfUse(C: TComboBox; Choices: TStrings; const Value: string);
begin
  if Value = '' then FillCombo(C, Choices, ChatModelChoice) else FillCombo(C, Choices, Value);
end;

{ the model of a side use a box gives: '' the chat's }
function ModelOfUse(C: TComboBox): string;
begin
  Result := Trim(C.Text);
  if SameText(Result, ChatModelChoice) then Result := '';
end;

procedure TAiSettingsDialog.LoadBackend;
var
  Prov: TAiProvider;
  B: TAiBackendClass;
  L: TStringList;
  P: string;
begin
  Prov := Provider;
  if Prov = nil then Exit;
  B := Prov.BackendClass;
  P := Prov.Id + '.';
  L := TStringList.Create;
  try
    Prov.ListModels(L);
    FillCombo(ModelCombo, L, Prov.ModelSetting(FSettings));
    L.Insert(0, ChatModelChoice);
    FillModelOfUse(AgentModelCombo, L, Prov.AgentModelSetting(FSettings));
    FillModelOfUse(CompletionModelCombo, L, Prov.CompletionModelSetting(FSettings));
    FimCheck.Checked := B.FillsInMiddle and FSettings.ReadBool(P + InlineFimSetting, False);
    L.Clear;
    B.ListEfforts(L);
    FillCombo(EffortCombo, L, Prov.EffortSetting(FSettings));
    L.Clear;
    B.ListReasoning(L);
    FillCombo(ReasoningCombo, L, FSettings.ReadString(P + 'Reasoning', B.DefaultReasoning));
    L.Clear;
    Prov.ListProtocols(L);
    if L.Count > 0 then FillCombo(ProtocolCombo, L, FSettings.ReadString(P + 'Protocol', Prov.DefaultProtocol))
    else
    begin
      { the provider's one protocol, shown }
      if Prov.DefaultProtocol <> '' then L.Add(Prov.DefaultProtocol);
      FillCombo(ProtocolCombo, L, Prov.DefaultProtocol);
      ProtocolCombo.Enabled := False;
    end;
    ProtocolLabel.Enabled := ProtocolCombo.Enabled;
    { a box without choices is disabled, and so is its label }
    EffortLabel.Enabled := EffortCombo.Enabled;
    ReasoningLabel.Enabled := ReasoningCombo.Enabled;
  finally
    L.Free;
  end;
  UrlEdit.Text := ShownUrl(FSettings, Prov);
  MaxTokensEdit.Text := FSettings.ReadString(P + 'MaxTokens', IntToStr(B.DefaultMaxTokens));
  CompactEdit.Enabled := B.SupportsCompaction;
  CompactLabel.Enabled := B.SupportsCompaction;
  CompactNote.Enabled := B.SupportsCompaction;
  if B.SupportsCompaction then CompactEdit.Text := FSettings.ReadString(P + 'CompactAt', IntToStr(B.DefaultCompactAt))
  else CompactEdit.Text := '';
  if B.MinCompactAt > 0 then CompactNote.Caption := Format('min. %d; 0: never', [B.MinCompactAt])
  else CompactNote.Caption := '0: never';
  KeyEdit.Text := '';
  ForgetKeyCheck.Checked := False;
  if FSettings.ReadString(P + 'ApiKey', '') <> '' then
  begin
    KeyNote.Caption := 'A key is saved (encrypted for your Windows account). Type a new one to replace it.';
    ForgetKeyCheck.Enabled := True;
  end
  else
  begin
    if not Prov.KeyRequired and (Prov.KeyVariable <> '') then
      KeyNote.Caption := 'Not needed. Without a saved key, ' + Prov.KeyVariable + ' is sent if it is set.'
    else if not Prov.KeyRequired then
      KeyNote.Caption := 'Not needed, unless the server asks for one.'
    else if Prov.KeyVariable <> '' then
      KeyNote.Caption := 'No key is saved: the environment variable ' + Prov.KeyVariable + ' is used.'
    else
      KeyNote.Caption := 'No key is saved.';
    ForgetKeyCheck.Enabled := False;
  end;
  { FillCombo enabled it }
  CompletionCheckClick(nil);
end;

procedure TAiSettingsDialog.BackendComboChange(Sender: TObject);
begin
  LoadBackend;
end;

{ Msg in a box the dialog owns - over it, the dialog disabled meanwhile; an exception's box would
  be the IDE's main window's, which the dialog can cover -, the focus back on Control (may be nil),
  and the handler that called it ended (Abort) }
procedure TAiSettingsDialog.Fail(Control: TWinControl; const Msg: string);
begin
  MessageBox(Handle, PChar(Msg), PChar(Caption), MB_OK or MB_ICONWARNING);
  if (Control <> nil) and Control.CanFocus then Control.SetFocus;
  Abort;
end;

{ the values checked and saved; a value that is not valid ends the caller's handler (Fail) }
procedure TAiSettingsDialog.Save;
var
  Prov: TAiProvider;
  B: TAiBackendClass;
  P, Url: string;
  MaxTokens, Rounds, CompactAt: Integer;
  Cost: Double;
begin
  Prov := Provider;
  if Prov = nil then Exit;
  B := Prov.BackendClass;
  MaxTokens := StrToIntDef(Trim(MaxTokensEdit.Text), 0);
  if MaxTokens < 1024 then Fail(MaxTokensEdit, 'The output limit must be a number of at least 1024 tokens.');
  Rounds := StrToIntDef(Trim(RoundsEdit.Text), 0);
  if Rounds < 1 then Fail(RoundsEdit, 'The tool rounds must be a number of at least 1.');
  if not ParseDollars(CostEdit.Text, Cost) then
    Fail(CostEdit, 'The cost limit must be an amount in US dollars (such as 2.50), or 0 for no limit.');
  CompactAt := 0;
  if B.SupportsCompaction then
  begin
    CompactAt := StrToIntDef(Trim(CompactEdit.Text), -1);
    if (CompactAt < 0) or ((CompactAt > 0) and (CompactAt < B.MinCompactAt)) then
      if B.MinCompactAt > 0 then
        Fail(CompactEdit, Format('Summarize at: a number of at least %d tokens, or 0 for never.', [B.MinCompactAt]))
      else
        Fail(CompactEdit, 'Summarize at: a number of tokens, or 0 for never.');
  end;
  Url := Trim(UrlEdit.Text);
  if ((Url = '') and (Prov.DefaultBaseUrl = '')) or ((Url <> '') and not IsHttpUrl(Url)) then
    Fail(UrlEdit, 'Base URL: the server''s address, beginning with http:// or https://.');
  if (Trim(GitEdit.Text) <> '') and not FileExists(Trim(GitEdit.Text)) then
    Fail(GitEdit, 'Git executable: there is no such file. Leave it empty to find git.exe on the PATH.');
  P := Prov.Id + '.';
  FSettings.WriteString('Backend', Prov.Id);
  { the provider's own address is not kept: a later version may move it }
  if SameText(Url, Prov.DefaultBaseUrl) then FSettings.WriteString(P + 'BaseUrl', '')
  else FSettings.WriteString(P + 'BaseUrl', Url);
  if ProtocolCombo.Enabled and (ProtocolCombo.ItemIndex >= 0) then FSettings.WriteString(P + 'Protocol', ProtocolCombo.Text);
  if B.SupportsCompaction then FSettings.WriteInteger(P + 'CompactAt', CompactAt);
  FSettings.WriteString(P + 'Model', Trim(ModelCombo.Text));
  FSettings.WriteString(P + 'AgentModel', ModelOfUse(AgentModelCombo));
  FSettings.WriteString(P + 'CompletionModel', ModelOfUse(CompletionModelCombo));
  if CompletionCheck.Enabled then FSettings.WriteBool(InlineEnabledSetting, CompletionCheck.Checked);
  if B.FillsInMiddle then FSettings.WriteBool(P + InlineFimSetting, FimCheck.Checked);
  if EffortCombo.ItemIndex >= 0 then FSettings.WriteString(P + 'Effort', EffortCombo.Text);
  if ReasoningCombo.ItemIndex >= 0 then FSettings.WriteString(P + 'Reasoning', ReasoningCombo.Text);
  FSettings.WriteInteger(P + 'MaxTokens', MaxTokens);
  FSettings.WriteInteger('MaxRounds', Rounds);
  FSettings.WriteString('CostLimit', DollarText(Cost));
  FSettings.WriteBool('CheckAfterChanges', CheckBuildCheck.Checked);
  FSettings.WriteBool(SoundWhenNeededName, SoundCheck.Checked);
  FSettings.WriteString(ColoursName, ColoursValues[ColoursCombo.ItemIndex = 1]);
  FSettings.WriteString(FontNameSetting, AiFontChoiceName(FontNameCombo));
  FSettings.WriteInteger(FontSizeSetting, AiFontChoiceSize(FontSizeCombo));
  FSettings.WriteBool(WebSearchSetting, SearchCheck.Checked);
  FSettings.WriteBool(WebFetchSetting, FetchCheck.Checked);
  FSettings.WriteBool(WebAskSetting, AskCheck.Checked);
  FSettings.WriteString(WebSitesSetting, Trim(SitesEdit.Text));
  FSettings.WriteString(GitPathSetting, Trim(GitEdit.Text));
  if Trim(KeyEdit.Text) <> '' then FSettings.WriteSecret(P + 'ApiKey', Trim(KeyEdit.Text))
  else if ForgetKeyCheck.Checked then FSettings.WriteString(P + 'ApiKey', '');
end;

procedure TAiSettingsDialog.OKButtonClick(Sender: TObject);
begin
  Save;
  ModalResult := mrOk;
end;

{ asking before a page is read means something only while pages are read }
procedure TAiSettingsDialog.FetchCheckClick(Sender: TObject);
begin
  AskCheck.Enabled := FetchCheck.Checked;
end;

{ the model of the inline completion means something only while it is on (and the IDE has it), its
  fill-in-the-middle only where the provider's class has an endpoint for it }
procedure TAiSettingsDialog.CompletionCheckClick(Sender: TObject);
begin
  CompletionModelCombo.Enabled := CompletionCheck.Enabled and CompletionCheck.Checked;
  CompletionModelLabel.Enabled := CompletionModelCombo.Enabled;
  FimCheck.Enabled := CompletionModelCombo.Enabled and (Provider <> nil) and Provider.BackendClass.FillsInMiddle;
end;

{ the values saved as OK saves them, then the dialog closed for the list to be opened in the editor }
procedure TAiSettingsDialog.EditListButtonClick(Sender: TObject);
begin
  Save;
  FEditList := True;
  ModalResult := mrOk;
end;

end.