object DeviceForm: TDeviceForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Device Demo'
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
    Width = 129
    Height = 20
    Caption = 'The device'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'MS Sans Serif'
    Font.Style = []
    ParentFont = False
  end
  object PageDevice: TPageControl
    Left = 8
    Top = 36
    Width = 344
    Height = 596
    ActivePage = SheetDevice
    TabOrder = 0
    object SheetDevice: TTabSheet
      Caption = 'Device'
      object LabelDevice: TLabel
        Left = 8
        Top = 8
        Width = 100
        Height = 13
        Caption = 'Android API level'
      end
      object EditText: TEdit
        Left = 8
        Top = 32
        Width = 320
        Height = 21
        TabOrder = 0
        Text = 'Hello from Delphi 6'
      end
      object ButtonCopy: TButton
        Left = 8
        Top = 64
        Width = 156
        Height = 25
        Caption = 'Copy'
        TabOrder = 1
        OnClick = ButtonCopyClick
      end
      object ButtonPaste: TButton
        Left = 172
        Top = 64
        Width = 156
        Height = 25
        Caption = 'Paste'
        TabOrder = 2
        OnClick = ButtonPasteClick
      end
      object ButtonShare: TButton
        Left = 8
        Top = 100
        Width = 156
        Height = 25
        Caption = 'Share'
        TabOrder = 3
        OnClick = ButtonShareClick
      end
      object ButtonOpen: TButton
        Left = 172
        Top = 100
        Width = 156
        Height = 25
        Caption = 'Open a web page'
        TabOrder = 4
        OnClick = ButtonOpenClick
      end
      object ButtonVibrate: TButton
        Left = 8
        Top = 136
        Width = 156
        Height = 25
        Caption = 'Vibrate'
        TabOrder = 5
        OnClick = ButtonVibrateClick
      end
      object ButtonNotify: TButton
        Left = 172
        Top = 136
        Width = 156
        Height = 25
        Caption = 'Notify'
        TabOrder = 6
        OnClick = ButtonNotifyClick
      end
      object ButtonSpeak: TButton
        Left = 8
        Top = 172
        Width = 156
        Height = 25
        Caption = 'Speak the text'
        TabOrder = 7
        OnClick = ButtonSpeakClick
      end
      object ButtonBackground: TButton
        Left = 172
        Top = 172
        Width = 156
        Height = 25
        Caption = 'Work in the background'
        TabOrder = 8
        OnClick = ButtonBackgroundClick
      end
      object LabelWork: TLabel
        Left = 8
        Top = 208
        Width = 320
        Height = 13
        AutoSize = False
        Caption = 'No work in the background.'
      end
    end
    object SheetSensors: TTabSheet
      Caption = 'Sensors'
      ImageIndex = 1
      object LabelMotion: TLabel
        Left = 8
        Top = 48
        Width = 40
        Height = 13
        Caption = 'Motion:'
      end
      object LabelCompass: TLabel
        Left = 8
        Top = 72
        Width = 51
        Height = 13
        Caption = 'Compass:'
      end
      object LabelLight: TLabel
        Left = 8
        Top = 96
        Width = 26
        Height = 13
        Caption = 'Light:'
      end
      object LabelLocation: TLabel
        Left = 8
        Top = 168
        Width = 320
        Height = 13
        AutoSize = False
        Caption = 'Location:'
      end
      object ButtonSensors: TButton
        Left = 8
        Top = 8
        Width = 320
        Height = 25
        Caption = 'Start the sensors'
        TabOrder = 0
        OnClick = ButtonSensorsClick
      end
      object ButtonLocation: TButton
        Left = 8
        Top = 128
        Width = 320
        Height = 25
        Caption = 'Where am I?'
        TabOrder = 1
        OnClick = ButtonLocationClick
      end
    end
    object SheetPhoto: TTabSheet
      Caption = 'Photo'
      ImageIndex = 2
      object LabelPhoto: TLabel
        Left = 8
        Top = 44
        Width = 320
        Height = 13
        AutoSize = False
        Caption = 'No photo yet.'
      end
      object ImagePhoto: TImage
        Left = 8
        Top = 68
        Width = 320
        Height = 440
        Center = True
        Proportional = True
        Stretch = True
      end
      object ButtonTake: TButton
        Left = 8
        Top = 8
        Width = 156
        Height = 25
        Caption = 'Take a photo'
        TabOrder = 0
        OnClick = ButtonTakeClick
      end
      object ButtonPick: TButton
        Left = 172
        Top = 8
        Width = 156
        Height = 25
        Caption = 'Pick a photo'
        TabOrder = 1
        OnClick = ButtonPickClick
      end
    end
    object SheetConnect: TTabSheet
      Caption = 'Connect'
      ImageIndex = 3
      object LabelBluetooth: TLabel
        Left = 8
        Top = 44
        Width = 320
        Height = 13
        AutoSize = False
        Caption = 'Bluetooth:'
      end
      object LabelTag: TLabel
        Left = 8
        Top = 320
        Width = 320
        Height = 13
        AutoSize = False
        Caption = 'NFC:'
      end
      object ButtonPaired: TButton
        Left = 8
        Top = 8
        Width = 320
        Height = 25
        Caption = 'Paired Bluetooth devices'
        TabOrder = 0
        OnClick = ButtonPairedClick
      end
      object ListDevices: TListBox
        Left = 8
        Top = 64
        Width = 320
        Height = 200
        ItemHeight = 13
        TabOrder = 1
      end
      object ButtonNfc: TButton
        Left = 8
        Top = 284
        Width = 320
        Height = 25
        Caption = 'Read NFC tags'
        TabOrder = 2
        OnClick = ButtonNfcClick
      end
      object MemoTag: TMemo
        Left = 8
        Top = 340
        Width = 320
        Height = 120
        ReadOnly = True
        TabOrder = 3
      end
    end
  end
  object TimerWork: TTimer
    Enabled = False
    OnTimer = TimerWorkTimer
    Left = 320
    Top = 8
  end
end