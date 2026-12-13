object Form1: TForm1
  Left = 192
  Top = 107
  Width = 360
  Height = 640
  Caption = 'DFM Demo'
  Color = clBtnFace
  PixelsPerInch = 96
  TextHeight = 13
  object LabelName: TLabel
    Left = 12
    Top = 16
    Width = 60
    Height = 16
    Caption = 'Your name'
  end
  object EditName: TEdit
    Left = 12
    Top = 40
    Width = 320
    Height = 24
    Text = 'Delphi'
    TabOrder = 0
  end
  object ButtonHello: TButton
    Left = 12
    Top = 76
    Width = 140
    Height = 40
    Caption = 'Say hello'
    TabOrder = 1
  end
  object ListFruit: TListBox
    Left = 12
    Top = 128
    Width = 320
    Height = 200
    ItemHeight = 18
    TabOrder = 2
    Items.Strings = (
      'Apple'
      'Banana'
      'Cherry'
      'Grape')
  end
  object CheckAgree: TCheckBox
    Left = 12
    Top = 340
    Width = 260
    Height = 20
    Caption = 'I agree'
    Checked = True
    State = cbChecked
    TabOrder = 3
  end
end
