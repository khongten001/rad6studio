object MediaForm: TMediaForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Media'
  ClientHeight = 640
  ClientWidth = 360
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  PixelsPerInch = 96
  TextHeight = 13
  object LabelTime: TLabel
    Left = 8
    Top = 286
    Width = 56
    Height = 13
    Caption = '0:00 / 0:00'
  end
  object LabelStatus: TLabel
    Left = 8
    Top = 344
    Width = 49
    Height = 13
    Caption = 'Not ready'
  end
  object PanelDisplay: TPanel
    Left = 8
    Top = 8
    Width = 344
    Height = 194
    Caption = 'Open a sound or a video'
    Color = clBlack
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWhite
    Font.Height = -11
    Font.Name = 'MS Sans Serif'
    Font.Style = []
    ParentFont = False
    TabOrder = 0
  end
  object MediaPlayer1: TMediaPlayer
    Left = 8
    Top = 210
    Width = 253
    Height = 30
    Display = PanelDisplay
    TabOrder = 1
    OnPostClick = MediaPlayer1PostClick
    OnNotify = MediaPlayer1Notify
  end
  object TrackPosition: TTrackBar
    Left = 8
    Top = 248
    Width = 344
    Height = 33
    Max = 1000
    TabOrder = 2
    TickStyle = tsNone
    OnChange = TrackPositionChange
  end
  object ButtonOpen: TButton
    Left = 8
    Top = 308
    Width = 120
    Height = 25
    Caption = 'Open a file...'
    TabOrder = 3
    OnClick = ButtonOpenClick
  end
  object ButtonTone: TButton
    Left = 136
    Top = 308
    Width = 120
    Height = 25
    Caption = 'Play a tone'
    TabOrder = 4
    OnClick = ButtonToneClick
  end
  object OpenDialog1: TOpenDialog
    Filter = 
      'Sounds and videos|*.mp3;*.wav;*.ogg;*.m4a;*.aac;*.flac;*.mid;*.mp4;*.3gp;*.webm;*.mkv|All files' +
      ' (*.*)|*.*'
    Left = 296
    Top = 344
  end
  object Timer1: TTimer
    Interval = 250
    OnTimer = Timer1Timer
    Left = 328
    Top = 344
  end
end