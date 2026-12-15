inherited LogcatView: TLogcatView
  Caption = 'Logcat'
  ClientHeight = 160
  ClientWidth = 640
  object Bar: TToolBar
    Left = 0
    Top = 0
    Width = 640
    Height = 24
    Align = alNone
    Caption = 'Logcat'
    EdgeBorders = []
    Flat = True
    List = True
    ParentShowHint = False
    ShowHint = True
    TabOrder = 0
    Wrapable = False
    Transparent = False
    object tbPause: TToolButton
      Left = 0
      Top = 0
      Action = aLcPause
      Caption = 'Pause'
      Style = tbsCheck
    end
    object tbClear: TToolButton
      Left = 23
      Top = 0
      Action = aLcClear
      Caption = 'Clear'
    end
    object tbSep1: TToolButton
      Left = 46
      Top = 0
      Width = 8
      Style = tbsSeparator
    end
    object tbProgram: TToolButton
      Left = 54
      Top = 0
      Action = aLcProgram
      Caption = 'Program Only'
      Style = tbsCheck
    end
    object tbErrors: TToolButton
      Left = 77
      Top = 0
      Action = aLcErrors
      Caption = 'Errors and Warnings'
      Style = tbsCheck
    end
    object tbSep2: TToolButton
      Left = 100
      Top = 0
      Width = 8
      Style = tbsSeparator
    end
    object tbCopy: TToolButton
      Left = 108
      Top = 0
      Action = aLcCopy
      Caption = 'Copy'
    end
  end
  object LogList: TListView
    Left = 0
    Top = 24
    Width = 640
    Height = 136
    Align = alClient
    Columns = <
      item
        Caption = 'Time'
        Width = 90
      end
      item
        Alignment = taRightJustify
        Caption = 'PID'
        Width = 50
      end
      item
        Caption = 'Level'
        Width = 40
      end
      item
        Caption = 'Tag'
        Width = 120
      end
      item
        Caption = 'Text'
        Width = 600
      end>
    HideSelection = False
    MultiSelect = True
    OwnerData = True
    ReadOnly = True
    RowSelect = True
    PopupMenu = LogcatPopup
    TabOrder = 1
    ViewStyle = vsReport
    OnData = LogListData
  end
  object Actions: TActionList
    OnUpdate = ActionsUpdate
    Left = 40
    Top = 80
    object aLcPause: TAction
      Category = 'Logcat'
      Caption = '&Pause'
      Hint = 'Stop taking the device'#39's log for now; choose it again to go on'
      ImageIndex = 27
      OnExecute = Command
    end
    object aLcClear: TAction
      Category = 'Logcat'
      Caption = 'C&lear'
      Hint = 'Remove the rows taken'
      ImageIndex = 12
      OnExecute = Command
    end
    object aLcProgram: TAction
      Category = 'Logcat'
      Caption = 'P&rogram Only'
      Hint = 'Show the rows of the active project'#39's program alone'
      ImageIndex = 270
      OnExecute = Command
    end
    object aLcErrors: TAction
      Category = 'Logcat'
      Caption = '&Errors and Warnings'
      Hint = 'Show the rows of the levels W, E and F alone'
      ImageIndex = 63
      OnExecute = Command
    end
    object aLcCopy: TAction
      Category = 'Logcat'
      Caption = '&Copy'
      Hint = 'Copy the rows chosen'
      ImageIndex = 10
      OnExecute = Command
    end
  end
  object LogcatPopup: TPopupMenu
    OnPopup = MenuPopup
    Left = 120
    Top = 80
    object pmPause: TMenuItem
      Action = aLcPause
    end
    object pmClear: TMenuItem
      Action = aLcClear
    end
    object pmSep1: TMenuItem
      Caption = '-'
    end
    object pmProgram: TMenuItem
      Action = aLcProgram
    end
    object pmErrors: TMenuItem
      Action = aLcErrors
    end
    object pmSep2: TMenuItem
      Caption = '-'
    end
    object pmCopy: TMenuItem
      Action = aLcCopy
    end
  end
  object LogTimer: TTimer
    Interval = 250
    OnTimer = LogTimerTimer
    Left = 200
    Top = 80
  end
end