{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

unit SocketsMain;

{ Sockets on Android: a chat over ScktComp's TServerSocket and TClientSocket - listen on one device, connect from
  another on the same network, or from the same device to 127.0.0.1 -, and a web page fetched with Indy's TIdHTTP -
  http:// or https://, redirects followed -, whose calls wait while the screen goes on. }

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ComCtrls, ScktComp,
  IdBaseComponent, IdComponent, IdTCPConnection, IdTCPClient, IdHTTP, IdStack;

type
  TSocketsForm = class(TForm)
    LabelTitle: TLabel;
    PageSockets: TPageControl;
    SheetChat: TTabSheet;
    SheetWeb: TTabSheet;
    LabelMe: TLabel;
    LabelPort: TLabel;
    EditPort: TEdit;
    ButtonListen: TButton;
    LabelHost: TLabel;
    EditHost: TEdit;
    ButtonConnect: TButton;
    MemoChat: TMemo;
    EditMessage: TEdit;
    ButtonSend: TButton;
    LabelWebHost: TLabel;
    EditWebHost: TEdit;
    ButtonFetch: TButton;
    LabelWebNote: TLabel;
    MemoWeb: TMemo;
    ServerSocket1: TServerSocket;
    ClientSocket1: TClientSocket;
    IdHTTP1: TIdHTTP;
    procedure FormCreate(Sender: TObject);
    procedure ButtonListenClick(Sender: TObject);
    procedure ButtonConnectClick(Sender: TObject);
    procedure ButtonSendClick(Sender: TObject);
    procedure ButtonFetchClick(Sender: TObject);
    procedure ServerSocket1Listen(Sender: TObject; Socket: TCustomWinSocket);
    procedure ServerSocket1ClientConnect(Sender: TObject; Socket: TCustomWinSocket);
    procedure ServerSocket1ClientDisconnect(Sender: TObject; Socket: TCustomWinSocket);
    procedure ServerSocket1ClientRead(Sender: TObject; Socket: TCustomWinSocket);
    procedure ClientSocket1Connect(Sender: TObject; Socket: TCustomWinSocket);
    procedure ClientSocket1Disconnect(Sender: TObject; Socket: TCustomWinSocket);
    procedure ClientSocket1Read(Sender: TObject; Socket: TCustomWinSocket);
    procedure ClientSocket1Error(Sender: TObject; Socket: TCustomWinSocket; ErrorEvent: TErrorEvent;
      var ErrorCode: Integer);
  private
    procedure Note(const S: string);
  end;

var
  SocketsForm: TSocketsForm;

implementation

{$R *.dfm}

procedure TSocketsForm.Note(const S: string);
begin
  MemoChat.Lines.Add(S);
end;

procedure TSocketsForm.FormCreate(Sender: TObject);
begin
  LabelMe.Caption := 'This device: ' + GStack.LocalAddress;
end;

{ ---- the chat ---- }

procedure TSocketsForm.ButtonListenClick(Sender: TObject);
begin
  if ServerSocket1.Active then
  begin
    ServerSocket1.Close;
    ButtonListen.Caption := 'Listen';
    Note('Stopped listening');
    Exit;
  end;
  ServerSocket1.Port := StrToInt(EditPort.Text);
  ServerSocket1.Open;
  ButtonListen.Caption := 'Stop';
end;

procedure TSocketsForm.ServerSocket1Listen(Sender: TObject; Socket: TCustomWinSocket);
begin
  Note('Listening on port ' + EditPort.Text);
end;

procedure TSocketsForm.ServerSocket1ClientConnect(Sender: TObject; Socket: TCustomWinSocket);
begin
  Note(Socket.RemoteAddress + ' joined');
end;

procedure TSocketsForm.ServerSocket1ClientDisconnect(Sender: TObject; Socket: TCustomWinSocket);
begin
  Note(Socket.RemoteAddress + ' left');
end;

procedure TSocketsForm.ServerSocket1ClientRead(Sender: TObject; Socket: TCustomWinSocket);
begin
  Note(Socket.RemoteAddress + ': ' + Trim(Socket.ReceiveText));
end;

procedure TSocketsForm.ButtonConnectClick(Sender: TObject);
begin
  if ClientSocket1.Active then
  begin
    ClientSocket1.Close;
    Exit;
  end;
  ClientSocket1.Host := EditHost.Text;
  ClientSocket1.Port := StrToInt(EditPort.Text);
  ClientSocket1.Open;
  ButtonConnect.Caption := 'Connecting...';
end;

procedure TSocketsForm.ClientSocket1Connect(Sender: TObject; Socket: TCustomWinSocket);
begin
  Note('Connected to ' + Socket.RemoteAddress);
  ButtonConnect.Caption := 'Disconnect';
end;

procedure TSocketsForm.ClientSocket1Disconnect(Sender: TObject; Socket: TCustomWinSocket);
begin
  Note('Disconnected');
  ButtonConnect.Caption := 'Connect';
end;

procedure TSocketsForm.ClientSocket1Read(Sender: TObject; Socket: TCustomWinSocket);
begin
  Note('Server: ' + Trim(Socket.ReceiveText));
end;

procedure TSocketsForm.ClientSocket1Error(Sender: TObject; Socket: TCustomWinSocket; ErrorEvent: TErrorEvent;
  var ErrorCode: Integer);
begin
  Note('Could not connect: socket error ' + IntToStr(ErrorCode));
  ErrorCode := 0;
  ButtonConnect.Caption := 'Connect';
end;

{ a message from the client to its server, else from the server to everyone connected to it }
procedure TSocketsForm.ButtonSendClick(Sender: TObject);
var
  S: string;
  I: Integer;
begin
  S := EditMessage.Text;
  if S = '' then Exit;
  if ClientSocket1.Active then
    ClientSocket1.Socket.SendText(S + #13#10)
  else if ServerSocket1.Active and (ServerSocket1.Socket.ActiveConnections > 0) then
    for I := 0 to ServerSocket1.Socket.ActiveConnections - 1 do
      ServerSocket1.Socket.Connections[I].SendText(S + #13#10)
  else
  begin
    ShowMessage('Listen, or connect to a device that listens, first.');
    Exit;
  end;
  Note('Me: ' + S);
  EditMessage.Text := '';
end;

{ ---- the web ---- }

{ the page at the address typed: its status line, its headers, then the start of its text; an address without
  http:// or https:// is taken as http:// }
procedure TSocketsForm.ButtonFetchClick(Sender: TObject);
var
  URL, Page: string;
begin
  MemoWeb.Lines.Clear;
  URL := Trim(EditWebHost.Text);
  if URL = '' then
  begin
    ShowMessage('Type a web address, such as https://example.com.');
    Exit;
  end;
  if Pos('://', URL) = 0 then URL := 'http://' + URL;
  ButtonFetch.Enabled := False;
  try
    try
      Page := IdHTTP1.Get(URL);
      MemoWeb.Lines.Add(IdHTTP1.ResponseText);
      MemoWeb.Lines.AddStrings(IdHTTP1.Response.RawHeaders);
      MemoWeb.Lines.Add('');
      MemoWeb.Lines.Add(Copy(Page, 1, 2000));
    except
      on E: EIdHTTPProtocolException do MemoWeb.Lines.Add(E.Message);
      on E: Exception do MemoWeb.Lines.Add(E.Message);
    end;
  finally
    ButtonFetch.Enabled := True;
  end;
end;
end.