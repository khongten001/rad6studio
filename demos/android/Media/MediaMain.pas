{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

unit MediaMain;

{ A media player: a sound or a video chosen with the open dialog - Android's document picker -, or a tone the program
  writes as a WAV file, played by TMediaPlayer; a video shows in the black panel above its buttons. A track bar follows
  the position and moves it, the label under it tells the time, the status line the player's mode and its last
  notification. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ComCtrls,
  MPlayer;

type
  TMediaForm = class(TForm)
    PanelDisplay: TPanel;
    MediaPlayer1: TMediaPlayer;
    TrackPosition: TTrackBar;
    LabelTime: TLabel;
    ButtonOpen: TButton;
    ButtonTone: TButton;
    LabelStatus: TLabel;
    OpenDialog1: TOpenDialog;
    Timer1: TTimer;
    procedure ButtonOpenClick(Sender: TObject);
    procedure ButtonToneClick(Sender: TObject);
    procedure MediaPlayer1Notify(Sender: TObject);
    procedure MediaPlayer1PostClick(Sender: TObject; Button: TMPBtnType);
    procedure TrackPositionChange(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    FFollowing: Boolean;           // the track bar set by the timer, not by the user
    procedure OpenFile(const Name: string);
    procedure ShowStatus;
  end;

var
  MediaForm: TMediaForm;

implementation

{$R *.dfm}

const
  ModeNames: array[TMPModes] of string = ('Not ready', 'Stopped', 'Playing', 'Recording', 'Seeking', 'Paused', 'Open');
  NotifyNames: array[TMPNotifyValues] of string = ('successful', 'superseded', 'aborted', 'failed');

function TimeText(Ms: Integer): string;
begin
  Result := Format('%d:%.2d', [Ms div 60000, Ms div 1000 mod 60]);
end;

procedure TMediaForm.ShowStatus;
begin
  LabelStatus.Caption := ModeNames[MediaPlayer1.Mode];
end;

{ the file opened and played, its end notified }
procedure TMediaForm.OpenFile(const Name: string);
begin
  MediaPlayer1.FileName := Name;
  try
    MediaPlayer1.Open;
  except
    on E: Exception do
    begin
      ShowMessage(E.Message);
      Exit;
    end;
  end;
  PanelDisplay.Caption := ExtractFileName(Name);
  MediaPlayer1.Notify := True;
  MediaPlayer1.Play;
  ShowStatus;
end;

procedure TMediaForm.ButtonOpenClick(Sender: TObject);
begin
  if OpenDialog1.Execute then OpenFile(OpenDialog1.FileName);
end;

{ two seconds of a chord rising from A, 8000 samples a second, 8 bits, written as a WAV file }
procedure TMediaForm.ButtonToneClick(Sender: TObject);
const
  Rate = 8000;
  Count = 16000;
var
  S: TFileStream;
  B: array of Byte;
  I, V: Integer;
  W: Word;
  F: Double;
  Name: string;
begin
  Name := ExpandFileName('tone.wav');
  S := TFileStream.Create(Name, fmCreate);
  try
    S.Write('RIFF', 4);
    V := 36 + Count;
    S.Write(V, 4);
    S.Write('WAVEfmt ', 8);
    V := 16;
    S.Write(V, 4);
    W := 1;
    S.Write(W, 2);
    S.Write(W, 2);
    V := Rate;
    S.Write(V, 4);
    S.Write(V, 4);
    W := 1;
    S.Write(W, 2);
    W := 8;
    S.Write(W, 2);
    S.Write('data', 4);
    V := Count;
    S.Write(V, 4);
    SetLength(B, Count);
    for I := 0 to Count - 1 do
    begin
      F := 440 * (1 + I / Count);
      B[I] := 128 + Round(30 * Sin(I * 2 * Pi * F / Rate) + 20 * Sin(I * 2 * Pi * F * 1.5 / Rate));
    end;
    S.Write(B[0], Count);
  finally
    S.Free;
  end;
  PanelDisplay.Caption := 'A tone';
  OpenFile(Name);
end;

procedure TMediaForm.MediaPlayer1Notify(Sender: TObject);
begin
  ShowStatus;
  LabelStatus.Caption := LabelStatus.Caption + ' - ' + NotifyNames[MediaPlayer1.NotifyValue];
end;

procedure TMediaForm.MediaPlayer1PostClick(Sender: TObject; Button: TMPBtnType);
begin
  ShowStatus;
end;

{ a move of the user's: the player's position }
procedure TMediaForm.TrackPositionChange(Sender: TObject);
begin
  if FFollowing or (MediaPlayer1.Length = 0) then Exit;
  MediaPlayer1.Position := Int64(TrackPosition.Position) * MediaPlayer1.Length div TrackPosition.Max;
end;

{ the track bar and the time following the player }
procedure TMediaForm.Timer1Timer(Sender: TObject);
begin
  if MediaPlayer1.Length = 0 then Exit;
  FFollowing := True;
  try
    TrackPosition.Position := Int64(MediaPlayer1.Position) * TrackPosition.Max div MediaPlayer1.Length;
  finally
    FFollowing := False;
  end;
  LabelTime.Caption := TimeText(MediaPlayer1.Position) + ' / ' + TimeText(MediaPlayer1.Length);
end;

end.