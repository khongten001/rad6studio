object CounterFrame: TCounterFrame
  Left = 0
  Top = 0
  Width = 344
  Height = 40
  TabOrder = 0
  object LabelTitle: TLabel
    Left = 8
    Top = 13
    Width = 35
    Height = 13
    Caption = 'Apples'
  end
  object LabelCount: TLabel
    Left = 96
    Top = 13
    Width = 39
    Height = 13
    Caption = 'Taps: 0'
  end
  object ButtonAdd: TButton
    Left = 184
    Top = 8
    Width = 75
    Height = 25
    Caption = '+1'
    TabOrder = 0
    OnClick = ButtonAddClick
  end
  object ButtonReset: TButton
    Left = 264
    Top = 8
    Width = 75
    Height = 25
    Caption = 'Reset'
    TabOrder = 1
    OnClick = ButtonResetClick
  end
end