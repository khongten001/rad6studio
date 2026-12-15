object DatabaseForm: TDatabaseForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Database Demo'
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
    Left = 16
    Top = 8
    Width = 59
    Height = 20
    Caption = 'Contacts'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'MS Sans Serif'
    Font.Style = []
    ParentFont = False
  end
  object LabelCount: TLabel
    Left = 240
    Top = 12
    Width = 104
    Height = 13
    Alignment = taRightJustify
    AutoSize = False
  end
  object LabelSearch: TLabel
    Left = 16
    Top = 44
    Width = 34
    Height = 13
    Caption = 'Search'
  end
  object LabelName: TLabel
    Left = 16
    Top = 316
    Width = 28
    Height = 13
    Caption = 'Name'
  end
  object LabelPhone: TLabel
    Left = 16
    Top = 348
    Width = 31
    Height = 13
    Caption = 'Phone'
  end
  object LabelEmail: TLabel
    Left = 16
    Top = 380
    Width = 28
    Height = 13
    Caption = 'E-mail'
  end
  object LabelGroup: TLabel
    Left = 16
    Top = 412
    Width = 29
    Height = 13
    Caption = 'Group'
  end
  object EditSearch: TEdit
    Left = 64
    Top = 40
    Width = 280
    Height = 21
    TabOrder = 0
    OnChange = EditSearchChange
  end
  object DBNavigator1: TDBNavigator
    Left = 16
    Top = 72
    Width = 320
    Height = 25
    DataSource = ContactsSource
    TabOrder = 1
  end
  object DBGrid1: TDBGrid
    Left = 16
    Top = 104
    Width = 328
    Height = 200
    DataSource = ContactsSource
    Options = [dgTitles, dgIndicator, dgColLines, dgRowLines, dgRowSelect, dgConfirmDelete]
    TabOrder = 2
    TitleFont.Charset = DEFAULT_CHARSET
    TitleFont.Color = clWindowText
    TitleFont.Height = -11
    TitleFont.Name = 'MS Sans Serif'
    TitleFont.Style = []
    Columns = <
      item
        Expanded = False
        FieldName = 'name'
        Title.Caption = 'Name'
        Width = 150
        Visible = True
      end
      item
        Expanded = False
        FieldName = 'phone'
        Title.Caption = 'Phone'
        Width = 90
        Visible = True
      end
      item
        Expanded = False
        FieldName = 'favourite'
        Title.Caption = 'Fav.'
        Width = 50
        Visible = True
      end>
  end
  object DBEditName: TDBEdit
    Left = 64
    Top = 312
    Width = 280
    Height = 21
    DataField = 'name'
    DataSource = ContactsSource
    TabOrder = 3
  end
  object DBEditPhone: TDBEdit
    Left = 64
    Top = 344
    Width = 280
    Height = 21
    DataField = 'phone'
    DataSource = ContactsSource
    TabOrder = 4
  end
  object DBEditEmail: TDBEdit
    Left = 64
    Top = 376
    Width = 280
    Height = 21
    DataField = 'email'
    DataSource = ContactsSource
    TabOrder = 5
  end
  object DBLookupGroup: TDBLookupComboBox
    Left = 64
    Top = 408
    Width = 177
    Height = 21
    DataField = 'group_id'
    DataSource = ContactsSource
    KeyField = 'id'
    ListField = 'name'
    ListSource = GroupsSource
    TabOrder = 6
  end
  object DBCheckFavourite: TDBCheckBox
    Left = 256
    Top = 410
    Width = 89
    Height = 17
    Caption = 'Favourite'
    DataField = 'favourite'
    DataSource = ContactsSource
    TabOrder = 7
    ValueChecked = 'True'
    ValueUnchecked = 'False'
  end
  object ButtonExport: TButton
    Left = 16
    Top = 444
    Width = 105
    Height = 25
    Caption = 'Export XML'
    TabOrder = 8
    OnClick = ButtonExportClick
  end
  object MemoXml: TMemo
    Left = 16
    Top = 476
    Width = 328
    Height = 152
    ReadOnly = True
    ScrollBars = ssVertical
    TabOrder = 9
  end
  object ADOConnection1: TADOConnection
    ConnectionString = 'Provider=MSDASQL.1;Persist Security Info=False;Data Source=contacts.db'
    LoginPrompt = False
    Left = 272
    Top = 448
  end
  object Contacts: TADOTable
    Connection = ADOConnection1
    AfterScroll = ContactsAfterScroll
    TableName = 'contacts'
    Left = 304
    Top = 448
  end
  object Groups: TADOTable
    Connection = ADOConnection1
    TableName = 'groups'
    Left = 240
    Top = 448
  end
  object ContactsSource: TDataSource
    DataSet = Contacts
    Left = 304
    Top = 480
  end
  object GroupsSource: TDataSource
    DataSet = Groups
    Left = 240
    Top = 480
  end
  object XMLDocument1: TXMLDocument
    Options = [doNodeAutoCreate, doNodeAutoIndent, doAttrNull, doAutoPrefix, doNamespaceDecl]
    Left = 208
    Top = 448
    DOMVendorDesc = 'MSXML'
  end
end