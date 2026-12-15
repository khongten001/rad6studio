object MaterialForm: TMaterialForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Material Demo'
  ClientHeight = 640
  ClientWidth = 360
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  Position = poDesigned
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  PixelsPerInch = 96
  TextHeight = 13
  object Pages: TPageControl
    Left = 0
    Top = 0
    Width = 360
    Height = 560
    ActivePage = TasksPage
    Align = alClient
    TabOrder = 0
    object TasksPage: TTabSheet
      Caption = 'Tasks'
      TabVisible = False

      object Filter: TTabBar
        Left = 0
        Top = 0
        Width = 352
        Height = 48
        Align = alTop
        OnChange = FilterChange
        Tabs.Strings = (
          'All'
          'Open'
          'Done')
      end
      object Search: TSearchBar
        Left = 8
        Top = 56
        Width = 336
        Height = 56
        Caption = 'Search tasks'
        OnChange = FilterChange
      end
      object NewTask: TTextField
        Left = 8
        Top = 120
        Width = 336
        Height = 56
        Caption = 'New task'
      end
      object TaskList: TMaterialList
        Left = 8
        Top = 184
        Width = 336
        Height = 288
        Dividers = True
        OnItemClick = TaskListItemClick
      end
      object AddButton: TFloatingActionButton
        Left = 288
        Top = 480
        Width = 56
        Height = 56
        OnClick = AddButtonClick
      end
    end
    object LabelsPage: TTabSheet
      Caption = 'Labels'
      ImageIndex = 1
      TabVisible = False
      object LabelPriority: TLabel
        Left = 8
        Top = 16
        Width = 122
        Height = 13
        Caption = 'Priority of the tasks added'
      end
      object LabelTags: TLabel
        Left = 8
        Top = 140
        Width = 24
        Height = 13
        Caption = 'Tags'
      end
      object LabelDue: TLabel
        Left = 8
        Top = 264
        Width = 131
        Height = 13
        Caption = 'Due date of the tasks added'
      end
      object Priority: TSegmentedButton
        Left = 8
        Top = 40
        Width = 336
        Height = 40
        ItemIndex = 1
        Items = <
          item
            Caption = 'Low'
          end
          item
            Caption = 'Normal'
          end
          item
            Caption = 'High'
          end>
      end
      object ShowDone: TChip
        Left = 8
        Top = 92
        Width = 140
        Height = 32
        OnClick = ShowDoneClick
        Caption = 'Show done tasks'
        Kind = chFilter
        Checked = True
      end
      object TodayChip: TChip
        Left = 8
        Top = 164
        Width = 96
        Height = 32
        Caption = 'Today'
        Kind = chInput
        OnRemove = TagChipRemove
      end
      object PhoneChip: TChip
        Left = 112
        Top = 164
        Width = 96
        Height = 32
        Caption = 'Phone'
        Kind = chInput
        OnRemove = TagChipRemove
      end
      object ClearChip: TChip
        Left = 8
        Top = 216
        Width = 160
        Height = 32
        OnClick = ClearChipClick
        Caption = 'Clear tasks done'
        Icon = miDelete
      end
      object DueChip: TChip
        Left = 8
        Top = 288
        Width = 200
        Height = 32
        OnClick = DueChipClick
        Caption = 'Pick a due date'
        Icon = miAdd
        OnRemove = DueChipRemove
      end
    end
    object SettingsPage: TTabSheet
      Caption = 'Settings'
      ImageIndex = 2
      TabVisible = False
      object LabelRemind: TLabel
        Left = 8
        Top = 104
        Width = 140
        Height = 13
        Caption = 'Remind me 15 minutes before'
      end
      object AskSwitch: TSwitch
        Left = 8
        Top = 16
        Width = 336
        Height = 32
        Caption = 'Ask before clearing'
        Checked = True
      end
      object SyncSwitch: TSwitch
        Left = 8
        Top = 56
        Width = 336
        Height = 32
        OnClick = SyncSwitchClick
        Caption = 'Sync with the cloud'
      end
      object Remind: TSlider
        Left = 8
        Top = 124
        Width = 336
        Height = 48
        Max = 60
        Position = 15
        Frequency = 5
        OnChange = RemindChange
      end
      object ColourSwitch: TSwitch
        Left = 8
        Top = 296
        Width = 336
        Height = 32
        OnClick = ColourSwitchClick
        Caption = 'Your colours'
      end
      object DoneCard: TCard
        Left = 8
        Top = 188
        Width = 336
        Height = 96
        Kind = ckFilled
        object LabelDone: TLabel
          Left = 88
          Top = 42
          Width = 54
          Height = 13
          Caption = '0 of 0 done'
        end
        object DoneProgress: TCircularProgress
          Left = 16
          Top = 24
          Width = 48
          Height = 48
        end
        object DoneBadge: TBadge
          Left = 52
          Top = 16
          Width = 24
          Height = 16
        end
        object Syncing: TCircularProgress
          Left = 272
          Top = 24
          Width = 48
          Height = 48
          Visible = False
          Indeterminate = True
        end
      end
    end
  end
  object Nav: TBottomNavigation
    Left = 0
    Top = 560
    Width = 360
    Height = 80
    PageControl = Pages
    OnChange = NavChange
    Items = <
      item
        Caption = 'Tasks'
        Icon = miCheck
      end
      item
        Caption = 'Labels'
        Icon = miFavorite
      end
      item
        Caption = 'Settings'
        Icon = miSettings
      end>
  end
  object TaskSheet: TBottomSheet
    Left = 0
    Top = 440
    Width = 360
    Height = 200
    object SheetTitle: TLabel
      Left = 24
      Top = 48
      Width = 24
      Height = 13
      Caption = 'Task'
    end
    object SheetDone: TButton
      Left = 24
      Top = 88
      Width = 148
      Height = 40
      Caption = 'Mark as done'
      TabOrder = 0
      OnClick = SheetDoneClick
    end
    object SheetDelete: TButton
      Left = 188
      Top = 88
      Width = 148
      Height = 40
      Caption = 'Delete'
      TabOrder = 1
      OnClick = SheetDeleteClick
    end
  end
  object Snack: TSnackbar
    OnAction = SnackAction
    Left = 24
    Top = 584
  end
  object AppBar: TAppBar
    Navigation = anMenu
    Drawer = Drawer
    Actions = <
      item
        Caption = 'Clear tasks done'
        Icon = miDelete
      end
      item
        Caption = 'Settings'
        Icon = miSettings
        ShowAs = saNever
      end>
    Style = asCenterAligned
    OnActionClick = AppBarActionClick
    Left = 104
    Top = 584
  end
  object Drawer: TNavigationDrawer
    Items = <
      item
        Caption = 'Tasks'
        Icon = miCheck
      end
      item
        Caption = 'Labels'
        Icon = miFavorite
      end
      item
        Caption = 'Settings'
        Icon = miSettings
      end>
    Header = 'Material Demo'
    OnChange = DrawerChange
    Left = 64
    Top = 584
  end
  object DuePicker: TMaterialDatePicker
    Left = 144
    Top = 584
  end
  object DueTime: TMaterialTimePicker
    Left = 184
    Top = 584
  end
end
