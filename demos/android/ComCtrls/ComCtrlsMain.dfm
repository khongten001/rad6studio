object ComCtrlsForm: TComCtrlsForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'ComCtrls Demo'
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
  PixelsPerInch = 96
  TextHeight = 13
  object LabelTitle: TLabel
    Left = 8
    Top = 8
    Width = 129
    Height = 20
    Caption = 'Common controls'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'MS Sans Serif'
    Font.Style = []
    ParentFont = False
  end
  object PageMore: TPageControl
    Left = 8
    Top = 36
    Width = 344
    Height = 260
    ActivePage = SheetList
    TabOrder = 0
    OnChange = PageMoreChange
    object SheetList: TTabSheet
      Caption = 'List'
      object ListFruit: TListView
        Left = 4
        Top = 4
        Width = 328
        Height = 224
        Columns = <
          item
            Caption = 'Fruit'
            Width = 100
          end
          item
            Caption = 'Colour'
            Width = 100
          end
          item
            Caption = 'Season'
            Width = 110
          end>
        TabOrder = 0
        ViewStyle = vsReport
        OnSelectItem = ListFruitSelectItem
      end
    end
    object SheetSlider: TTabSheet
      Caption = 'Slider'
      ImageIndex = 1
      object LabelVolume: TLabel
        Left = 8
        Top = 76
        Width = 83
        Height = 13
        Caption = 'Volume: 30 of 100'
      end
      object TrackVolume: TTrackBar
        Left = 4
        Top = 8
        Width = 328
        Height = 45
        Max = 100
        Frequency = 10
        Position = 30
        TabOrder = 0
        OnChange = TrackVolumeChange
      end
      object ProgressVolume: TProgressBar
        Left = 8
        Top = 100
        Width = 320
        Height = 16
        Position = 30
        TabOrder = 1
      end
    end
  end
  object GroupBoxDownload: TGroupBox
    Left = 8
    Top = 304
    Width = 344
    Height = 89
    Caption = 'Download'
    TabOrder = 1
    object LabelDownload: TLabel
      Left = 120
      Top = 58
      Width = 54
      Height = 13
      Caption = 'Not started'
    end
    object ProgressDownload: TProgressBar
      Left = 8
      Top = 24
      Width = 328
      Height = 16
      Step = 5
      TabOrder = 0
    end
    object ButtonDownload: TButton
      Left = 8
      Top = 52
      Width = 104
      Height = 25
      Caption = 'Start'
      TabOrder = 1
      OnClick = ButtonDownloadClick
    end
  end
  object StatusBar1: TStatusBar
    Left = 0
    Top = 621
    Width = 360
    Height = 19
    Panels = <
      item
        Width = 260
      end
      item
        Width = 50
      end>
  end
  object Timer1: TTimer
    Enabled = False
    Interval = 200
    OnTimer = Timer1Timer
    Left = 304
    Top = 8
  end
end
