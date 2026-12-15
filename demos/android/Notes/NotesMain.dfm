object NotesForm: TNotesForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Notes'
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
  OnDestroy = FormDestroy
  PixelsPerInch = 96
  TextHeight = 13
  object LabelDue: TLabel
    Left = 8
    Top = 232
    Width = 23
    Height = 13
    Caption = 'Due:'
    FocusControl = MaskDue
  end
  object ToolBar1: TToolBar
    Left = 0
    Top = 0
    Width = 360
    Height = 29
    ButtonHeight = 29
    ButtonWidth = 43
    Caption = 'ToolBar1'
    ShowCaptions = True
    TabOrder = 0
    object ButtonBold: TToolButton
      Left = 0
      Top = 0
      Caption = 'Bold'
      OnClick = ButtonBoldClick
    end
    object ButtonItalic: TToolButton
      Left = 43
      Top = 0
      Caption = 'Italic'
      OnClick = ButtonItalicClick
    end
    object ButtonFont: TToolButton
      Left = 86
      Top = 0
      Caption = 'Font'
      OnClick = ButtonFontClick
    end
    object ButtonColour: TToolButton
      Left = 129
      Top = 0
      Caption = 'Colour'
      DropdownMenu = PopupColours
      Style = tbsDropDown
      OnClick = ButtonColourClick
    end
    object ButtonSep: TToolButton
      Left = 187
      Top = 0
      Width = 8
      Caption = 'ButtonSep'
      Style = tbsSeparator
    end
    object ButtonFind: TToolButton
      Left = 195
      Top = 0
      Caption = 'Find'
      OnClick = ButtonFindClick
    end
  end
  object TabNotes: TTabControl
    Left = 8
    Top = 36
    Width = 344
    Height = 24
    TabOrder = 1
    Tabs.Strings = (
      'Shopping'
      'Work'
      'Ideas')
    TabIndex = 0
    OnChange = TabNotesChange
  end
  object RichNote: TRichEdit
    Left = 8
    Top = 64
    Width = 344
    Height = 156
    HideSelection = False
    ScrollBars = ssVertical
    TabOrder = 2
    OnChange = RichNoteChange
  end
  object MaskDue: TMaskEdit
    Left = 40
    Top = 228
    Width = 81
    Height = 21
    EditMask = '!99/99/0000;1;_'
    MaxLength = 10
    TabOrder = 3
    Text = '  /  /    '
    OnChange = MaskDueChange
  end
  object CalendarDue: TMonthCalendar
    Left = 8
    Top = 256
    Width = 191
    Height = 154
    Date = 46369.000000000000000000
    TabOrder = 4
    OnClick = CalendarDueClick
  end
  object ValueStats: TValueListEditor
    Left = 208
    Top = 256
    Width = 144
    Height = 81
    Strings.Strings = (
      'Words='
      'Characters='
      'Lines=')
    TabOrder = 5
    TitleCaptions.Strings = (
      'Count'
      'Value')
  end
  object HeaderSummary: THeaderControl
    Left = 8
    Top = 420
    Width = 344
    Height = 17
    Align = alNone
    Sections = <
      item
        ImageIndex = -1
        Text = 'Note'
        Width = 120
      end
      item
        ImageIndex = -1
        Text = 'Words'
        Width = 100
      end
      item
        ImageIndex = -1
        Text = 'Due'
        Width = 124
      end>
    OnSectionClick = HeaderSummarySectionClick
  end
  object ListSummary: TListBox
    Left = 8
    Top = 440
    Width = 344
    Height = 56
    ItemHeight = 13
    TabOrder = 6
  end
  object PopupColours: TPopupMenu
    Left = 296
    Top = 512
    object ItemRed: TMenuItem
      Tag = 255
      Caption = 'Red'
      OnClick = ItemColourClick
    end
    object ItemBlue: TMenuItem
      Tag = 16711680
      Caption = 'Blue'
      OnClick = ItemColourClick
    end
    object ItemGreen: TMenuItem
      Tag = 32768
      Caption = 'Green'
      OnClick = ItemColourClick
    end
    object ItemMore: TMenuItem
      Caption = 'More Colours...'
      OnClick = ItemMoreClick
    end
  end
  object MainMenu1: TMainMenu
    Left = 264
    Top = 512
    object MenuNote: TMenuItem
      Caption = 'Note'
      object ItemOpen: TMenuItem
        Caption = 'Open...'
        OnClick = ItemOpenClick
      end
      object ItemSave: TMenuItem
        Caption = 'Save As...'
        OnClick = ItemSaveClick
      end
      object ItemReplace: TMenuItem
        Caption = 'Replace...'
        OnClick = ItemReplaceClick
      end
    end
  end
  object FindDialog1: TFindDialog
    OnFind = FindDialog1Find
    Left = 232
    Top = 512
  end
  object ReplaceDialog1: TReplaceDialog
    OnFind = FindDialog1Find
    OnReplace = ReplaceDialog1Replace
    Left = 200
    Top = 512
  end
  object FontDialog1: TFontDialog
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -11
    Font.Name = 'MS Sans Serif'
    Font.Style = []
    Left = 168
    Top = 512
  end
  object ColorDialog1: TColorDialog
    Left = 136
    Top = 512
  end
  object OpenDialog1: TOpenDialog
    Filter = 'Text files (*.txt)|*.txt|All files (*.*)|*.*'
    Left = 104
    Top = 512
  end
  object SaveDialog1: TSaveDialog
    DefaultExt = 'txt'
    Filter = 'Text files (*.txt)|*.txt'
    Left = 72
    Top = 512
  end
end