{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}
unit MaterialMain;

{ The Material controls on one phone-sized form, as a small task list. The app bar shows the count of the tasks done
  under its title, centred by its Style; its menu icon opens the navigation drawer and its actions clear the tasks done
  or show the settings. The bottom navigation turns the pages of a page control whose tabs are hidden - its Tasks item
  carries a badge with the count of the open tasks -, and the drawer's items do the same. The drawer also follows a drag
  and comes out with a swipe from the form's left edge; Your colours on the Settings page gives the app bar and the
  floating action button colours of the program's own (Colors).
  On the Tasks page the search bar and the tab bar filter the tasks of the list; a tap on a task opens a bottom sheet
  that marks it done or open, or deletes it. The floating action button adds the task typed into the text field, with
  the priority of the segmented button and the due date picked on the Labels page, and the snackbar takes it back. The
  Labels page has the segmented button, the chips - a filter chip, input chips that are removed, an assist chip that
  clears the tasks done - and the due date's chip, which picks a day and a time in the date and time pickers. The
  Settings page has switches, a slider and the progress circles, with a badge of the open tasks. }

interface

uses
  SysUtils, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ComCtrls, MaterialCtrls;

type
  TMaterialForm = class(TForm)
    Pages: TPageControl;
    TasksPage: TTabSheet;
    Filter: TTabBar;
    Search: TSearchBar;
    NewTask: TTextField;
    TaskList: TMaterialList;
    AddButton: TFloatingActionButton;
    LabelsPage: TTabSheet;
    LabelPriority: TLabel;
    Priority: TSegmentedButton;
    ShowDone: TChip;
    LabelTags: TLabel;
    TodayChip: TChip;
    PhoneChip: TChip;
    ClearChip: TChip;
    LabelDue: TLabel;
    DueChip: TChip;
    SettingsPage: TTabSheet;
    AskSwitch: TSwitch;
    SyncSwitch: TSwitch;
    ColourSwitch: TSwitch;
    LabelRemind: TLabel;
    Remind: TSlider;
    DoneCard: TCard;
    DoneProgress: TCircularProgress;
    DoneBadge: TBadge;
    LabelDone: TLabel;
    Syncing: TCircularProgress;
    Nav: TBottomNavigation;
    TaskSheet: TBottomSheet;
    SheetTitle: TLabel;
    SheetDone: TButton;
    SheetDelete: TButton;
    Snack: TSnackbar;
    Drawer: TNavigationDrawer;
    AppBar: TAppBar;
    DuePicker: TMaterialDatePicker;
    DueTime: TMaterialTimePicker;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FilterChange(Sender: TObject);
    procedure AppBarActionClick(Sender: TObject; Action: TAppBarAction);
    procedure AddButtonClick(Sender: TObject);
    procedure TaskListItemClick(Sender: TObject; Index: Integer);
    procedure SheetDoneClick(Sender: TObject);
    procedure SheetDeleteClick(Sender: TObject);
    procedure ShowDoneClick(Sender: TObject);
    procedure TagChipRemove(Sender: TObject);
    procedure ClearChipClick(Sender: TObject);
    procedure DueChipClick(Sender: TObject);
    procedure DueChipRemove(Sender: TObject);
    procedure SyncSwitchClick(Sender: TObject);
    procedure ColourSwitchClick(Sender: TObject);
    procedure RemindChange(Sender: TObject);
    procedure SnackAction(Sender: TObject);
    procedure DrawerChange(Sender: TObject);
    procedure NavChange(Sender: TObject);
  private
    FTasks: TStringList;              // the tasks' texts
    FInfo: TStringList;               // their supporting texts: the priority, the due date
    FDone: array of Boolean;
    FShown: array of Integer;         // the tasks in the list, by their rows
    FDue: TDateTime;                  // the due date of the tasks added (0: none)
    FCurrent: Integer;                // the task the bottom sheet shows
    procedure AddTask(const Text, Info: string; Done: Boolean);
    procedure DeleteTask(Index: Integer);
    procedure ShowTasks;
    procedure Say(const Text: string);
  end;

var
  MaterialForm: TMaterialForm;

implementation

