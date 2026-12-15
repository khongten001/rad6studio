object ActionsForm: TActionsForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Actions Demo'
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
    Left = 16
    Top = 8
    Width = 47
    Height = 20
    Caption = 'Notes'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'MS Sans Serif'
    Font.Style = []
    ParentFont = False
  end
  object LabelSize: TLabel
    Left = 16
    Top = 360
    Width = 33
    Height = 13
    Caption = 'Size 12'
  end
  object LabelColor: TLabel
    Left = 16
    Top = 392
    Width = 24
    Height = 13
    Caption = 'Color'
  end
  object LabelStatus: TLabel
    Left = 16
    Top = 608
    Width = 41
    Height = 13
    Caption = 'No notes'
  end
  object EditTitle: TLabeledEdit
    Left = 16
    Top = 56
    Width = 328
    Height = 21
    EditLabel.Width = 20
    EditLabel.Height = 13
    EditLabel.Caption = 'Title'
    TabOrder = 0
  end
  object EditNote: TLabeledEdit
    Left = 16
    Top = 100
    Width = 328
    Height = 21
    EditLabel.Width = 23
    EditLabel.Height = 13
    EditLabel.Caption = 'Note'
    TabOrder = 1
  end
  object ButtonAdd: TButton
    Left = 16
    Top = 132
    Width = 75
    Height = 25
    Action = ActionAdd
    TabOrder = 2
  end
  object ButtonClear: TButton
    Left = 104
    Top = 132
    Width = 75
    Height = 25
    Action = ActionClear
    TabOrder = 3
  end
  object CheckBold: TCheckBox
    Left = 200
    Top = 136
    Width = 97
    Height = 17
    Action = ActionBold
    TabOrder = 4
  end
  object ListNotes: TListBox
    Left = 16
    Top = 168
    Width = 328
    Height = 177
    ItemHeight = 13
    TabOrder = 5
  end
  object ScrollSize: TScrollBar
    Left = 64
    Top = 358
    Width = 280
    Height = 17
    Max = 36
    Min = 8
    PageSize = 0
    Position = 12
    TabOrder = 6
    OnChange = ScrollSizeChange
  end
  object ColorText: TColorBox
    Left = 64
    Top = 388
    Width = 145
    Height = 22
    Style = [cbStandardColors, cbExtendedColors, cbPrettyNames]
    ItemHeight = 16
    TabOrder = 7
    OnChange = ColorTextChange
  end
  object StaticPreview: TStaticText
    Left = 16
    Top = 424
    Width = 328
    Height = 169
    Alignment = taCenter
    AutoSize = False
    BorderStyle = sbsSingle
    Caption = 'Delphi 6 on Android'
    TabOrder = 8
  end
  object ActionList1: TActionList
    Left = 280
    Top = 8
    object ActionAdd: TAction
      Caption = 'Add'
      OnExecute = ActionAddExecute
      OnUpdate = ActionAddUpdate
    end
    object ActionClear: TAction
      Caption = 'Clear'
      OnExecute = ActionClearExecute
      OnUpdate = ActionClearUpdate
    end
    object ActionBold: TAction
      AutoCheck = True
      Caption = 'Bold'
      OnExecute = ActionBoldExecute
    end
  end
  object MainMenu1: TMainMenu
    Left = 312
    Top = 8
    object MenuNotes: TMenuItem
      Caption = 'Notes'
      object MenuAdd: TMenuItem
        Action = ActionAdd
      end
      object MenuClear: TMenuItem
        Action = ActionClear
      end
      object MenuBold: TMenuItem
        Action = ActionBold
        AutoCheck = True
      end
    end
  end
end