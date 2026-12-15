object FormsMainForm: TFormsMainForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Forms Demo'
  ClientHeight = 640
  ClientWidth = 360
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  OnActivate = FormActivate
  OnDeactivate = FormDeactivate
  PixelsPerInch = 96
  TextHeight = 13
  object LabelTitle: TLabel
    Left = 8
    Top = 8
    Width = 133
    Height = 20
    Caption = 'Forms and dialogs'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'MS Sans Serif'
    Font.Style = []
    ParentFont = False
  end
  object LabelHello: TLabel
    Left = 8
    Top = 32
    Width = 117
    Height = 13
    Caption = 'Nobody has a name yet'
  end
  object LabelLog: TLabel
    Left = 8
    Top = 304
    Width = 68
    Height = 13
    Caption = 'What happened'
  end
  object GroupBoxForms: TGroupBox
    Left = 8
    Top = 56
    Width = 344
    Height = 57
    Caption = 'Forms'
    TabOrder = 0
    object ButtonSecond: TButton
      Left = 8
      Top = 20
      Width = 160
      Height = 25
      Caption = 'Show a form'
      TabOrder = 0
      OnClick = ButtonSecondClick
    end
    object ButtonName: TButton
      Left = 176
      Top = 20
      Width = 160
      Height = 25
      Caption = 'Ask a name'
      TabOrder = 1
      OnClick = ButtonNameClick
    end
  end
  object GroupBoxDialogs: TGroupBox
    Left = 8
    Top = 120
    Width = 344
    Height = 89
    Caption = 'Dialogs'
    TabOrder = 1
    object ButtonMessage: TButton
      Left = 8
      Top = 20
      Width = 160
      Height = 25
      Caption = 'ShowMessage'
      TabOrder = 0
      OnClick = ButtonMessageClick
    end
    object ButtonConfirm: TButton
      Left = 176
      Top = 20
      Width = 160
      Height = 25
      Caption = 'MessageDlg'
      TabOrder = 1
      OnClick = ButtonConfirmClick
    end
    object ButtonInput: TButton
      Left = 8
      Top = 52
      Width = 160
      Height = 25
      Caption = 'InputQuery'
      TabOrder = 2
      OnClick = ButtonInputClick
    end
    object ButtonError: TButton
      Left = 176
      Top = 52
      Width = 160
      Height = 25
      Caption = 'Raise an error'
      TabOrder = 3
      OnClick = ButtonErrorClick
    end
  end
  object ListLog: TListBox
    Left = 8
    Top = 324
    Width = 344
    Height = 304
    ItemHeight = 13
    TabOrder = 2
  end
  inline FrameApples: TCounterFrame
    Left = 8
    Top = 216
    Width = 344
    Height = 40
    TabOrder = 3
  end
  inline FramePears: TCounterFrame
    Left = 8
    Top = 256
    Width = 344
    Height = 40
    TabOrder = 4
    inherited LabelTitle: TLabel
      Width = 28
      Caption = 'Pears'
    end
  end
  object ApplicationEvents1: TApplicationEvents
    OnActivate = ApplicationEvents1Activate
    OnDeactivate = ApplicationEvents1Deactivate
    OnMinimize = ApplicationEvents1Minimize
    OnRestore = ApplicationEvents1Restore
    OnSettingChange = ApplicationEvents1SettingChange
    Left = 320
    Top = 8
  end
end
