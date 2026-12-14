object ControlsForm: TControlsForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Controls Demo'
  ClientHeight = 640
  ClientWidth = 360
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  Menu = MainMenu1
  OldCreateOrder = False
  OnCreate = FormCreate
  PixelsPerInch = 96
  TextHeight = 13
  object LabelTitle: TLabel
    Left = 8
    Top = 8
    Width = 127
    Height = 20
    Caption = 'Standard controls'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'MS Sans Serif'
    Font.Style = []
    ParentFont = False
    PopupMenu = PopupMenu1
  end
  object LabelClock: TLabel
    Left = 8
    Top = 30
    Width = 99
    Height = 13
    Caption = 'The time comes here'
  end
  object Bevel1: TBevel
    Left = 8
    Top = 46
    Width = 344
    Height = 2
    Shape = bsTopLine
  end
  object GroupBoxButtons: TGroupBox
    Left = 8
    Top = 52
    Width = 344
    Height = 57
    Caption = 'Buttons'
    TabOrder = 0
    object ButtonHello: TButton
      Left = 8
      Top = 20
      Width = 104
      Height = 25
      Caption = 'Say hello'
      TabOrder = 0
      OnClick = ButtonHelloClick
    end
    object ButtonCount: TButton
      Left = 120
      Top = 20
      Width = 104
      Height = 25
      Caption = 'Count'
      TabOrder = 1
      OnClick = ButtonCountClick
    end
    object ButtonLocked: TButton
      Left = 232
      Top = 20
      Width = 104
      Height = 25
      Caption = 'Locked'
      Enabled = False
      TabOrder = 2
      OnClick = ButtonLockedClick
    end
  end
  object GroupBoxText: TGroupBox
    Left = 8
    Top = 116
    Width = 344
    Height = 121
    Caption = 'Text'
    TabOrder = 1
    object LabelName: TLabel
      Left = 8
      Top = 24
      Width = 28
      Height = 13
      Caption = 'Name'
    end
    object EditName: TEdit
      Left = 56
      Top = 20
      Width = 280
      Height = 21
      TabOrder = 0
      Text = 'Delphi'
      OnChange = EditNameChange
    end
    object MemoNotes: TMemo
      Left = 8
      Top = 48
      Width = 328
      Height = 61
      Lines.Strings = (
        'Your notes. They stay while the program runs.')
      TabOrder = 1
    end
  end
  object GroupBoxChoices: TGroupBox
    Left = 8
    Top = 244
    Width = 344
    Height = 89
    Caption = 'Choices'
    TabOrder = 2
    object CheckUnlock: TCheckBox
      Left = 8
      Top = 20
      Width = 160
      Height = 17
      Caption = 'Unlock the third button'
      TabOrder = 0
      OnClick = CheckUnlockClick
    end
    object CheckNotes: TCheckBox
      Left = 8
      Top = 42
      Width = 160
      Height = 17
      Caption = 'Show the notes'
      Checked = True
      State = cbChecked
      TabOrder = 1
      OnClick = CheckNotesClick
    end
    object CheckAlways: TCheckBox
      Left = 8
      Top = 64
      Width = 160
      Height = 17
      Caption = 'Always on'
      Checked = True
      Enabled = False
      State = cbChecked
      TabOrder = 2
    end
    object RadioSmall: TRadioButton
      Left = 184
      Top = 20
      Width = 152
      Height = 17
      Caption = 'Small notes'
      TabOrder = 3
      OnClick = NotesSizeClick
    end
    object RadioNormal: TRadioButton
      Left = 184
      Top = 42
      Width = 152
      Height = 17
      Caption = 'Normal notes'
      Checked = True
      TabOrder = 4
      TabStop = True
      OnClick = NotesSizeClick
    end
    object RadioLarge: TRadioButton
      Left = 184
      Top = 64
      Width = 152
      Height = 17
      Caption = 'Large notes'
      TabOrder = 5
      OnClick = NotesSizeClick
    end
  end
  object GroupBoxLists: TGroupBox
    Left = 8
    Top = 340
    Width = 344
    Height = 121
    Caption = 'Lists'
    TabOrder = 3
    object LabelPicked: TLabel
      Left = 176
      Top = 52
      Width = 103
      Height = 13
      Caption = 'Pick a colour or a fruit'
    end
    object ListColours: TListBox
      Left = 8
      Top = 20
      Width = 160
      Height = 93
      ItemHeight = 13
      Items.Strings = (
        'Red'
        'Orange'
        'Yellow'
        'Green'
        'Blue'
        'Purple')
      TabOrder = 0
      OnClick = ListColoursClick
    end
    object ComboFruit: TComboBox
      Left = 176
      Top = 20
      Width = 160
      Height = 21
      ItemHeight = 13
      ItemIndex = 0
      TabOrder = 1
      Text = 'Apple'
      OnChange = ComboFruitChange
      Items.Strings = (
        'Apple'
        'Banana'
        'Cherry'
        'Grape')
    end
    object ComboOff: TComboBox
      Left = 176
      Top = 76
      Width = 160
      Height = 21
      Enabled = False
      ItemHeight = 13
      TabOrder = 2
      Text = 'Not available'
    end
  end
  object RadioGroupClock: TRadioGroup
    Left = 8
    Top = 468
    Width = 168
    Height = 97
    Caption = 'Clock'
    ItemIndex = 0
    Items.Strings = (
      'Every second'
      'Every five seconds')
    TabOrder = 4
    OnClick = RadioGroupClockClick
  end
  object PanelTap: TPanel
    Left = 184
    Top = 468
    Width = 168
    Height = 97
    Caption = 'Tap me'
    TabOrder = 5
    OnClick = PanelTapClick
  end
  object Bevel2: TBevel
    Left = 8
    Top = 576
    Width = 344
    Height = 2
    Shape = bsTopLine
  end
  object LabelStatus: TLabel
    Left = 8
    Top = 584
    Width = 31
    Height = 13
    Caption = 'Ready'
  end
  object Timer1: TTimer
    OnTimer = Timer1Timer
    Left = 304
    Top = 600
  end
  object MainMenu1: TMainMenu
    Left = 240
    Top = 600
    object MenuDemo: TMenuItem
      Caption = 'Demo'
      object MenuAbout: TMenuItem
        Caption = 'About'
        OnClick = MenuAboutClick
      end
      object MenuReset: TMenuItem
        Caption = 'Reset'
        OnClick = MenuResetClick
      end
    end
  end
  object PopupMenu1: TPopupMenu
    Left = 176
    Top = 600
    object PopupAbout: TMenuItem
      Caption = 'About'
      OnClick = MenuAboutClick
    end
  end
end
