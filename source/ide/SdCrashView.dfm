inherited CrashReportsView: TCrashReportsView
  Left = 0
  Top = 0
  BorderStyle = bsNone
  Caption = 'Crash Reports'
  ClientHeight = 160
  ClientWidth = 640
  Color = clBtnFace
  DefaultMonitor = dmDesktop
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  OldCreateOrder = False
  PixelsPerInch = 96
  TextHeight = 15
  object Bar: TToolBar
    Left = 0
    Top = 0
    Width = 640
    Height = 24
    Align = alNone
    Caption = 'Crash Reports'
    EdgeBorders = []
    Flat = True
    List = True
    ParentShowHint = False
    ShowHint = True
    TabOrder = 0
    Wrapable = False
    Transparent = False
    object tbGoto: TToolButton
      Left = 0
      Top = 0
      Action = aCrashGoto
    end
    object tbRefresh: TToolButton
      Left = 23
      Top = 0
      Action = aCrashRefresh
    end
    object tbOpen: TToolButton
      Left = 46
      Top = 0
      Action = aCrashOpen
    end
    object tbSep1: TToolButton
      Left = 69
      Top = 0
      Width = 8
      Style = tbsSeparator
    end
    object tbExpand: TToolButton
      Left = 77
      Top = 0
      Action = aCrashExpand
    end
    object tbCollapse: TToolButton
      Left = 100
      Top = 0
      Action = aCrashCollapse
    end
    object tbSep2: TToolButton
      Left = 123
      Top = 0
      Width = 8
      Style = tbsSeparator
    end
    object tbCopy: TToolButton
      Left = 131
      Top = 0
      Action = aCrashCopy
    end
    object tbSave: TToolButton
      Left = 154
      Top = 0
      Action = aCrashSave
    end
    object tbDelete: TToolButton
      Left = 177
      Top = 0
      Action = aCrashDelete
    end
  end
  object CrashList: TListView
    Left = 0
    Top = 24
    Width = 640
    Height = 136
    Align = alClient
    Columns = <
      item
        Caption = 'Name'
        Width = 280
      end>
    HideSelection = False
    ReadOnly = True
    RowSelect = True
    PopupMenu = CrashPopup
    TabOrder = 1
    ViewStyle = vsReport
    OnColumnClick = CrashListColumnClick
    OnDblClick = CrashListDblClick
    OnKeyDown = CrashListKeyDown
    OnMouseDown = CrashListMouseDown
  end
  object Actions: TActionList
    OnUpdate = ActionsUpdate
    Left = 40
    Top = 80
    object aCrashGoto: TAction
      Category = 'Crash Reports'
      Caption = '&Go to Code'
      Hint = 'Open the line of the program'#39's code of the row chosen'
      ImageIndex = 122
      OnExecute = Command
    end
    object aCrashRefresh: TAction
      Category = 'Crash Reports'
      Caption = '&Refresh'
      Hint = 'Read the reports of the active project'#39's program and of the files opened again'
      ImageIndex = 261
      OnExecute = Command
    end
    object aCrashOpen: TAction
      Category = 'Crash Reports'
      Caption = '&Open Reports...'
      Hint = 'Open report files - a program'#39's .crash.txt, a report a user sent'
      ImageIndex = 1
      OnExecute = Command
    end
    object aCrashExpand: TAction
      Category = 'Crash Reports'
      Caption = 'Expand'
      Hint = 'Open every row'
      ImageIndex = 171
      OnExecute = Command
    end
    object aCrashCollapse: TAction
      Category = 'Crash Reports'
      Caption = 'Collapse'
      Hint = 'Close every row'
      ImageIndex = 172
      OnExecute = Command
    end
    object aCrashCopy: TAction
      Category = 'Crash Reports'
      Caption = '&Copy'
      Hint = 'Copy the reports of the row chosen as text'
      ImageIndex = 10
      OnExecute = Command
    end
    object aCrashSave: TAction
      Category = 'Crash Reports'
      Caption = '&Save As...'
      Hint = 'Save the reports of the row chosen in a file'
      ImageIndex = 82
      OnExecute = Command
    end
    object aCrashDelete: TAction
      Category = 'Crash Reports'
      Caption = '&Delete'
      Hint = 'Delete the reports of the row chosen from their files'
      ImageIndex = 12
      OnExecute = Command
    end
  end
  object CrashPopup: TPopupMenu
    OnPopup = MenuPopup
    Left = 120
    Top = 80
    object pmGoto: TMenuItem
      Action = aCrashGoto
      Default = True
    end
    object pmCopy: TMenuItem
      Action = aCrashCopy
    end
    object pmSave: TMenuItem
      Action = aCrashSave
    end
    object pmDelete: TMenuItem
      Action = aCrashDelete
    end
    object pmSep1: TMenuItem
      Caption = '-'
    end
    object pmExpand: TMenuItem
      Action = aCrashExpand
      Caption = '&Expand All'
    end
    object pmCollapse: TMenuItem
      Action = aCrashCollapse
      Caption = 'Co&llapse All'
    end
    object pmSep2: TMenuItem
      Caption = '-'
    end
    object pmRefresh: TMenuItem
      Action = aCrashRefresh
    end
    object pmOpen: TMenuItem
      Action = aCrashOpen
    end
  end
end