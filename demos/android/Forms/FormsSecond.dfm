object SecondForm: TSecondForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Second form'
  ClientHeight = 640
  ClientWidth = 360
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  OnClose = FormClose
  OnShow = FormShow
  PixelsPerInch = 96
  TextHeight = 13
  object LabelTitle: TLabel
    Left = 8
    Top = 8
    Width = 92
    Height = 20
    Caption = 'Second form'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'MS Sans Serif'
    Font.Style = []
    ParentFont = False
  end
  object LabelInfo: TLabel
    Left = 8
    Top = 36
    Width = 344
    Height = 39
    AutoSize = False
    Caption =
      'A form shown with Show fills the screen over the one before it. ' +
      'Close or Back closes it, and the main form shows again.'
    WordWrap = True
  end
  object LabelShown: TLabel
    Left = 8
    Top = 84
    Width = 59
    Height = 13
    Caption = 'Shown once'
  end
  object ButtonClose: TButton
    Left = 8
    Top = 108
    Width = 104
    Height = 25
    Caption = 'Close'
    TabOrder = 0
    OnClick = ButtonCloseClick
  end
end
