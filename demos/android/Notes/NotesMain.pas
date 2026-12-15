{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

unit NotesMain;

{ Three notes in a rich edit: a tool bar whose buttons make the selection bold or italic, give it a font from the font
  dialog, colour it from a drop-down menu - or any colour from the colour dialog -, and find a word with the find dialog;
  the menu's Replace with the replace dialog, Open and Save As with the open and save dialogs (Android's document
  picker); a tab control that switches between the notes; each note's due date typed in a masked edit or chosen on a
  month calendar; the note's counts in a value list editor; the notes' summary under a header whose sections sort it. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ComCtrls,
  ToolWin, Mask, Grids, ValEdit, Menus;

type
  TNotesForm = class(TForm)
    ToolBar1: TToolBar;
    ButtonBold: TToolButton;
    ButtonItalic: TToolButton;
    ButtonFont: TToolButton;
    ButtonColour: TToolButton;
    ButtonSep: TToolButton;
    ButtonFind: TToolButton;
    TabNotes: TTabControl;
    RichNote: TRichEdit;
    LabelDue: TLabel;
    MaskDue: TMaskEdit;
    CalendarDue: TMonthCalendar;
    ValueStats: TValueListEditor;
    HeaderSummary: THeaderControl;
    ListSummary: TListBox;
    PopupColours: TPopupMenu;
    ItemRed: TMenuItem;
    ItemBlue: TMenuItem;
    ItemGreen: TMenuItem;
    ItemMore: TMenuItem;
    MainMenu1: TMainMenu;
    MenuNote: TMenuItem;
    ItemOpen: TMenuItem;
    ItemSave: TMenuItem;
    ItemReplace: TMenuItem;
    FindDialog1: TFindDialog;
    ReplaceDialog1: TReplaceDialog;
    FontDialog1: TFontDialog;
    ColorDialog1: TColorDialog;
    OpenDialog1: TOpenDialog;
    SaveDialog1: TSaveDialog;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure ButtonBoldClick(Sender: TObject);
    procedure ButtonItalicClick(Sender: TObject);
    procedure ButtonColourClick(Sender: TObject);
    procedure ItemColourClick(Sender: TObject);
    procedure ButtonFindClick(Sender: TObject);
    procedure ButtonFontClick(Sender: TObject);
    procedure ItemMoreClick(Sender: TObject);
    procedure ItemOpenClick(Sender: TObject);
    procedure ItemSaveClick(Sender: TObject);
    procedure ItemReplaceClick(Sender: TObject);
    procedure FindDialog1Find(Sender: TObject);
    procedure ReplaceDialog1Replace(Sender: TObject);
    procedure TabNotesChange(Sender: TObject);
    procedure RichNoteChange(Sender: TObject);
    procedure MaskDueChange(Sender: TObject);
    procedure CalendarDueClick(Sender: TObject);
    procedure HeaderSummarySectionClick(HeaderControl: THeaderControl; Section: THeaderSection);
  private
    FTexts: TStringList;           // each note's text
    FDue: array[0..2] of TDateTime;
    FShown: Integer;               // the note in the rich edit
    FSortBy: Integer;              // the header's section the summary is sorted by
    FColour: TColor;               // the colour the button gives, the menu's last
    procedure ShowNote(Index: Integer);
    procedure ShowDue;
    procedure UpdateStats;
    procedure FillSummary;
    function Words(const S: string): Integer;
    { the next place of the dialog's FindText from the selection, down or up; False: none }
    function FindNext(Dialog: TFindDialog): Boolean;
  end;

var
  NotesForm: TNotesForm;

implementation

{$R *.dfm}

const
  DueFormat = 'mm/dd/yyyy';

procedure TNotesForm.FormCreate(Sender: TObject);
begin
  FTexts := TStringList.Create;
  FTexts.Add('Bread, milk and eggs.' + #13#10 + 'Oranges for the juice.');
  FTexts.Add('Finish the report.' + #13#10 + 'Call the printer about the new cards.' + #13#10 + 'Book the meeting room.');
  FTexts.Add('A garden on the balcony.');
  FDue[0] := Date + 1;
  FDue[1] := Date + 7;
  FDue[2] := Date + 30;
  FColour := clRed;
  ShowNote(0);
end;

procedure TNotesForm.FormDestroy(Sender: TObject);
begin
  FTexts.Free;
end;

procedure TNotesForm.ShowNote(Index: Integer);
begin
  FShown := Index;
  RichNote.Lines.Text := FTexts[Index];
  ShowDue;
  UpdateStats;
end;

procedure TNotesForm.ShowDue;
begin
  MaskDue.Text := FormatDateTime(DueFormat, FDue[FShown]);
  CalendarDue.Date := FDue[FShown];
  FillSummary;
end;

function TNotesForm.Words(const S: string): Integer;
var
  I: Integer;
  InWord: Boolean;
begin
  Result := 0;
  InWord := False;
  for I := 1 to Length(S) do
    if S[I] > ' ' then
    begin
      if not InWord then Inc(Result);
      InWord := True;
    end
    else
      InWord := False;
end;

{ the note's counts in the value list editor, its text kept for the tabs }
procedure TNotesForm.UpdateStats;
begin
  FTexts[FShown] := RichNote.Lines.Text;
  ValueStats.Values['Words'] := IntToStr(Words(RichNote.Text));
  ValueStats.Values['Characters'] := IntToStr(Length(RichNote.Text));
  ValueStats.Values['Lines'] := IntToStr(RichNote.Lines.Count);
  FillSummary;
end;

{ a line per note, sorted by the header's section last tapped: its name, its words, its due date }
procedure TNotesForm.FillSummary;
var
  Order: array[0..2] of Integer;
  I, J, T: Integer;
  Swap: Boolean;
begin
  for I := 0 to 2 do Order[I] := I;
  for I := 0 to 1 do
    for J := 0 to 1 - I do
    begin
      case FSortBy of
        1: Swap := Words(FTexts[Order[J]]) > Words(FTexts[Order[J + 1]]);
        2: Swap := FDue[Order[J]] > FDue[Order[J + 1]];
      else
        Swap := CompareText(TabNotes.Tabs[Order[J]], TabNotes.Tabs[Order[J + 1]]) > 0;
      end;
      if Swap then
      begin
        T := Order[J];
        Order[J] := Order[J + 1];
        Order[J + 1] := T;
      end;
    end;
  ListSummary.Items.BeginUpdate;
  try
    ListSummary.Items.Clear;
    for I := 0 to 2 do
      ListSummary.Items.Add(Format('%s: %d words, due %s', [TabNotes.Tabs[Order[I]], Words(FTexts[Order[I]]),
        FormatDateTime(DueFormat, FDue[Order[I]])]));
  finally
    ListSummary.Items.EndUpdate;
  end;
end;

procedure TNotesForm.ButtonBoldClick(Sender: TObject);
begin
  RichNote.SelAttributes.Style := [fsBold];
end;

procedure TNotesForm.ButtonItalicClick(Sender: TObject);
begin
  RichNote.SelAttributes.Style := [fsItalic];
end;

{ the button itself gives the colour last chosen from its menu }
procedure TNotesForm.ButtonColourClick(Sender: TObject);
begin
  RichNote.SelAttributes.Color := FColour;
end;

procedure TNotesForm.ItemColourClick(Sender: TObject);
begin
  FColour := TColor((Sender as TMenuItem).Tag);
  RichNote.SelAttributes.Color := FColour;
end;

procedure TNotesForm.ButtonFindClick(Sender: TObject);
begin
  if RichNote.SelLength > 0 then FindDialog1.FindText := RichNote.SelText;
  FindDialog1.Execute;
end;

procedure TNotesForm.ItemReplaceClick(Sender: TObject);
begin
  if RichNote.SelLength > 0 then ReplaceDialog1.FindText := RichNote.SelText;
  ReplaceDialog1.Execute;
end;

function TNotesForm.FindNext(Dialog: TFindDialog): Boolean;
var
  Opts: TSearchTypes;
  From, P, Q: Integer;
begin
  Opts := [];
  if frMatchCase in Dialog.Options then Include(Opts, stMatchCase);
  if frWholeWord in Dialog.Options then Include(Opts, stWholeWord);
  if frDown in Dialog.Options then
  begin
    From := RichNote.SelStart + RichNote.SelLength;
    P := RichNote.FindText(Dialog.FindText, From, Length(RichNote.Text) - From, Opts);
  end
  else
  begin
    { up: the last place before the selection }
    P := -1;
    Q := RichNote.FindText(Dialog.FindText, 0, RichNote.SelStart, Opts);
    while Q >= 0 do
    begin
      P := Q;
      Q := RichNote.FindText(Dialog.FindText, P + 1, RichNote.SelStart - P - 1, Opts);
    end;
  end;
  Result := P >= 0;
  if not Result then Exit;
  RichNote.SelStart := P;
  RichNote.SelLength := Length(Dialog.FindText);
end;

procedure TNotesForm.FindDialog1Find(Sender: TObject);
begin
  if not FindNext(TFindDialog(Sender)) then ShowMessage('"' + TFindDialog(Sender).FindText + '" is not in the note.');
end;

{ Replace: the selection when it is the text found, then the next; Replace All: every place }
procedure TNotesForm.ReplaceDialog1Replace(Sender: TObject);
var
  Flags: TReplaceFlags;
begin
  if frReplaceAll in ReplaceDialog1.Options then
  begin
    Flags := [rfReplaceAll];
    if not (frMatchCase in ReplaceDialog1.Options) then Include(Flags, rfIgnoreCase);
    RichNote.Lines.Text := StringReplace(RichNote.Lines.Text, ReplaceDialog1.FindText, ReplaceDialog1.ReplaceText, Flags);
    Exit;
  end;
  if (RichNote.SelLength > 0) and (CompareText(RichNote.SelText, ReplaceDialog1.FindText) = 0) then
    RichNote.SelText := ReplaceDialog1.ReplaceText;
  FindNext(ReplaceDialog1);
end;

{ the selection in the font chosen }
procedure TNotesForm.ButtonFontClick(Sender: TObject);
begin
  FontDialog1.Font.Assign(RichNote.Font);
  if FontDialog1.Execute then RichNote.SelAttributes.Assign(FontDialog1.Font);
end;

procedure TNotesForm.ItemMoreClick(Sender: TObject);
begin
  ColorDialog1.Color := FColour;
  if not ColorDialog1.Execute then Exit;
  FColour := ColorDialog1.Color;
  RichNote.SelAttributes.Color := FColour;
end;

{ a text file into the note shown }
procedure TNotesForm.ItemOpenClick(Sender: TObject);
begin
  if OpenDialog1.Execute then RichNote.Lines.LoadFromFile(OpenDialog1.FileName);
end;

procedure TNotesForm.ItemSaveClick(Sender: TObject);
begin
  SaveDialog1.FileName := TabNotes.Tabs[FShown];
  if SaveDialog1.Execute then RichNote.Lines.SaveToFile(SaveDialog1.FileName);
end;
procedure TNotesForm.TabNotesChange(Sender: TObject);
begin
  ShowNote(TabNotes.TabIndex);
end;

procedure TNotesForm.RichNoteChange(Sender: TObject);
begin
  UpdateStats;
end;

{ a due date typed whole: the calendar shows it }
procedure TNotesForm.MaskDueChange(Sender: TObject);
var
  S: string;
  D: TDateTime;
begin
  S := MaskDue.Text;
  if Pos('_', S) > 0 then Exit;
  try
    D := EncodeDate(StrToInt(Copy(S, 7, 4)), StrToInt(Copy(S, 1, 2)), StrToInt(Copy(S, 4, 2)));
  except
    Exit;
  end;
  if D = FDue[FShown] then Exit;
  FDue[FShown] := D;
  CalendarDue.Date := D;
  FillSummary;
end;

procedure TNotesForm.CalendarDueClick(Sender: TObject);
begin
  FDue[FShown] := CalendarDue.Date;
  ShowDue;
end;

procedure TNotesForm.HeaderSummarySectionClick(HeaderControl: THeaderControl; Section: THeaderSection);
begin
  FSortBy := Section.Index;
  FillSummary;
end;

end.