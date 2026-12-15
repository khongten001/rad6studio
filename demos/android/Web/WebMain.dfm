object WebForm: TWebForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Web'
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
  object PanelAddress: TPanel
    Left = 0
    Top = 0
    Width = 360
    Height = 41
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 0
    object EditAddress: TEdit
      Left = 8
      Top = 10
      Width = 280
      Height = 21
      TabOrder = 0
    end
    object ButtonGo: TButton
      Left = 296
      Top = 8
      Width = 56
      Height = 25
      Caption = 'Go'
      Default = True
      TabOrder = 1
      OnClick = ButtonGoClick
    end
  end
  object PanelNavigate: TPanel
    Left = 0
    Top = 41
    Width = 360
    Height = 33
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 1
    object ButtonBack: TButton
      Left = 8
      Top = 0
      Width = 81
      Height = 25
      Caption = 'Back'
      Enabled = False
      TabOrder = 0
      OnClick = ButtonBackClick
    end
    object ButtonForward: TButton
      Left = 95
      Top = 0
      Width = 81
      Height = 25
      Caption = 'Forward'
      Enabled = False
      TabOrder = 1
      OnClick = ButtonForwardClick
    end
    object ButtonReload: TButton
      Left = 182
      Top = 0
      Width = 81
      Height = 25
      Caption = 'Reload'
      TabOrder = 2
      OnClick = ButtonReloadClick
    end
    object ButtonStop: TButton
      Left = 269
      Top = 0
      Width = 83
      Height = 25
      Caption = 'Stop'
      TabOrder = 3
      OnClick = ButtonStopClick
    end
  end
  object ProgressBar1: TProgressBar
    Left = 0
    Top = 74
    Width = 360
    Height = 4
    Align = alTop
    TabOrder = 2
  end
  object StatusBar1: TStatusBar
    Left = 0
    Top = 621
    Width = 360
    Height = 19
    Panels = <>
    SimplePanel = True
  end
  object WebBrowser1: TWebBrowser
    Left = 0
    Top = 78
    Width = 360
    Height = 543
    Align = alClient
    TabOrder = 3
    OnBeforeNavigate2 = WebBrowser1BeforeNavigate2
    OnCommandStateChange = WebBrowser1CommandStateChange
    OnTitleChange = WebBrowser1TitleChange
    OnProgressChange = WebBrowser1ProgressChange
    OnDocumentComplete = WebBrowser1DocumentComplete
  end
end