{$R *.dfm}

procedure TMaterialForm.FormCreate(Sender: TObject);
begin
  FTasks := TStringList.Create;
  FInfo := TStringList.Create;
  AddTask('Buy milk', 'Normal priority', False);
  AddTask('Call the plumber', 'High priority', False);
  AddTask('Water the plants', 'Low priority', True);
  RemindChange(nil);
  ShowTasks;
end;

procedure TMaterialForm.FormDestroy(Sender: TObject);
begin
  FTasks.Free;
  FInfo.Free;
end;

procedure TMaterialForm.AddTask(const Text, Info: string; Done: Boolean);
begin
  FTasks.Add(Text);
  FInfo.Add(Info);
  SetLength(FDone, FTasks.Count);
  FDone[FTasks.Count - 1] := Done;
end;

procedure TMaterialForm.DeleteTask(Index: Integer);
var
  I: Integer;
begin
  FTasks.Delete(Index);
  FInfo.Delete(Index);
  for I := Index to FTasks.Count - 1 do FDone[I] := FDone[I + 1];
  SetLength(FDone, FTasks.Count);
end;

{ the tasks the tab bar's filter - all, open, done -, the Show done chip and the search bar's text let through, a check
  in front of those done; the count of the done ones in the app bar, the card and its progress circle, of the open ones
  in the badges }
procedure TMaterialForm.ShowTasks;
var
  I, Done: Integer;
  Take: Boolean;
  Item: TMaterialListItem;
  Count: string;
begin
  TaskList.Items.BeginUpdate;
  try
    TaskList.Items.Clear;
    SetLength(FShown, 0);
    Done := 0;
    for I := 0 to FTasks.Count - 1 do
    begin
      if FDone[I] then Inc(Done);
      case Filter.TabIndex of
        1: Take := not FDone[I];
        2: Take := FDone[I];
      else
        Take := ShowDone.Checked or not FDone[I];
      end;
      if Take and (Search.Text <> '') then Take := Pos(LowerCase(Search.Text), LowerCase(FTasks[I])) > 0;
      if not Take then Continue;
      Item := TaskList.Items.Add;
      Item.Caption := FTasks[I];
      Item.Text := FInfo[I];
      if FDone[I] then Item.Icon := miCheck;
      SetLength(FShown, Length(FShown) + 1);
      FShown[High(FShown)] := I;
    end;
  finally
    TaskList.Items.EndUpdate;
  end;
  TaskList.ItemIndex := -1;
  Count := Format('%d of %d done', [Done, FTasks.Count]);
  AppBar.Subtitle := Count;
  LabelDone.Caption := Count;
  if FTasks.Count = Done then Nav.Items[0].Badge := -1 else Nav.Items[0].Badge := FTasks.Count - Done;
  DoneBadge.Value := FTasks.Count - Done;
  DoneBadge.Visible := FTasks.Count > Done;
  if FTasks.Count = 0 then DoneProgress.Position := 0
  else DoneProgress.Position := Done * 100 div FTasks.Count;
end;

{ a message in the snackbar, without its Undo }
procedure TMaterialForm.Say(const Text: string);
begin
  Snack.ActionCaption := '';
  Snack.ShowText(Text);
end;

procedure TMaterialForm.FilterChange(Sender: TObject);
begin
  ShowTasks;
end;

