object ScrollingForm: TScrollingForm
  Left = 192
  Top = 107
  Width = 376
  Height = 1079
  Caption = 'Scrolling Demo'
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  PixelsPerInch = 96
  TextHeight = 13
  object LabelInfo: TLabel
    Left = 8
    Top = 49
    Width = 344
    Height = 26
    AutoSize = False
    Caption = 'Scroll down the tasks: the tool bar above and the status bar below stay where they are.'
    WordWrap = True
  end
  object LabelEnd: TLabel
    Left = 8
    Top = 996
    Width = 134
    Height = 13
    Caption = 'This is the end of the form.'
  end
  object PanelTools: TPanel
    Left = 0
    Top = 0
    Width = 360
    Height = 41
    Align = alTop
    TabOrder = 0
    object LabelChecked: TLabel
      Left = 216
      Top = 14
      Width = 64
      Height = 13
      Caption = 'Done: 0 of 24'
    end
    object ButtonCheckAll: TButton
      Left = 8
      Top = 8
      Width = 96
      Height = 25
      Caption = 'Check all'
      TabOrder = 0
      OnClick = ButtonCheckAllClick
    end
    object ButtonClear: TButton
      Left = 112
      Top = 8
      Width = 96
      Height = 25
      Caption = 'Clear'
      TabOrder = 1
      OnClick = ButtonClearClick
    end
  end
  object CheckTask1: TCheckBox
    Left = 8
    Top = 84
    Width = 344
    Height = 17
    Caption = 'Water the plants'
    TabOrder = 1
    OnClick = TaskClick
  end
  object CheckTask2: TCheckBox
    Left = 8
    Top = 122
    Width = 344
    Height = 17
    Caption = 'Buy bread'
    TabOrder = 2
    OnClick = TaskClick
  end
  object CheckTask3: TCheckBox
    Left = 8
    Top = 160
    Width = 344
    Height = 17
    Caption = 'Call the plumber'
    TabOrder = 3
    OnClick = TaskClick
  end
  object CheckTask4: TCheckBox
    Left = 8
    Top = 198
    Width = 344
    Height = 17
    Caption = 'Answer the letters'
    TabOrder = 4
    OnClick = TaskClick
  end
  object CheckTask5: TCheckBox
    Left = 8
    Top = 236
    Width = 344
    Height = 17
    Caption = 'Walk the dog'
    TabOrder = 5
    OnClick = TaskClick
  end
  object CheckTask6: TCheckBox
    Left = 8
    Top = 274
    Width = 344
    Height = 17
    Caption = 'Pay the rent'
    TabOrder = 6
    OnClick = TaskClick
  end
  object CheckTask7: TCheckBox
    Left = 8
    Top = 312
    Width = 344
    Height = 17
    Caption = 'Fix the bicycle'
    TabOrder = 7
    OnClick = TaskClick
  end
  object CheckTask8: TCheckBox
    Left = 8
    Top = 350
    Width = 344
    Height = 17
    Caption = 'Clean the windows'
    TabOrder = 8
    OnClick = TaskClick
  end
  object CheckTask9: TCheckBox
    Left = 8
    Top = 388
    Width = 344
    Height = 17
    Caption = 'Book the tickets'
    TabOrder = 9
    OnClick = TaskClick
  end
  object CheckTask10: TCheckBox
    Left = 8
    Top = 426
    Width = 344
    Height = 17
    Caption = 'Return the books'
    TabOrder = 10
    OnClick = TaskClick
  end
  object CheckTask11: TCheckBox
    Left = 8
    Top = 464
    Width = 344
    Height = 17
    Caption = 'Bake a cake'
    TabOrder = 11
    OnClick = TaskClick
  end
  object CheckTask12: TCheckBox
    Left = 8
    Top = 502
    Width = 344
    Height = 17
    Caption = 'Write the report'
    TabOrder = 12
    OnClick = TaskClick
  end
  object CheckTask13: TCheckBox
    Left = 8
    Top = 540
    Width = 344
    Height = 17
    Caption = 'Back up the photos'
    TabOrder = 13
    OnClick = TaskClick
  end
  object CheckTask14: TCheckBox
    Left = 8
    Top = 578
    Width = 344
    Height = 17
    Caption = 'Iron the shirts'
    TabOrder = 14
    OnClick = TaskClick
  end
  object CheckTask15: TCheckBox
    Left = 8
    Top = 616
    Width = 344
    Height = 17
    Caption = 'Change the light bulb'
    TabOrder = 15
    OnClick = TaskClick
  end
  object CheckTask16: TCheckBox
    Left = 8
    Top = 654
    Width = 344
    Height = 17
    Caption = 'Visit grandma'
    TabOrder = 16
    OnClick = TaskClick
  end
  object CheckTask17: TCheckBox
    Left = 8
    Top = 692
    Width = 344
    Height = 17
    Caption = 'Plan the holiday'
    TabOrder = 17
    OnClick = TaskClick
  end
  object CheckTask18: TCheckBox
    Left = 8
    Top = 730
    Width = 344
    Height = 17
    Caption = 'Sort the mail'
    TabOrder = 18
    OnClick = TaskClick
  end
  object CheckTask19: TCheckBox
    Left = 8
    Top = 768
    Width = 344
    Height = 17
    Caption = 'Tidy the garage'
    TabOrder = 19
    OnClick = TaskClick
  end
  object CheckTask20: TCheckBox
    Left = 8
    Top = 806
    Width = 344
    Height = 17
    Caption = 'Cook dinner'
    TabOrder = 20
    OnClick = TaskClick
  end
  object CheckTask21: TCheckBox
    Left = 8
    Top = 844
    Width = 344
    Height = 17
    Caption = 'Practise the piano'
    TabOrder = 21
    OnClick = TaskClick
  end
  object CheckTask22: TCheckBox
    Left = 8
    Top = 882
    Width = 344
    Height = 17
    Caption = 'Read a chapter'
    TabOrder = 22
    OnClick = TaskClick
  end
  object CheckTask23: TCheckBox
    Left = 8
    Top = 920
    Width = 344
    Height = 17
    Caption = 'Feed the cat'
    TabOrder = 23
    OnClick = TaskClick
  end
  object CheckTask24: TCheckBox
    Left = 8
    Top = 958
    Width = 344
    Height = 17
    Caption = 'Go to bed early'
    TabOrder = 24
    OnClick = TaskClick
  end
  object StatusBar1: TStatusBar
    Left = 0
    Top = 1021
    Width = 360
    Height = 19
    Panels = <>
    SimplePanel = True
    SimpleText = 'Tap a task'
  end
end
