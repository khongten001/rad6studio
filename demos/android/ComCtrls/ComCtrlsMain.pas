{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

unit ComCtrlsMain;

{ The common controls of ComCtrls: a page control whose List page holds a list view of fruit in columns - its rows
  added in code - and whose Slider page a track bar that a progress bar and a label follow; a download a timer moves on
  with StepIt; a status bar whose panels tell the page shown and what happened last. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ComCtrls;

type
  TComCtrlsForm = class(TForm)
    LabelTitle: TLabel;
    PageMore: TPageControl;
    SheetList: TTabSheet;
    ListFruit: TListView;
    SheetSlider: TTabSheet;
    TrackVolume: TTrackBar;
    LabelVolume: TLabel;
    ProgressVolume: TProgressBar;
    GroupBoxDownload: TGroupBox;
    ProgressDownload: TProgressBar;
    ButtonDownload: TButton;
    LabelDownload: TLabel;
    StatusBar1: TStatusBar;
    Timer1: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure PageMoreChange(Sender: TObject);
    procedure ListFruitSelectItem(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure TrackVolumeChange(Sender: TObject);
    procedure ButtonDownloadClick(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    procedure AddFruit(const Name, Colour, Season: string);
    procedure Status(const Text: string);
  end;

var
  ComCtrlsForm: TComCtrlsForm;

implementation

{$R *.dfm}

procedure TComCtrlsForm.AddFruit(const Name, Colour, Season: string);
var
  Item: TListItem;
begin
  Item := ListFruit.Items.Add;
  Item.Caption := Name;
  Item.SubItems.Add(Colour);
  Item.SubItems.Add(Season);
end;

procedure TComCtrlsForm.FormCreate(Sender: TObject);
begin
  AddFruit('Apple', 'Red', 'Autumn');
  AddFruit('Banana', 'Yellow', 'All year');
  AddFruit('Cherry', 'Dark red', 'Summer');
  AddFruit('Lemon', 'Yellow', 'Winter');
  AddFruit('Plum', 'Purple', 'Late summer');
  AddFruit('Grape', 'Green', 'Autumn');
  PageMoreChange(Self);
  Status('Ready');
end;

{ the status bar's first panel: what happened last; its second: the page shown }
procedure TComCtrlsForm.Status(const Text: string);
begin
  StatusBar1.Panels[0].Text := Text;
end;

procedure TComCtrlsForm.PageMoreChange(Sender: TObject);
begin
  StatusBar1.Panels[1].Text := PageMore.ActivePage.Caption;
end;

procedure TComCtrlsForm.ListFruitSelectItem(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if Selected then Status(Item.Caption + ': ' + Item.SubItems[0] + ', ' + Item.SubItems[1]);
end;

{ the slider's position shown by the progress bar and the label }
procedure TComCtrlsForm.TrackVolumeChange(Sender: TObject);
begin
  ProgressVolume.Position := TrackVolume.Position;
  LabelVolume.Caption := Format('Volume: %d of %d', [TrackVolume.Position, TrackVolume.Max]);
  Status(LabelVolume.Caption);
end;

procedure TComCtrlsForm.ButtonDownloadClick(Sender: TObject);
begin
  ProgressDownload.Position := 0;
  ButtonDownload.Enabled := False;
  LabelDownload.Caption := 'Downloading...';
  Status('Download started');
  Timer1.Enabled := True;
end;

{ a step of the download each tick, StepIt's Step at a time, until the bar is full }
procedure TComCtrlsForm.Timer1Timer(Sender: TObject);
begin
  ProgressDownload.StepIt;
  LabelDownload.Caption := Format('%d %%', [ProgressDownload.Position]);
  if ProgressDownload.Position >= ProgressDownload.Max then
  begin
    Timer1.Enabled := False;
    ButtonDownload.Enabled := True;
    LabelDownload.Caption := 'Done';
    Status('Download done');
  end;
end;

end.