{ the app bar's actions: Clear tasks done, Settings (in its overflow menu) }
procedure TMaterialForm.AppBarActionClick(Sender: TObject; Action: TAppBarAction);
begin
  case Action.Index of
    0: ClearChipClick(Sender);
    1: Nav.ItemIndex := 2;
  end;
end;

{ the new task, with the priority and the due date chosen on the Labels page; the snackbar's Undo takes it back }
procedure TMaterialForm.AddButtonClick(Sender: TObject);
var
  S, Info: string;
begin
  S := Trim(NewTask.Text);
  if S = '' then
  begin
    Say('Type the task first');
    Exit;
  end;
  Info := '';
  if Priority.ItemIndex >= 0 then Info := Priority.Items[Priority.ItemIndex].Caption + ' priority';
  if FDue > 0 then Info := Info + ', due ' + FormatDateTime('d/m hh:nn', FDue);
  AddTask(S, Info, False);
  NewTask.Text := '';
  ShowTasks;
  Snack.Text := 'Task added';
  Snack.ActionCaption := 'Undo';
  Snack.Show;
end;

procedure TMaterialForm.SnackAction(Sender: TObject);
begin
  if FTasks.Count > 0 then DeleteTask(FTasks.Count - 1);
  ShowTasks;
end;

{ a task tapped: the bottom sheet with its text, to mark it done or open, or to delete it }
procedure TMaterialForm.TaskListItemClick(Sender: TObject; Index: Integer);
begin
  FCurrent := FShown[Index];
  SheetTitle.Caption := FTasks[FCurrent];
  if FDone[FCurrent] then SheetDone.Caption := 'Mark as open' else SheetDone.Caption := 'Mark as done';
  TaskSheet.Open;
end;

procedure TMaterialForm.SheetDoneClick(Sender: TObject);
begin
  FDone[FCurrent] := not FDone[FCurrent];
  TaskSheet.Close;
  ShowTasks;
end;

procedure TMaterialForm.SheetDeleteClick(Sender: TObject);
begin
  DeleteTask(FCurrent);
  TaskSheet.Close;
  ShowTasks;
  Say('Task deleted');
end;

procedure TMaterialForm.ShowDoneClick(Sender: TObject);
begin
  ShowTasks;
end;

procedure TMaterialForm.TagChipRemove(Sender: TObject);
begin
  (Sender as TChip).Visible := False;
  Say((Sender as TChip).Caption + ' removed');
end;

{ the tasks done taken out, after a question when Ask before clearing is on }
procedure TMaterialForm.ClearChipClick(Sender: TObject);
var
  I: Integer;
begin
  if AskSwitch.Checked and
    (MessageDlg('Clear the tasks done?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then Exit;
  for I := FTasks.Count - 1 downto 0 do
    if FDone[I] then DeleteTask(I);
  ShowTasks;
  Say('Tasks done cleared');
end;

{ the due date of the tasks added: a day from the date picker, then its time from the time picker; the chip then shows
  it, its x taking it off }
procedure TMaterialForm.DueChipClick(Sender: TObject);
begin
  DuePicker.Date := Trunc(Now);
  if not DuePicker.Execute then Exit;
  FDue := DuePicker.Date;
  DueTime.Time := EncodeTime(9, 0, 0, 0);
  if DueTime.Execute then FDue := FDue + DueTime.Time;
  DueChip.Caption := 'Due ' + FormatDateTime('d/m hh:nn', FDue);
  DueChip.Icon := miNone;
  DueChip.Kind := chInput;
end;

procedure TMaterialForm.DueChipRemove(Sender: TObject);
begin
  FDue := 0;
  DueChip.Caption := 'Pick a due date';
  DueChip.Icon := miAdd;
  DueChip.Kind := chAssist;
end;

procedure TMaterialForm.SyncSwitchClick(Sender: TObject);
begin
  Syncing.Visible := SyncSwitch.Checked;
end;

{ colours of the program's own over the phone's: the app bar's ground, the floating action button's accent; clDefault
  gives the phone's back }
procedure TMaterialForm.ColourSwitchClick(Sender: TObject);
begin
  if ColourSwitch.Checked then
  begin
    AppBar.Colors.Surface := $00663300;
    AddButton.Colors.Accent := $000066CC;
  end
  else
  begin
    AppBar.Colors.Surface := clDefault;
    AddButton.Colors.Accent := clDefault;
  end;
end;

procedure TMaterialForm.RemindChange(Sender: TObject);
begin
  LabelRemind.Caption := Format('Remind me %d minutes before', [Remind.Position]);
end;

procedure TMaterialForm.DrawerChange(Sender: TObject);
begin
  Nav.ItemIndex := Drawer.ItemIndex;
end;

{ the drawer shows the page the bottom navigation chose as its chosen item }
procedure TMaterialForm.NavChange(Sender: TObject);
begin
  Drawer.ItemIndex := Nav.ItemIndex;
end;

end.
