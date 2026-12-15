object SocketsForm: TSocketsForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Sockets Demo'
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
  PixelsPerInch = 96
  TextHeight = 13
  object LabelTitle: TLabel
    Left = 8
    Top = 8
    Width = 58
    Height = 20
    Caption = 'Sockets'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'MS Sans Serif'
    Font.Style = []
    ParentFont = False
  end
  object PageSockets: TPageControl
    Left = 8
    Top = 36
    Width = 344
    Height = 596
    ActivePage = SheetWeb
    TabOrder = 0
    object SheetChat: TTabSheet
      Caption = 'Chat'
      object LabelMe: TLabel
        Left = 8
        Top = 8
        Width = 58
        Height = 13
        Caption = 'This device:'
      end
      object LabelPort: TLabel
        Left = 8
        Top = 36
        Width = 19
        Height = 13
        Caption = 'Port'
      end
      object LabelHost: TLabel
        Left = 8
        Top = 68
        Width = 22
        Height = 13
        Caption = 'Host'
      end
      object EditPort: TEdit
        Left = 48
        Top = 32
        Width = 64
        Height = 21
        TabOrder = 0
        Text = '5050'
      end
      object ButtonListen: TButton
        Left = 120
        Top = 30
        Width = 96
        Height = 25
        Caption = 'Listen'
        TabOrder = 1
        OnClick = ButtonListenClick
      end
      object EditHost: TEdit
        Left = 48
        Top = 64
        Width = 160
        Height = 21
        TabOrder = 2
        Text = '127.0.0.1'
      end
      object ButtonConnect: TButton
        Left = 216
        Top = 62
        Width = 112
        Height = 25
        Caption = 'Connect'
        TabOrder = 3
        OnClick = ButtonConnectClick
      end
      object MemoChat: TMemo
        Left = 8
        Top = 96
        Width = 320
        Height = 384
        ReadOnly = True
        ScrollBars = ssVertical
        TabOrder = 4
      end
      object EditMessage: TEdit
        Left = 8
        Top = 492
        Width = 232
        Height = 21
        TabOrder = 5
      end
      object ButtonSend: TButton
        Left = 248
        Top = 490
        Width = 80
        Height = 25
        Caption = 'Send'
        TabOrder = 6
        OnClick = ButtonSendClick
      end
    end
    object SheetWeb: TTabSheet
      Caption = 'Web'
      ImageIndex = 1
      object LabelWebHost: TLabel
        Left = 8
        Top = 12
        Width = 38
        Height = 13
        Caption = 'Address'
      end
      object LabelWebNote: TLabel
        Left = 8
        Top = 40
        Width = 236
        Height = 13
        Caption = 'The status, headers and page, by Indy'#39's TIdHTTP'
      end
      object EditWebHost: TEdit
        Left = 52
        Top = 8
        Width = 172
        Height = 21
        TabOrder = 0
        Text = 'https://example.com'
      end
      object ButtonFetch: TButton
        Left = 232
        Top = 6
        Width = 96
        Height = 25
        Caption = 'Fetch'
        TabOrder = 1
        OnClick = ButtonFetchClick
      end
      object MemoWeb: TMemo
        Left = 8
        Top = 60
        Width = 320
        Height = 452
        ReadOnly = True
        ScrollBars = ssVertical
        TabOrder = 2
      end
    end
  end
  object ServerSocket1: TServerSocket
    Active = False
    Port = 5050
    ServerType = stNonBlocking
    OnListen = ServerSocket1Listen
    OnClientConnect = ServerSocket1ClientConnect
    OnClientDisconnect = ServerSocket1ClientDisconnect
    OnClientRead = ServerSocket1ClientRead
    Left = 280
    Top = 4
  end
  object ClientSocket1: TClientSocket
    Active = False
    ClientType = ctNonBlocking
    Port = 5050
    OnConnect = ClientSocket1Connect
    OnDisconnect = ClientSocket1Disconnect
    OnRead = ClientSocket1Read
    OnError = ClientSocket1Error
    Left = 312
    Top = 4
  end
  object IdHTTP1: TIdHTTP
    MaxLineAction = maException
    ReadTimeout = 0
    AllowCookies = True
    HandleRedirects = True
    ProxyParams.BasicAuthentication = False
    ProxyParams.ProxyPort = 0
    Request.ContentLength = -1
    Request.ContentRangeEnd = 0
    Request.ContentRangeStart = 0
    Request.ContentType = 'text/html'
    Request.Accept = 'text/html, */*'
    Request.BasicAuthentication = False
    Request.UserAgent = 'Mozilla/3.0 (compatible; Indy Library)'
    HTTPOptions = [hoForceEncodeParams]
    Left = 248
    Top = 4
  end
end
