object EditorOptionsFrame: TEditorOptionsFrame
  Left = 0
  Top = 0
  Width = 638
  Height = 464
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  ParentFont = False
  TabOrder = 0
  DesignSize = (
    638
    464)
  object PageControl: TPageControl
    Left = 0
    Top = 0
    Width = 638
    Height = 464
    ActivePage = tsGeneral
    Anchors = [akLeft, akTop, akRight, akBottom]
    TabOrder = 0
    TabStop = False
    object tsGeneral: TTabSheet
      Caption = 'General'
      TabVisible = False
      object egLabel21: TLabel
        Left = 6
        Top = 185
        Width = 144
        Height = 15
        Alignment = taRightJustify
        AutoSize = False
        Caption = 'Editor SpeedSetting:'
        Transparent = True
      end
      object lbUndo: TLabel
        Left = 89
        Top = 217
        Width = 59
        Height = 15
        Alignment = taRightJustify
        Caption = 'Undo &limit:'
        FocusControl = eoUndoLimit
        Transparent = True
      end
      object egGroupBox5: TGroupBox
        Left = 9
        Top = 9
        Width = 620
        Height = 165
        Caption = ' Editor options '
        TabOrder = 0
        object eoInsert: TCheckBox
          Left = 9
          Top = 18
          Width = 175
          Height = 19
          TabStop = False
          Caption = '&Insert mode'
          TabOrder = 0
        end
        object eoCursorInTabs: TCheckBox
          Left = 9
          Top = 38
          Width = 175
          Height = 19
          TabStop = False
          Caption = '&Cursor through tabs'
          TabOrder = 1
        end
        object eoGroupUndo: TCheckBox
          Left = 9
          Top = 58
          Width = 175
          Height = 19
          TabStop = False
          Caption = '&Group undo'
          TabOrder = 2
        end
        object eoCursorBeyondEOF: TCheckBox
          Left = 9
          Top = 78
          Width = 175
          Height = 19
          TabStop = False
          Caption = 'Cursor beyond &EOF'
          TabOrder = 3
        end
        object eoUndoAfterSave: TCheckBox
          Left = 383
          Top = 18
          Width = 175
          Height = 19
          TabStop = False
          Caption = 'Undo after sa&ve'
          TabOrder = 7
        end
        object eoBriefRegExp: TCheckBox
          Left = 383
          Top = 38
          Width = 203
          Height = 19
          TabStop = False
          Caption = '&BRIEF regular expressions'
          TabOrder = 8
        end
        object eoPersistentBlocks: TCheckBox
          Left = 383
          Top = 58
          Width = 175
          Height = 19
          TabStop = False
          Caption = '&Persistent blocks'
          TabOrder = 9
        end
        object eoOverwriteBlocks: TCheckBox
          Left = 383
          Top = 78
          Width = 175
          Height = 19
          TabStop = False
          Caption = 'Over&write blocks'
          TabOrder = 10
        end
        object eoDoubleClickLine: TCheckBox
          Left = 9
          Top = 98
          Width = 175
          Height = 19
          TabStop = False
          Caption = '&Double click line'
          TabOrder = 4
        end
        object eoFindTextAtCursor: TCheckBox
          Left = 383
          Top = 98
          Width = 175
          Height = 19
          TabStop = False
          Caption = 'Find te&xt at cursor'
          TabOrder = 11
        end
        object eoForceCutCopyEnabled: TCheckBox
          Left = 9
          Top = 118
          Width = 212
          Height = 19
          TabStop = False
          Caption = '&Force cut and copy enabled'
          TabOrder = 5
        end
        object eoPreserveLineEnds: TCheckBox
          Left = 383
          Top = 118
          Width = 151
          Height = 19
          Caption = 'P&reserve line ends'
          TabOrder = 12
        end
        object egPropCheckBox1: TCheckBox
          Left = 9
          Top = 138
          Width = 212
          Height = 19
          TabStop = False
          Caption = '&Auto-complete text to find'
          TabOrder = 6
        end
      end
      object eoUndoLimit: TComboBox
        Left = 158
        Top = 214
        Width = 124
        Height = 23
        ItemHeight = 0
        TabOrder = 2
      end
      object SpeedSetting: TComboBox
        Left = 158
        Top = 182
        Width = 471
        Height = 23
        Style = csDropDownList
        ItemHeight = 0
        TabOrder = 1
        Items.Strings = (
          'Default keymapping'
          'IDE classic'
          'BRIEF emulation'
          'Epsilon emulation'
          'Visual Studio emulation'
          'Visual Basic emulation'
          'New IDE Emacs')
        OnSelect = SpeedSettingSelect
      end
    end
    object tsSourceOptions: TTabSheet
      Caption = 'Source Options'
      TabVisible = False
      object soLabel4: TLabel
        Left = 9
        Top = 13
        Width = 84
        Height = 15
        Caption = 'Source &file type:'
        FocusControl = cmbxSourceFileType
      end
      object cmbxSourceFileType: TComboBox
        Left = 107
        Top = 10
        Width = 170
        Height = 23
        Style = csDropDownList
        ItemHeight = 0
        TabOrder = 0
        OnSelect = SourceFileTypeSelect
      end
      object grbxOptions: TGroupBox
        Left = 9
        Top = 37
        Width = 620
        Height = 277
        Caption = 'Options'
        TabOrder = 3
        object soLabel1: TLabel
          Left = 41
          Top = 185
          Width = 69
          Height = 15
          Caption = 'Block &indent:'
          FocusControl = eoBlockIndent
          Transparent = True
        end
        object soLabel2: TLabel
          Left = 27
          Top = 23
          Width = 58
          Height = 15
          Caption = '&Extensions:'
          FocusControl = eoHighlightExts
          Transparent = True
        end
        object soLabel3: TLabel
          Left = 55
          Top = 215
          Width = 53
          Height = 15
          Caption = '&Tab stops:'
          FocusControl = eoTabRack
          Transparent = True
        end
        object lblSyntaxHigh: TLabel
          Left = 9
          Top = 156
          Width = 100
          Height = 15
          Caption = 'S&yntax Highlighter:'
          FocusControl = cmbxSyntaxHighlighter
        end
        object eoAutoIndentMode: TCheckBox
          Left = 9
          Top = 50
          Width = 159
          Height = 19
          Caption = '&Auto indent mode'
          TabOrder = 1
        end
        object eoBackspaceUnindents: TCheckBox
          Left = 9
          Top = 126
          Width = 159
          Height = 19
          Caption = 'Backspace &unindents'
          TabOrder = 5
        end
        object eoKeepTrailingBlanks: TCheckBox
          Left = 383
          Top = 50
          Width = 151
          Height = 19
          Caption = '&Keep trailing blanks'
          TabOrder = 6
        end
        object eoOptimalFill: TCheckBox
          Left = 9
          Top = 107
          Width = 114
          Height = 19
          Caption = '&Optimal fill'
          TabOrder = 4
        end
        object eoSmartTab: TCheckBox
          Left = 9
          Top = 88
          Width = 114
          Height = 19
          Caption = 'S&mart tab'
          TabOrder = 3
        end
        object eoUseTabChar: TCheckBox
          Left = 9
          Top = 69
          Width = 142
          Height = 19
          Caption = 'Use tab cha&racter'
          TabOrder = 2
        end
        object eoUseSyntaxHighlight: TCheckBox
          Left = 383
          Top = 107
          Width = 170
          Height = 19
          Caption = 'Use &syntax highlight'
          TabOrder = 9
        end
        object eoBlockIndent: TComboBox
          Left = 120
          Top = 182
          Width = 95
          Height = 24
          ItemHeight = 0
          TabOrder = 11
        end
        object eoTabRack: TComboBox
          Left = 120
          Top = 212
          Width = 491
          Height = 24
          ItemHeight = 0
          TabOrder = 12
        end
        object eoHighlightExts: TComboBox
          Left = 99
          Top = 20
          Width = 512
          Height = 24
          ItemHeight = 0
          TabOrder = 0
        end
        object eoShowTabChar: TCheckBox
          Left = 383
          Top = 69
          Width = 175
          Height = 19
          Caption = 'Show ta&b character'
          TabOrder = 7
        end
        object eoShowSpaceChar: TCheckBox
          Left = 383
          Top = 88
          Width = 175
          Height = 19
          Caption = 'Show s&pace character'
          TabOrder = 8
        end
        object cmbxSyntaxHighlighter: TComboBox
          Left = 120
          Top = 153
          Width = 170
          Height = 23
          Style = csDropDownList
          ItemHeight = 0
          TabOrder = 10
        end
        object btnCodeTemplates: TButton
          Left = 120
          Top = 242
          Width = 163
          Height = 26
          Action = aCodeTemplates
          TabOrder = 13
        end
      end
      object btnNew: TButton
        Left = 446
        Top = 9
        Width = 88
        Height = 26
        Action = aFileTypeNew
        TabOrder = 1
      end
      object btnDelete: TButton
        Left = 541
        Top = 9
        Width = 88
        Height = 26
        Action = aFileTypeDelete
        TabOrder = 2
      end
    end
    object tsDisplay: TTabSheet
      Caption = 'Display'
      TabVisible = False
      object dpGroupBox11: TGroupBox
        Left = 9
        Top = 107
        Width = 620
        Height = 89
        Caption = ' Margin and gutter '
        TabOrder = 1
        object lbRightMargin: TLabel
          Left = 214
          Top = 15
          Width = 72
          Height = 15
          Caption = 'Right &margin:'
          FocusControl = eoRightMargin
          Transparent = True
        end
        object lbGutterWidth: TLabel
          Left = 354
          Top = 15
          Width = 69
          Height = 15
          Caption = 'Gutter &width:'
          FocusControl = eoGutterWidth
          Transparent = True
        end
        object eoLineOnMargin: TCheckBox
          Left = 9
          Top = 18
          Width = 161
          Height = 19
          Caption = '&Visible right margin'
          TabOrder = 0
        end
        object eoRightMargin: TComboBox
          Left = 214
          Top = 33
          Width = 75
          Height = 24
          ItemHeight = 0
          TabOrder = 3
        end
        object eoGutterWidth: TComboBox
          Left = 354
          Top = 33
          Width = 75
          Height = 24
          ItemHeight = 0
          TabOrder = 4
        end
        object eoVisibleGutter: TCheckBox
          Left = 9
          Top = 40
          Width = 114
          Height = 19
          TabStop = False
          Caption = 'Visible &gutter'
          TabOrder = 1
        end
        object lbLineNumbers: TLabel
          Left = 214
          Top = 64
          Width = 77
          Height = 15
          Caption = '&Line numbers:'
          FocusControl = cbLineNumbers
          Transparent = True
        end
        object cbLineNumbers: TComboBox
          Left = 302
          Top = 61
          Width = 127
          Height = 23
          Style = csDropDownList
          ItemHeight = 15
          TabOrder = 5
          Items.Strings = (
            'Every line'
            'Every 5th line'
            'Hidden')
        end
        object chkFolding: TCheckBox
          Left = 455
          Top = 18
          Width = 161
          Height = 19
          Caption = 'Code fol&ding'
          TabOrder = 6
          OnClick = chkFoldingClick
        end
        object chkFoldPreview: TCheckBox
          Left = 455
          Top = 40
          Width = 161
          Height = 19
          Caption = 'Fold pr&eview'
          TabOrder = 7
        end
        object chkChangeBars: TCheckBox
          Left = 9
          Top = 62
          Width = 161
          Height = 19
          Caption = 'Modified l&ine indicators'
          TabOrder = 2
        end
      end
      object dpGroupBox10: TGroupBox
        Left = 9
        Top = 9
        Width = 620
        Height = 92
        Caption = ' Display and file options '
        TabOrder = 0
        object eoBriefCursors: TCheckBox
          Left = 9
          Top = 18
          Width = 175
          Height = 19
          Caption = 'BRIEF &cursor shapes'
          TabOrder = 0
        end
        object lbHistoryLimit: TLabel
          Left = 214
          Top = 41
          Width = 84
          Height = 15
          Caption = 'Versions ke&pt:'
          FocusControl = cbHistoryLimit
          Transparent = True
        end
        object chkKeepHistory: TCheckBox
          Left = 9
          Top = 40
          Width = 175
          Height = 19
          TabStop = False
          Caption = 'Keep file &history'
          TabOrder = 1
          OnClick = DisplaySwitchClick
        end
        object cbSortPagesMenu: TCheckBox
          Left = 383
          Top = 18
          Width = 187
          Height = 19
          TabStop = False
          Caption = 'S&ort popup pages menu'
          TabOrder = 4
        end
        object chkWordWrap: TCheckBox
          Left = 383
          Top = 40
          Width = 187
          Height = 19
          Caption = 'Word w&rap'
          TabOrder = 5
        end
        object chkNavigationBar: TCheckBox
          Left = 214
          Top = 18
          Width = 161
          Height = 19
          Caption = '&Navigation bar'
          TabOrder = 2
        end
        object chkSelectionButton: TCheckBox
          Left = 9
          Top = 61
          Width = 175
          Height = 19
          Caption = 'Selection &button'
          TabOrder = 6
        end
        object cbHistoryLimit: TComboBox
          Left = 302
          Top = 38
          Width = 66
          Height = 23
          ItemHeight = 15
          TabOrder = 3
          Items.Strings = (
            '10'
            '25'
            '50'
            '100'
            '200'
            '500')
        end
        object lbStickyLines: TLabel
          Left = 495
          Top = 62
          Width = 56
          Height = 15
          Caption = 'Ma&x lines:'
          FocusControl = cbStickyLines
          Transparent = True
        end
        object chkStickyScroll: TCheckBox
          Left = 383
          Top = 61
          Width = 100
          Height = 19
          Caption = 'Stick&y scroll'
          TabOrder = 7
          OnClick = DisplaySwitchClick
        end
        object cbStickyLines: TComboBox
          Left = 563
          Top = 59
          Width = 48
          Height = 23
          Style = csDropDownList
          ItemHeight = 15
          TabOrder = 8
          Items.Strings = (
            '1'
            '2'
            '3'
            '4'
            '5'
            '6'
            '7'
            '8'
            '9'
            '10')
        end
      end
      object gbScrollBars: TGroupBox
        Left = 9
        Top = 202
        Width = 620
        Height = 76
        Caption = ' Scroll bars '
        TabOrder = 2
        object lbMinimap: TLabel
          Left = 383
          Top = 19
          Width = 58
          Height = 15
          Caption = 'Minim&ap:'
          FocusControl = cbMinimap
          Transparent = True
        end
        object lbMinimapLayout: TLabel
          Left = 383
          Top = 46
          Width = 41
          Height = 15
          Caption = 'Layo&ut:'
          FocusControl = cbMinimapLayout
          Transparent = True
        end
        object chkScrollMarkers: TCheckBox
          Left = 9
          Top = 18
          Width = 365
          Height = 19
          Caption = 'Mar&kers: changes, matches, breakpoints, bookmarks, the caret'
          TabOrder = 0
        end
        object cbMinimap: TComboBox
          Left = 455
          Top = 16
          Width = 155
          Height = 23
          Style = csDropDownList
          ItemHeight = 15
          TabOrder = 1
          OnChange = cbMinimapChange
          Items.Strings = (
            'Enabled'
            'Enabled + preview'
            'Disabled')
        end
        object cbMinimapLayout: TComboBox
          Left = 455
          Top = 43
          Width = 155
          Height = 23
          Style = csDropDownList
          ItemHeight = 15
          TabOrder = 3
        end
        object chkMinimapLarge: TCheckBox
          Left = 9
          Top = 45
          Width = 365
          Height = 19
          Caption = 'Large minimap (double si&ze)'
          TabOrder = 2
        end
      end
      object gbEditorFont: TGroupBox
        Left = 9
        Top = 284
        Width = 620
        Height = 114
        Caption = ' Fonts '
        TabOrder = 3
        object dpLabel4: TLabel
          Left = 9
          Top = 18
          Width = 66
          Height = 15
          Caption = 'Editor &font:'
          FocusControl = FontName
          Transparent = True
        end
        object dpLabel7: TLabel
          Left = 238
          Top = 18
          Width = 23
          Height = 15
          Caption = '&Size:'
          FocusControl = FontSize
          Transparent = True
        end
        object FontName: TComboBox
          Left = 9
          Top = 36
          Width = 217
          Height = 24
          Hint = 'The font of the code editor; (Default) is JetBrains Mono'
          Style = csDropDownList
          ItemHeight = 0
          TabOrder = 0
          OnChange = FontChanged
        end
        object FontSize: TComboBox
          Left = 238
          Top = 36
          Width = 74
          Height = 24
          Hint = 'The size of the code editor font; (Default) is 10'
          Style = csDropDownList
          ItemHeight = 0
          TabOrder = 1
          OnChange = FontChanged
        end
        object FontSample: TPanel
          Left = 330
          Top = 18
          Width = 281
          Height = 42
          BevelOuter = bvNone
          Caption = 'AaBbYyZz'
          ParentColor = True
          TabOrder = 2
          object shpFontSample: TShape
            Left = 0
            Top = 0
            Width = 281
            Height = 42
            Align = alClient
            Brush.Style = bsClear
            Pen.Color = clBtnShadow
          end
        end
        object lbPreviewFont: TLabel
          Left = 9
          Top = 63
          Width = 129
          Height = 15
          Caption = 'Markdown preview font:'
          FocusControl = PreviewFontName
          Transparent = True
        end
        object lbPreviewFontSize: TLabel
          Left = 238
          Top = 63
          Width = 23
          Height = 15
          Caption = 'Size:'
          FocusControl = PreviewFontSize
          Transparent = True
        end
        object PreviewFontName: TComboBox
          Left = 9
          Top = 81
          Width = 217
          Height = 24
          Hint = 'The font of the Markdown preview; (Default) is the user interface font'
          Style = csDropDownList
          ItemHeight = 0
          TabOrder = 3
          OnChange = FontChanged
        end
        object PreviewFontSize: TComboBox
          Left = 238
          Top = 81
          Width = 74
          Height = 24
          Hint = 'The size of the Markdown preview font; (Default) is 11'
          Style = csDropDownList
          ItemHeight = 0
          TabOrder = 4
          OnChange = FontChanged
        end
        object PreviewSample: TPanel
          Left = 330
          Top = 63
          Width = 281
          Height = 42
          BevelOuter = bvNone
          Caption = 'AaBbYyZz'
          ParentColor = True
          TabOrder = 5
          object shpPreviewSample: TShape
            Left = 0
            Top = 0
            Width = 281
            Height = 42
            Align = alClient
            Brush.Style = bsClear
            Pen.Color = clBtnShadow
          end
        end
      end
    end
    object tsKeyMappings: TTabSheet
      Caption = 'Key Mappings'
      TabVisible = False
      object kmLabel1: TLabel
        Left = 9
        Top = 9
        Width = 122
        Height = 15
        Caption = '&Key mapping modules:'
        FocusControl = Emulations
        Transparent = True
      end
      object kmLabel2: TLabel
        Left = 317
        Top = 9
        Width = 125
        Height = 15
        Caption = '&Enhancement modules:'
        FocusControl = Enhancements
        Transparent = True
      end
      object Emulations: TListBox
        Left = 9
        Top = 27
        Width = 294
        Height = 428
        ItemHeight = 13
        TabOrder = 0
      end
      object Enhancements: TCheckListBox
        Left = 317
        Top = 27
        Width = 312
        Height = 396
        ItemHeight = 13
        TabOrder = 1
      end
      object MoveUp: TButton
        Left = 446
        Top = 429
        Width = 88
        Height = 26
        Action = aModuleUp
        TabOrder = 2
      end
      object MoveDn: TButton
        Left = 541
        Top = 429
        Width = 88
        Height = 26
        Action = aModuleDown
        TabOrder = 3
      end
    end
    object tsColor: TTabSheet
      Caption = 'Color'
      TabVisible = False
      object lblTheme: TLabel
        Left = 9
        Top = 14
        Width = 41
        Height = 15
        Caption = 'T&heme:'
        FocusControl = cbTheme
        Transparent = True
      end
      object lblElements: TLabel
        Left = 9
        Top = 42
        Width = 52
        Height = 15
        Caption = '&Elements:'
        FocusControl = tvElements
        Transparent = True
      end
      object EditControlHere: TLabel
        Left = 217
        Top = 62
        Width = 415
        Height = 303
        AutoSize = False
        Caption = 'EditControlHere'
        Visible = False
      end
      object lblForeground: TLabel
        Left = 217
        Top = 375
        Width = 67
        Height = 15
        Caption = 'F&oreground:'
        FocusControl = cbForeground
        Transparent = True
      end
      object lblBackground: TLabel
        Left = 217
        Top = 404
        Width = 67
        Height = 15
        Caption = 'B&ackground:'
        FocusControl = cbBackground
        Transparent = True
      end
      object cbTheme: TComboBox
        Left = 55
        Top = 11
        Width = 187
        Height = 23
        Style = csDropDownList
        ItemHeight = 15
        TabOrder = 0
        OnSelect = ThemeSelect
      end
      object btnThemeDuplicate: TButton
        Left = 250
        Top = 9
        Width = 76
        Height = 26
        Action = aThemeDuplicate
        TabOrder = 1
      end
      object btnThemeRename: TButton
        Left = 330
        Top = 9
        Width = 72
        Height = 26
        Action = aThemeRename
        TabOrder = 2
      end
      object btnThemeDelete: TButton
        Left = 406
        Top = 9
        Width = 68
        Height = 26
        Action = aThemeDelete
        TabOrder = 3
      end
      object btnThemeImport: TButton
        Left = 478
        Top = 9
        Width = 74
        Height = 26
        Action = aThemeImport
        TabOrder = 4
      end
      object btnThemeExport: TButton
        Left = 556
        Top = 9
        Width = 73
        Height = 26
        Action = aThemeExport
        TabOrder = 5
      end
      object tvElements: TTreeView
        Left = 9
        Top = 62
        Width = 200
        Height = 393
        HideSelection = False
        ReadOnly = True
        ShowLines = False
        TabOrder = 6
        OnChange = ElementTreeChange
      end
      object cbForeground: TColorBox
        Left = 295
        Top = 373
        Width = 180
        Height = 22
        Style = [cbStandardColors, cbExtendedColors, cbSystemColors, cbIncludeDefault, cbCustomColor, cbPrettyNames]
        ItemHeight = 16
        TabOrder = 7
        OnSelect = ElementColorSelect
      end
      object edForeground: TEdit
        Left = 481
        Top = 373
        Width = 72
        Height = 23
        TabOrder = 8
        OnChange = ElementHexChange
      end
      object cbBackground: TColorBox
        Left = 295
        Top = 402
        Width = 180
        Height = 22
        Style = [cbStandardColors, cbExtendedColors, cbSystemColors, cbIncludeDefault, cbCustomColor, cbPrettyNames]
        ItemHeight = 16
        TabOrder = 9
        OnSelect = ElementColorSelect
      end
      object edBackground: TEdit
        Left = 481
        Top = 402
        Width = 72
        Height = 23
        TabOrder = 10
        OnChange = ElementHexChange
      end
      object chkBold: TCheckBox
        Left = 295
        Top = 436
        Width = 66
        Height = 19
        Caption = '&Bold'
        TabOrder = 11
        OnClick = ElementStyleClick
      end
      object chkItalic: TCheckBox
        Left = 367
        Top = 436
        Width = 66
        Height = 19
        Caption = '&Italic'
        TabOrder = 12
        OnClick = ElementStyleClick
      end
      object chkUnderline: TCheckBox
        Left = 439
        Top = 436
        Width = 90
        Height = 19
        Caption = '&Underline'
        TabOrder = 13
        OnClick = ElementStyleClick
      end
      object lbCompletionSample: TListBox
        Left = 303
        Top = 146
        Width = 320
        Height = 164
        Style = lbOwnerDrawFixed
        ItemHeight = 18
        TabOrder = 14
        TabStop = False
        Visible = False
        OnClick = CompletionSampleClick
        OnDrawItem = CompletionSampleDrawItem
      end
    end
    object tsCodeInsight: TTabSheet
      Caption = 'Code Insight'
      TabVisible = False
      object ciGroupBox14: TGroupBox
        Left = 9
        Top = 9
        Width = 620
        Height = 265
        Caption = ' Automatic features '
        TabOrder = 0
        object ciLabel13: TLabel
          Left = 404
          Top = 18
          Width = 32
          Height = 15
          Caption = '&Delay:'
          FocusControl = DelayAmount
          Transparent = True
        end
        object ciLabel14: TLabel
          Left = 404
          Top = 76
          Width = 35
          Height = 15
          Caption = '0.1 sec'
          Transparent = True
        end
        object ciLabel15: TLabel
          Left = 553
          Top = 76
          Width = 35
          Height = 15
          Caption = '1.5 sec'
          Transparent = True
        end
        object cbCodeCompletion: TCheckBox
          Left = 9
          Top = 18
          Width = 203
          Height = 19
          Caption = 'Code &completion'
          TabOrder = 0
        end
        object DelayAmount: TTrackBar
          Left = 399
          Top = 42
          Width = 177
          Height = 26
          Max = 15
          Min = 1
          PageSize = 1
          Position = 1
          TabOrder = 3
        end
        object cbCodeParameters: TCheckBox
          Left = 9
          Top = 38
          Width = 203
          Height = 19
          TabStop = False
          Caption = 'Code &parameters'
          TabOrder = 1
        end
        object cbEvalHints: TCheckBox
          Left = 9
          Top = 58
          Width = 226
          Height = 19
          TabStop = False
          Caption = 'Tooltip e&xpression evaluation'
          TabOrder = 2
        end
        object cbDeclInfo: TCheckBox
          Left = 9
          Top = 78
          Width = 385
          Height = 19
          TabStop = False
          Caption = 'Tooltip symbol &insight'
          TabOrder = 4
        end
        object cbErrorInsight: TCheckBox
          Left = 9
          Top = 98
          Width = 385
          Height = 19
          Caption = '&Error Insight'
          TabOrder = 5
        end
        object cbDocComments: TCheckBox
          Left = 9
          Top = 118
          Width = 385
          Height = 19
          Caption = 'Show c&omments in tips'
          TabOrder = 6
        end
        object cbFadeUnused: TCheckBox
          Left = 9
          Top = 138
          Width = 385
          Height = 19
          Caption = 'Fade &unused code'
          TabOrder = 7
        end
        object cbCodeLens: TCheckBox
          Left = 9
          Top = 158
          Width = 385
          Height = 19
          Caption = 'Show &references (Code Lens)'
          TabOrder = 8
          OnClick = cbCodeLensClick
        end
        object lbCodeLensPlace: TLabel
          Left = 404
          Top = 101
          Width = 113
          Height = 15
          Caption = 'Code &Lens position:'
          FocusControl = cbCodeLensPlace
          Transparent = True
        end
        object cbCodeLensPlace: TComboBox
          Left = 404
          Top = 120
          Width = 172
          Height = 23
          Style = csDropDownList
          ItemHeight = 15
          TabOrder = 10
          Items.Strings = (
            'By kind'
            'Above'
            'Line end')
        end
        object cbParamNames: TCheckBox
          Left = 9
          Top = 178
          Width = 385
          Height = 19
          Caption = 'Show parameter &names'
          TabOrder = 9
        end
        object cbCompleteAllUnits: TCheckBox
          Left = 9
          Top = 198
          Width = 385
          Height = 19
          Caption = 'Complete names from &all units (adds the unit to uses)'
          TabOrder = 10
        end
        object cbOverrideMarks: TCheckBox
          Left = 9
          Top = 218
          Width = 385
          Height = 19
          Caption = 'Show o&verride markers in the gutter'
          TabOrder = 11
        end
        object cbInlineCompletion: TCheckBox
          Left = 9
          Top = 238
          Width = 385
          Height = 19
          Caption = 'Inline co&mpletion'
          TabOrder = 12
        end
      end
      object lblInsightNote: TLabel
        Left = 9
        Top = 282
        Width = 620
        Height = 30
        AutoSize = False
        Caption = 
          'The colours of the completion list are part of the editor'#39's colou' +
          'r theme: Color page, Code Insight.'
        WordWrap = True
      end
    end
    object tsHighlighting: TTabSheet
      Caption = 'Highlighting'
      TabVisible = False
      object lblHighlightNote: TLabel
        Left = 9
        Top = 313
        Width = 620
        Height = 45
        AutoSize = False
        Caption = 
          'The highlights take their colours from the colour theme of the ' +
          'Color page. In a Pascal unit the identifier'#39's places are found ' +
          'by code insight (a local name of one routine is not another rout' +
          'ine'#39's); elsewhere the word'#39's places are.'
        WordWrap = True
      end
      object gbMatching: TGroupBox
        Left = 9
        Top = 9
        Width = 620
        Height = 145
        Caption = ' Matching '
        TabOrder = 0
        object chkBrackets: TCheckBox
          Left = 9
          Top = 18
          Width = 592
          Height = 19
          Caption = 'Matching brac&kets: the bracket at the caret and its partner (red: none)'
          TabOrder = 0
        end
        object chkRainbow: TCheckBox
          Left = 9
          Top = 38
          Width = 592
          Height = 19
          Caption = '&Rainbow brackets: nested pairs in alternating colours'
          TabOrder = 1
        end
        object chkBlocks: TCheckBox
          Left = 9
          Top = 58
          Width = 592
          Height = 19
          Caption = 
            'Matching &words: begin ... end, try ... except ... end, repeat .' +
            '.. until'
          TabOrder = 2
        end
        object chkIdentifiers: TCheckBox
          Left = 9
          Top = 78
          Width = 592
          Height = 19
          Caption = '&Identifiers: the other places of the symbol at the caret'
          TabOrder = 3
        end
        object chkOccurrences: TCheckBox
          Left = 9
          Top = 98
          Width = 592
          Height = 19
          Caption = '&Occurrences of the selected word'
          TabOrder = 4
        end
        object chkFindMatches: TCheckBox
          Left = 9
          Top = 118
          Width = 592
          Height = 19
          Caption = '&Find matches: every match of the last search, until Esc'
          TabOrder = 5
        end
      end
      object gbHighlightDisplay: TGroupBox
        Left = 9
        Top = 160
        Width = 620
        Height = 65
        Caption = ' Display '
        TabOrder = 1
        object chkCurrentLine: TCheckBox
          Left = 9
          Top = 18
          Width = 592
          Height = 19
          Caption = '&Current line'
          TabOrder = 0
        end
        object chkIndentGuides: TCheckBox
          Left = 9
          Top = 38
          Width = 592
          Height = 19
          Caption = 'Indentation &guides, the one of the block at the caret highlighted'
          TabOrder = 1
        end
      end
      object gbWords: TGroupBox
        Left = 9
        Top = 231
        Width = 620
        Height = 73
        Caption = ' Words '
        TabOrder = 2
        object lblCustomIdents: TLabel
          Left = 9
          Top = 44
          Width = 108
          Height = 15
          Caption = 'C&ustom identifiers:'
          FocusControl = edCustomIdents
        end
        object chkFlowControl: TCheckBox
          Left = 9
          Top = 18
          Width = 592
          Height = 19
          Caption = 'F&low control: Exit, Break, Continue, Halt, Abort, raise and goto'
          TabOrder = 0
        end
        object edCustomIdents: TEdit
          Left = 123
          Top = 41
          Width = 488
          Height = 23
          Hint =
            'Identifiers in the colour of Custom identifier (Color page), sep' +
            'arated by blanks or commas'
          ParentShowHint = False
          ShowHint = True
          TabOrder = 1
        end
      end
    end
    object tsTyping: TTabSheet
      Caption = 'Typing'
      TabVisible = False
      object lblTypingNote: TLabel
        Left = 9
        Top = 123
        Width = 620
        Height = 45
        AutoSize = False
        Caption = 
          'Smart indent and Block completion work in Pascal files with Auto' +
          ' indent (Source Options). The commands - Line, Selection, Foldin' +
          'g - are in the Edit menu, the zoom on the page bar.'
        WordWrap = True
      end
      object gbTyping: TGroupBox
        Left = 9
        Top = 9
        Width = 620
        Height = 105
        Caption = ' Typing aids '
        TabOrder = 0
        object chkAutoClose: TCheckBox
          Left = 9
          Top = 18
          Width = 592
          Height = 19
          Caption = 
            '&Auto-close pairs: ( [ and quotes get their partner, a selection' +
            ' is wrapped'
          TabOrder = 0
        end
        object chkBlockCompletion: TCheckBox
          Left = 9
          Top = 38
          Width = 592
          Height = 19
          Caption = 
            '&Block completion: end, until or finally ... end after Enter on ' +
            'a new block'
          TabOrder = 1
        end
        object chkSmartIndent: TCheckBox
          Left = 9
          Top = 58
          Width = 592
          Height = 19
          Caption = 
            '&Smart indent: a level in after begin, then, do ...; end back un' +
            'der its block'
          TabOrder = 2
        end
        object chkCaretClick: TCheckBox
          Left = 9
          Top = 78
          Width = 592
          Height = 19
          Caption = 'Ctrl+Alt+c&lick adds a caret'
          TabOrder = 3
        end
      end
    end
    object tsInspections: TTabSheet
      Caption = 'Inspections'
      TabVisible = False
      object cbInspections: TCheckBox
        Left = 9
        Top = 9
        Width = 620
        Height = 19
        Caption = '&Code inspections: warnings of code that compiles but is likely wrong or unclear'
        TabOrder = 0
        OnClick = InspectionsClick
      end
      object lblInspectionsNote: TLabel
        Left = 9
        Top = 417
        Width = 620
        Height = 30
        AutoSize = False
        Caption = 
          'The warnings are underlined in the editor theme''s Warnings colour (Color page, Highlighting) and listed in the Error List; Alt+Enter offers a quick fix where there is one.'
        WordWrap = True
      end
      object pcInspections: TPageControl
        Left = 9
        Top = 34
        Width = 620
        Height = 377
        ActivePage = tsInspGeneral
        TabOrder = 1
        object tsInspGeneral: TTabSheet
          Caption = 'General'
          object gbInspBugs: TGroupBox
            Left = 9
            Top = 9
            Width = 594
            Height = 105
            Caption = ' Likely bugs '
            TabOrder = 0
            object cbInspFreeOutsideTry: TCheckBox
              Tag = 0
              Left = 9
              Top = 18
              Width = 574
              Height = 19
              Caption = 'An object &freed outside try ... finally'
              TabOrder = 0
            end
            object cbInspRaiseCast: TCheckBox
              Tag = 1
              Left = 9
              Top = 38
              Width = 574
              Height = 19
              Caption = '&raise of a typecast, not of a new exception'
              TabOrder = 1
            end
            object cbInspFormatArgs: TCheckBox
              Tag = 2
              Left = 9
              Top = 58
              Width = 574
              Height = 19
              Caption = 'Form&at''s arguments not as its format says'
              TabOrder = 2
            end
            object cbInspEmptyExcept: TCheckBox
              Tag = 3
              Left = 9
              Top = 78
              Width = 574
              Height = 19
              Caption = 'An empty e&xcept block (without a comment)'
              TabOrder = 3
            end
          end
          object gbInspCorrect: TGroupBox
            Left = 9
            Top = 120
            Width = 594
            Height = 105
            Caption = ' Correctness '
            TabOrder = 1
            object cbInspResultNotSet: TCheckBox
              Tag = 4
              Left = 9
              Top = 18
              Width = 574
              Height = 19
              Caption = 'A function that never sets its Res&ult'
              TabOrder = 0
            end
            object cbInspMissingInherited: TCheckBox
              Tag = 5
              Left = 9
              Top = 38
              Width = 574
              Height = 19
              Caption = 'An override of a constructor, destructor, Loaded ... without &inherited'
              TabOrder = 1
            end
            object cbInspDestroyCalled: TCheckBox
              Tag = 6
              Left = 9
              Top = 58
              Width = 574
              Height = 19
              Caption = '&Destroy called instead of Free'
              TabOrder = 2
            end
            object cbInspExitInFinally: TCheckBox
              Tag = 7
              Left = 9
              Top = 78
              Width = 574
              Height = 19
              Caption = 'E&xit, Break or Continue in a finally block'
              TabOrder = 3
            end
          end

          object gbInspStyle: TGroupBox
            Left = 9
            Top = 231
            Width = 594
            Height = 105
            Caption = ' Style '
            TabOrder = 2
            object cbInspCompareBool: TCheckBox
              Tag = 8
              Left = 9
              Top = 18
              Width = 574
              Height = 19
              Caption = 'A &Boolean compared with True or False'
              TabOrder = 0
            end
            object cbInspSelfAssign: TCheckBox
              Tag = 9
              Left = 9
              Top = 38
              Width = 574
              Height = 19
              Caption = 'A name assigned to it&self'
              TabOrder = 1
            end
            object cbInspEmptyStatement: TCheckBox
              Tag = 10
              Left = 9
              Top = 58
              Width = 574
              Height = 19
              Caption = 'An empty &statement after then, do or else'
              TabOrder = 2
            end
            object cbInspWith: TCheckBox
              Tag = 11
              Left = 9
              Top = 78
              Width = 574
              Height = 19
              Caption = 'A &with statement'
              TabOrder = 3
            end
          end
        end
        object tsInspWin64: TTabSheet
          Caption = 'Win64'
          object lblWin64Inspections: TLabel
            Left = 9
            Top = 9
            Width = 594
            Height = 45
            AutoSize = False
            Caption =
              'Code that RAD Studio''s dcc64 compiles but that runs wrong in a 64-bit program, or that it re' +
              'fuses. They are looked for while the active project''s target platform is Win64, in the code ' +
              'a Win64 build compiles; Code inspections above switches them off with the o' +
              'thers.'
            WordWrap = True
          end
          object gbInspWin64: TGroupBox
            Left = 9
            Top = 60
            Width = 594
            Height = 145
            Caption = ' Win64 and Unicode '
            TabOrder = 0
            object cbInspPtrCast: TCheckBox
              Tag = 12
              Left = 9
              Top = 18
              Width = 574
              Height = 19
              Caption = 'A &pointer, object or PChar cast to Integer, Cardinal or DWORD, and back'
              TabOrder = 0
            end
            object cbInspWindowLong: TCheckBox
              Tag = 13
              Left = 9
              Top = 38
              Width = 574
              Height = 19
              Caption = 'Set&WindowLong / GetWindowLong with GWL_WNDPROC, GWL_USERDATA, DWL_* ... (not *Ptr)'
              TabOrder = 1
            end
            object cbInspAsm: TCheckBox
              Tag = 14
              Left = 9
              Top = 58
              Width = 574
              Height = 19
              Caption = '&Assembler: an asm block inside a Pascal routine, an x86 assembler routine'
              TabOrder = 2
            end
            object cbInspStringBytes: TCheckBox
              Tag = 15
              Left = 9
              Top = 78
              Width = 574
              Height = 19
              Caption = '&Bytes of a string counted by Length; SizeOf(Char) taken as 1'
              TabOrder = 3
            end
            object cbInspExtended: TCheckBox
              Tag = 16
              Left = 9
              Top = 98
              Width = 574
              Height = 19
              Caption = '&Extended in a record (10 bytes in Delphi 6, 8 for Win64); Set8087CW'
              TabOrder = 4
            end
            object cbInspWin64Missing: TCheckBox
              Tag = 17
              Left = 9
              Top = 118
              Width = 574
              Height = 19
              Caption = 'A routine or value of the &modernized RTL/VCL that RAD Studio does not have'
              TabOrder = 5
            end
          end
        end
        object tsInspAndroid: TTabSheet
          Caption = 'Android'
          object lblAndroidInspections: TLabel
            Left = 9
            Top = 9
            Width = 594
            Height = 45
            AutoSize = False
            Caption = 
              'Code that RAD Studio''s Android compiler refuses, with the message its build would give. They a' +
              're looked for while the active project''s target platform is Android, in the code an Android ' +
              'build compiles; Code inspections above switches them off with the others.'
            WordWrap = True
          end
          object gbInspAndroid: TGroupBox
            Left = 9
            Top = 60
            Width = 594
            Height = 45
            Caption = ' Android '
            TabOrder = 0
            object cbInspDroidJumps: TCheckBox
              Tag = 18
              Left = 9
              Top = 18
              Width = 574
              Height = 19
              Caption = '&asm and exports'
              TabOrder = 0
            end

          end
        end
        object tsInspPatterns: TTabSheet
          Caption = 'Your Inspections'
          object lblPatternsNote: TLabel
            Left = 9
            Top = 9
            Width = 594
            Height = 30
            AutoSize = False
            Caption = 
              'Your saved patterns of Search | Structural Search. A checked one is a code inspection: a warning at each match, its replacement the quick fix. Code inspections above turns them on and off with the others.'
            WordWrap = True
          end
          object lvPatterns: TListView
            Left = 9
            Top = 45
            Width = 498
            Height = 295
            Checkboxes = True
            Columns = <
              item
                Caption = 'Pattern'
                Width = 146
              end
              item
                Caption = 'Warning'
                Width = 347
              end>
            HideSelection = False
            ReadOnly = True
            RowSelect = True
            TabOrder = 0
            ViewStyle = vsReport
            OnDblClick = btnPatEditClick
            OnSelectItem = lvPatternsSelectItem
          end
          object btnPatNew: TButton
            Left = 515
            Top = 45
            Width = 88
            Height = 26
            Caption = '&New...'
            TabOrder = 1
            OnClick = btnPatNewClick
          end
          object btnPatEdit: TButton
            Left = 515
            Top = 79
            Width = 88
            Height = 26
            Caption = '&Edit...'
            TabOrder = 2
            OnClick = btnPatEditClick
          end
          object btnPatDelete: TButton
            Left = 515
            Top = 113
            Width = 88
            Height = 26
            Caption = '&Delete'
            TabOrder = 3
            OnClick = btnPatDeleteClick
          end
        end
      end
    end
    object tsSpelling: TTabSheet
      Caption = 'Spelling'
      TabVisible = False
      object cbSpellCheck: TCheckBox
        Left = 9
        Top = 9
        Width = 620
        Height = 19
        Caption = 'Check &spelling: misspelled words underlined as you type'
        TabOrder = 0
        OnClick = SpellCheckClick
      end
      object gbSpellWhat: TGroupBox
        Left = 9
        Top = 34
        Width = 620
        Height = 85
        Caption = ' Check '
        TabOrder = 1
        object cbSpellComments: TCheckBox
          Left = 9
          Top = 18
          Width = 600
          Height = 19
          Caption = 'Co&mments, and the text of Markdown and plain text files'
          TabOrder = 0
        end
        object cbSpellStrings: TCheckBox
          Left = 9
          Top = 38
          Width = 600
          Height = 19
          Caption = 'S&tring literals'
          TabOrder = 1
        end
        object cbSpellInspector: TCheckBox
          Left = 9
          Top = 58
          Width = 600
          Height = 19
          Caption = 'Captions, hints and texts in the &Object Inspector'
          TabOrder = 2
        end
      end
      object gbSpellLanguages: TGroupBox
        Left = 9
        Top = 125
        Width = 307
        Height = 230
        Caption = ' Languages '
        TabOrder = 2
        object clbSpellLanguages: TCheckListBox
          Left = 9
          Top = 18
          Width = 289
          Height = 203
          ItemHeight = 15
          TabOrder = 0
        end
      end
      object gbSpellWords: TGroupBox
        Left = 322
        Top = 125
        Width = 307
        Height = 230
        Caption = ' Dictionary '
        TabOrder = 3
        object memSpellWords: TMemo
          Left = 9
          Top = 18
          Width = 289
          Height = 203
          ScrollBars = ssVertical
          TabOrder = 0
          WordWrap = False
        end
      end
      object lblSpellNote: TLabel
        Left = 9
        Top = 361
        Width = 620
        Height = 60
        AutoSize = False
        Caption =
          'With no language checked, Windows'#39' own language and English (United States) are checked. A word is misspelled only when every language checked lacks it, so a comment may mix two. The dictionary holds your words, one a line; a quick fix adds to it. The marks are drawn in the editor theme'#39's Spelling colour (Color page, Highlighting).'
        WordWrap = True
      end
    end
  end
  object Actions: TActionList
    Left = 12
    Top = 386
    object aFileTypeNew: TAction
      Caption = '&New'
      OnExecute = aFileTypeNewExecute
    end
    object aFileTypeDelete: TAction
      Caption = '&Delete'
      OnExecute = aFileTypeDeleteExecute
      OnUpdate = FileTypeDeleteUpdate
    end
    object aCodeTemplates: TAction
      Caption = 'Edit &Code Templates...'
      OnExecute = aCodeTemplatesExecute
    end
    object aModuleUp: TAction
      Caption = 'Move &Up'
      OnExecute = ModuleMoveExecute
      OnUpdate = ModuleMoveUpdate
    end
    object aModuleDown: TAction
      Caption = 'Move D&own'
      OnExecute = ModuleMoveExecute
      OnUpdate = ModuleMoveUpdate
    end
    object aThemeDuplicate: TAction
      Caption = '&Duplicate...'
      OnExecute = aThemeDuplicateExecute
    end
    object aThemeRename: TAction
      Caption = '&Rename...'
      OnExecute = aThemeRenameExecute
      OnUpdate = ThemeUserUpdate
    end
    object aThemeDelete: TAction
      Caption = 'De&lete'
      OnExecute = aThemeDeleteExecute
      OnUpdate = ThemeUserUpdate
    end
    object aThemeImport: TAction
      Caption = 'I&mport...'
      OnExecute = aThemeImportExecute
    end
    object aThemeExport: TAction
      Caption = 'E&xport...'
      OnExecute = aThemeExportExecute
    end
  end
end