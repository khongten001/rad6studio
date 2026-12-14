object NameForm: TNameForm
  Left = 192
  Top = 107
  BorderStyle = bsDialog
  Caption = 'Your name'
  ClientHeight = 105
  ClientWidth = 280
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  OnCloseQuery = FormCloseQuery
  PixelsPerInch = 96
  TextHeight = 13
  object LabelName: TLabel
    Left = 12
    Top = 12
    Width = 94
    Height = 13
    Caption = 'What is your name?'
  end
  object EditName: TEdit
    Left = 12
    Top = 32
    Width = 256
    Height = 21
    TabOrder = 0
  end
  object ButtonOK: TButton
    Left = 112
    Top = 68
    Width = 75
    Height = 25
    Caption = 'OK'
    Default = True
    ModalResult = 1
    TabOrder = 1
  end
  object ButtonCancel: TButton
    Left = 193
    Top = 68
    Width = 75
    Height = 25
    Cancel = True
    Caption = 'Cancel'
    ModalResult = 2
    TabOrder = 2
  end
end
