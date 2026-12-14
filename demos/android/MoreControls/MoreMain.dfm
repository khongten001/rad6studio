object MoreMainForm: TMoreMainForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'More Controls'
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
    Width = 103
    Height = 20
    Caption = 'More controls'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'MS Sans Serif'
    Font.Style = []
    ParentFont = False
  end
  object SpeedBold: TSpeedButton
    Left = 8
    Top = 36
    Width = 28
    Height = 25
    AllowAllUp = True
    GroupIndex = 1
    Caption = 'B'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -11
    Font.Name = 'MS Sans Serif'
    Font.Style = [fsBold]
    ParentFont = False
    OnClick = SpeedStyleClick
  end
  object SpeedItalic: TSpeedButton
    Left = 40
    Top = 36
    Width = 28
    Height = 25
    AllowAllUp = True
    GroupIndex = 2
    Caption = 'I'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -11
    Font.Name = 'MS Sans Serif'
    Font.Style = [fsItalic]
    ParentFont = False
    OnClick = SpeedStyleClick
  end
  object SpeedLeft: TSpeedButton
    Left = 80
    Top = 36
    Width = 52
    Height = 25
    GroupIndex = 3
    Down = True
    Caption = 'Left'
    OnClick = SpeedAlignClick
  end
  object SpeedCenter: TSpeedButton
    Left = 136
    Top = 36
    Width = 52
    Height = 25
    GroupIndex = 3
    Caption = 'Center'
    OnClick = SpeedAlignClick
  end
  object SpeedRight: TSpeedButton
    Left = 192
    Top = 36
    Width = 52
    Height = 25
    GroupIndex = 3
    Caption = 'Right'
    OnClick = SpeedAlignClick
  end
  object LabelSample: TLabel
    Left = 8
    Top = 68
    Width = 59
    Height = 13
    Caption = 'Sample text'
  end
  object LabelQuantity: TLabel
    Left = 8
    Top = 227
    Width = 39
    Height = 13
    Caption = 'Quantity'
  end
  object LabelStatus: TLabel
    Left = 8
    Top = 556
    Width = 69
    Height = 13
    Caption = 'Tap a control'
  end
  object CheckListToDo: TCheckListBox
    Left = 8
    Top = 88
    Width = 168
    Height = 97
    OnClickCheck = CheckListToDoClickCheck
    ItemHeight = 13
    Items.Strings = (
      'Buy paper'
      'Call the printer'
      'Send the order'
      'Book the room')
    TabOrder = 0
  end
  object TreeFolders: TTreeView
    Left = 184
    Top = 88
    Width = 168
    Height = 97
    Indent = 19
    TabOrder = 1
    OnChange = TreeFoldersChange
  end
  object PickerDate: TDateTimePicker
    Left = 8
    Top = 192
    Width = 168
    Height = 21
    Date = 46369.000000000000000000
    Time = 46369.000000000000000000
    TabOrder = 2
    OnChange = PickerChange
  end
  object PickerTime: TDateTimePicker
    Left = 184
    Top = 192
    Width = 168
    Height = 21
    Date = 46369.437500000000000000
    Time = 46369.437500000000000000
    Kind = dtkTime
    TabOrder = 3
    OnChange = PickerChange
  end
  object EditQuantity: TEdit
    Left = 64
    Top = 224
    Width = 49
    Height = 21
    TabOrder = 4
    Text = '1'
  end
  object UpDownQuantity: TUpDown
    Left = 113
    Top = 224
    Width = 16
    Height = 21
    Associate = EditQuantity
    Min = 1
    Max = 99
    Position = 1
    TabOrder = 5
    OnClick = UpDownQuantityClick
  end
  object GridOrder: TStringGrid
    Left = 8
    Top = 252
    Width = 344
    Height = 113
    ColCount = 3
    DefaultColWidth = 110
    DefaultRowHeight = 20
    FixedCols = 0
    Options = [goFixedVertLine, goFixedHorzLine, goVertLine, goHorzLine, goEditing]
    TabOrder = 6
    OnSetEditText = GridOrderSetEditText
  end
  object PanelSides: TPanel
    Left = 8
    Top = 372
    Width = 344
    Height = 56
    TabOrder = 7
    object SplitterSides: TSplitter
      Left = 121
      Top = 1
      Height = 54
      OnMoved = SplitterSidesMoved
    end
    object PanelLeft: TPanel
      Left = 1
      Top = 1
      Width = 120
      Height = 54
      Align = alLeft
      Caption = 'Drag the line'
      TabOrder = 0
    end
    object PanelRight: TPanel
      Left = 124
      Top = 1
      Width = 219
      Height = 54
      Align = alClient
      Caption = 'The other side'
      TabOrder = 1
    end
  end
  object ScrollShapes: TScrollBox
    Left = 8
    Top = 436
    Width = 344
    Height = 76
    TabOrder = 8
    object Shape1: TShape
      Left = 8
      Top = 8
      Width = 64
      Height = 56
      Brush.Color = clSkyBlue
      Shape = stRectangle
    end
    object Shape2: TShape
      Left = 80
      Top = 8
      Width = 64
      Height = 56
      Brush.Color = clMoneyGreen
      Shape = stEllipse
    end
    object Shape3: TShape
      Left = 152
      Top = 8
      Width = 64
      Height = 56
      Brush.Color = clCream
      Shape = stRoundRect
    end
    object Shape4: TShape
      Left = 224
      Top = 8
      Width = 64
      Height = 56
      Brush.Color = clYellow
      Shape = stCircle
    end
    object Shape5: TShape
      Left = 296
      Top = 8
      Width = 64
      Height = 56
      Brush.Color = 13421823
      Shape = stSquare
    end
    object Shape6: TShape
      Left = 368
      Top = 8
      Width = 64
      Height = 56
      Brush.Color = 16769216
      Shape = stRoundSquare
    end
  end
  object BitBtnReset: TBitBtn
    Left = 8
    Top = 520
    Width = 100
    Height = 25
    Caption = 'Reset'
    TabOrder = 9
    OnClick = BitBtnResetClick
    Kind = bkRetry
  end
  object BitBtnHelp: TBitBtn
    Left = 116
    Top = 520
    Width = 100
    Height = 25
    TabOrder = 10
    OnClick = BitBtnHelpClick
    Kind = bkHelp
  end
  object ImageFolders: TImageList
    Left = 320
    Top = 600
  end
end