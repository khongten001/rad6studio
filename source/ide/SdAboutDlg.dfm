object AboutDlg: TAboutDlg
  Left = 200
  Top = 120
  ActiveControl = btnClose
  BorderIcons = [biSystemMenu]
  BorderStyle = bsDialog
  Caption = 'About RAD Studio'
  ClientHeight = 375
  ClientWidth = 640
  Color = clWindow
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  KeyPreview = True
  OldCreateOrder = False
  Position = poOwnerFormCenter
  PixelsPerInch = 96
  TextHeight = 15
  OnCreate = FormCreate
  object lblTitle: TLabel
    Left = 202
    Top = 12
    Width = 150
    Height = 48
    Caption = 'RAD Studio'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -36
    Font.Name = 'Segoe UI Semilight'
    Font.Style = []
    ParentFont = False
  end
  object lblEdition: TLabel
    Left = 202
    Top = 60
    Width = 85
    Height = 21
    Caption = 'for Delphi 6'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clGrayText
    Font.Height = -16
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
  end
  object lblVersion: TLabel
    Left = 202
    Top = 97
    Width = 83
    Height = 15
    Caption = 'Version 1.0.0.0'
  end
  object lblCopyright: TLabel
    Left = 202
    Top = 115
    Width = 163
    Height = 15
    Caption = 'Copyright (c) 2026 iznoguuud'
  end
  object lblLicense: TLabel
    Left = 202
    Top = 133
    Width = 172
    Height = 15
    Caption = 'Released under the MIT License'
  end
  object lblRepo: TLabel
    Left = 202
    Top = 151
    Width = 172
    Height = 15
    Cursor = crHandPoint
    Hint = 'https://github.com/iznoguuud/d6studio'
    Caption = 'github.com/iznoguuud/d6studio'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clHotLight
    Font.Height = -12
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
    ParentShowHint = False
    ShowHint = True
    OnClick = lblRepoClick
    OnMouseEnter = lblRepoMouseEnter
    OnMouseLeave = lblRepoMouseLeave
  end
  object mmLicense: TMemo
    Left = 202
    Top = 182
    Width = 426
    Height = 130
    Anchors = [akLeft, akTop, akRight]
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clGrayText
    Font.Height = -12
    Font.Name = 'Segoe UI'
    Font.Style = []
    Lines.Strings = (
      'RAD Studio, an integrated development environment for Borland Del' +
        'phi 6, is released under the MIT License (LICENSE.txt). Parts ma' +
        'de by others keep their own licenses: Scintilla and Lexilla, its' +
        ' editing component (Copyright Neil Hodgson; its Scintilla.dll with changes of its own), under their own lic' +
        'ense; FastMM4, the memory manager of the modernized RTL (Copyrig' +
        'ht Pierre le Riche / Professional Software Development), under t' +
        'he Mozilla Public License 1.1 or the GNU Lesser General Public L' +
        'icense 2.1; the Fastcode project'#39's string and memory routines of th' +
        'e modernized RTL (FastMove, Copyright John O'#39'Harrow, under the z' +
        'lib license; the Fastcode Libraries, under the Mozilla Public Lic' +
        'ense 1.1); its icons, made from JetBrains'#39' IntelliJ Platform ic' +
        'ons (Copyright JetBrains s.r.o. and contributors), under the Apa' +
        'che License, Version 2.0 (THIRD-PARTY-NOTICES.md); the Windows 1' +
        '1 components'#39' icon shapes, made from Microsoft'#39's Fluent UI System' +
        ' Icons (Copyright Microsoft Corporation), under the MIT License (' +
        'THIRD-PARTY-NOTICES.md); JetBrains Mono, the default font of the c' +
        'ode editor and the AI Assistant, which Setup installs (Copyright' +
        ' The JetBrains Mono Project Authors), under the SIL Open Font Li' +
        'cense 1.1 (THIRD-PARTY-NOTICES.md); Roboto, Android'#39's typeface, ' +
        'which Setup installs with the Material controls (Copyright The R' +
        'oboto Project Authors), under the SIL Open Font License 1.1 (THI' +
        'RD-PARTY-NOTICES.md); Microsoft'#39's W' +
        'indows Help program (WinHlp32), which Setup installs, under Micr' +
        'osoft'#39's terms. With thanks to Arnaud Bouchez'#39's Enhanced Run-Ti' +
        'me Library for Delphi 7 (Synopse) and Andreas Hausladen'#39's VCLFix' +
        'Pack, which showed which Delphi 6 bugs the modernized RTL/VCL fi' +
        'xes and which routines it speeds up; none of their code is inclu' +
        'ded. Delphi and Borland are trademarks of their owners' +
        ' (today Embarcadero Technologies, Inc.). D6 Studio is not affili' +
        'ated with, endorsed or sponsored by them, and contains none of B' +
        'orland'#39's files.')
    ParentColor = True
    ParentFont = False
    ReadOnly = True
    ScrollBars = ssVertical
    TabOrder = 1
    WantReturns = False
  end
  object pnlPicture: TPanel
    Left = 12
    Top = 12
    Width = 174
    Height = 300
    BevelOuter = bvNone
    Color = clWindow
    TabOrder = 0
  end
  object pnlFooter: TPanel
    Left = 0
    Top = 324
    Width = 640
    Height = 51
    Anchors = [akLeft, akRight, akBottom]
    BevelOuter = bvNone
    Color = clBtnFace
    TabOrder = 2
    DesignSize = (
      640
      51)
    object lnFooter: TShape
      Left = 0
      Top = 0
      Width = 640
      Height = 1
      Anchors = [akLeft, akTop, akRight]
      Brush.Color = cl3DLight
      Pen.Color = cl3DLight
    end
    object btnNote: TButton
      Left = 420
      Top = 13
      Width = 112
      Height = 26
      Anchors = [akTop, akRight]
      Caption = 'Personal &Note...'
      TabOrder = 0
      OnClick = btnNoteClick
    end
    object btnClose: TButton
      Left = 540
      Top = 13
      Width = 88
      Height = 26
      Anchors = [akTop, akRight]
      Cancel = True
      Caption = 'Close'
      Default = True
      ModalResult = 1
      TabOrder = 1
    end
  end
end
