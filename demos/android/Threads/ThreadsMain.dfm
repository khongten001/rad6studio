object ThreadsForm: TThreadsForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Threads Demo'
  ClientHeight = 640
  ClientWidth = 360
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  PixelsPerInch = 96
  TextHeight = 13
  object LabelTitle: TLabel
    Left = 8
    Top = 8
    Width = 57
    Height = 20
    Caption = 'Threads'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'MS Sans Serif'
    Font.Style = []
    ParentFont = False
  end
  object LabelInfo: TLabel
    Left = 8
    Top = 32
    Width = 344
    Height = 52
    AutoSize = False
    Caption =
      'Two worker threads count the prime numbers below 1 000 000, half e' +
      'ach. They show their progress through Synchronize and add to one' +
      ' total under a critical section; Pause holds them at an event.'
    WordWrap = True
  end
  object LabelMain: TLabel
    Left = 8
    Top = 268
    Width = 172
    Height = 13
    Caption = 'The main thread stays free: 0 ticks'
  end
  object GroupBoxWorkers: TGroupBox
    Left = 8
    Top = 92
    Width = 344
    Height = 129
    Caption = 'Workers'
    TabOrder = 0
    object LabelWorker1: TLabel
      Left = 8
      Top = 20
      Width = 113
      Height = 13
      Caption = 'Worker 1: not started'
    end
    object LabelWorker2: TLabel
      Left = 8
      Top = 62
      Width = 113
      Height = 13
      Caption = 'Worker 2: not started'
    end
    object LabelTotal: TLabel
      Left = 8
      Top = 104
      Width = 116
      Height = 13
      Caption = 'Primes found so far: 0'
    end
    object ProgressWorker1: TProgressBar
      Left = 8
      Top = 38
      Width = 328
      Height = 16
      TabOrder = 0
    end
    object ProgressWorker2: TProgressBar
      Left = 8
      Top = 80
      Width = 328
      Height = 16
      TabOrder = 1
    end
  end
  object ButtonStart: TButton
    Left = 8
    Top = 232
    Width = 104
    Height = 25
    Caption = 'Start'
    TabOrder = 1
    OnClick = ButtonStartClick
  end
  object ButtonPause: TButton
    Left = 128
    Top = 232
    Width = 104
    Height = 25
    Caption = 'Pause'
    Enabled = False
    TabOrder = 2
    OnClick = ButtonPauseClick
  end
  object ButtonStop: TButton
    Left = 248
    Top = 232
    Width = 104
    Height = 25
    Caption = 'Stop'
    Enabled = False
    TabOrder = 3
    OnClick = ButtonStopClick
  end
  object ListLog: TListBox
    Left = 8
    Top = 292
    Width = 344
    Height = 336
    ItemHeight = 13
    TabOrder = 4
  end
  object Timer1: TTimer
    Interval = 100
    OnTimer = Timer1Timer
    Left = 320
    Top = 8
  end
end
