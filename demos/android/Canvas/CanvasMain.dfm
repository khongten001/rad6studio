object CanvasForm: TCanvasForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Canvas Demo'
  ClientHeight = 640
  ClientWidth = 360
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  KeyPreview = True
  OldCreateOrder = False
  OnKeyDown = FormKeyDown
  PixelsPerInch = 96
  TextHeight = 13
  object LabelTitle: TLabel
    Left = 8
    Top = 8
    Width = 171
    Height = 20
    Caption = 'Canvas, touch and keys'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'MS Sans Serif'
    Font.Style = []
    ParentFont = False
  end
  object PaintPad: TPaintBox
    Left = 8
    Top = 36
    Width = 344
    Height = 260
    OnMouseDown = PaintPadMouseDown
    OnMouseMove = PaintPadMouseMove
    OnMouseUp = PaintPadMouseUp
    OnPaint = PaintPadPaint
  end
  object LabelTouch: TLabel
    Left = 8
    Top = 302
    Width = 69
    Height = 13
    Caption = 'Touch the pad'
  end
  object PaintShapes: TPaintBox
    Left = 8
    Top = 412
    Width = 344
    Height = 64
    OnPaint = PaintShapesPaint
  end
  object GroupBoxPen: TGroupBox
    Left = 8
    Top = 322
    Width = 344
    Height = 81
    Caption = 'Pen'
    TabOrder = 0
    object RadioBlack: TRadioButton
      Left = 8
      Top = 20
      Width = 72
      Height = 17
      Caption = 'Black'
      Checked = True
      TabOrder = 0
      TabStop = True
    end
    object RadioRed: TRadioButton
      Left = 88
      Top = 20
      Width = 72
      Height = 17
      Caption = 'Red'
      TabOrder = 1
    end
    object RadioBlue: TRadioButton
      Left = 168
      Top = 20
      Width = 72
      Height = 17
      Caption = 'Blue'
      TabOrder = 2
    end
    object CheckThick: TCheckBox
      Left = 8
      Top = 48
      Width = 80
      Height = 17
      Caption = 'Thick'
      TabOrder = 3
    end
    object ButtonClear: TButton
      Left = 232
      Top = 44
      Width = 104
      Height = 25
      Caption = 'Clear'
      TabOrder = 4
      OnClick = ButtonClearClick
    end
  end
  object GroupBoxKeys: TGroupBox
    Left = 8
    Top = 484
    Width = 344
    Height = 97
    Caption = 'Keys'
    TabOrder = 1
    object LabelKeys: TLabel
      Left = 8
      Top = 20
      Width = 129
      Height = 13
      Caption = 'Press a key on a keyboard'
    end
    object LabelTyped: TLabel
      Left = 8
      Top = 72
      Width = 177
      Height = 13
      Caption = 'Type into the edit: a digit is refused'
    end
    object EditType: TEdit
      Left = 8
      Top = 40
      Width = 328
      Height = 21
      TabOrder = 0
      OnKeyPress = EditTypeKeyPress
    end
  end
end
