{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

unit WebMain;

{ A web browser: TWebBrowser under an address box and Back, Forward, Reload and Stop, a progress bar while a page
  loads, its title in the status line. The program is a share target too (AndroidShare): a link shared from another
  app - the browser's, a message's - opens in it, other shared text is shown as a page. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ComCtrls,
  OleCtrls, SHDocVw, AndroidShare;

type
  TWebForm = class(TForm)
    PanelAddress: TPanel;
    EditAddress: TEdit;
    ButtonGo: TButton;
    PanelNavigate: TPanel;
    ButtonBack: TButton;
    ButtonForward: TButton;
    ButtonReload: TButton;
    ButtonStop: TButton;
    ProgressBar1: TProgressBar;
    StatusBar1: TStatusBar;
    WebBrowser1: TWebBrowser;
    procedure FormCreate(Sender: TObject);
    procedure ButtonGoClick(Sender: TObject);
    procedure ButtonBackClick(Sender: TObject);
    procedure ButtonForwardClick(Sender: TObject);
    procedure ButtonReloadClick(Sender: TObject);
    procedure ButtonStopClick(Sender: TObject);
    procedure WebBrowser1BeforeNavigate2(Sender: TObject; const pDisp: IDispatch; var URL, Flags, TargetFrameName,
      PostData, Headers: OleVariant; var Cancel: WordBool);
    procedure WebBrowser1DocumentComplete(Sender: TObject; const pDisp: IDispatch; var URL: OleVariant);
    procedure WebBrowser1TitleChange(Sender: TObject; const Text: WideString);
    procedure WebBrowser1ProgressChange(Sender: TObject; Progress, ProgressMax: Integer);
    procedure WebBrowser1CommandStateChange(Sender: TObject; Command: Integer; Enable: WordBool);
  private
    procedure ShareReceived(Sender: TObject);
    procedure OpenShared;
  end;

var
  WebForm: TWebForm;

implementation

{$R *.dfm}

const
  HomePage = 'https://github.com/tony2u/rad6studio';

{ S with the characters HTML gives a meaning written as entities }
function HtmlText(const S: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(S) do
    case S[I] of
      '<': Result := Result + '&lt;';
      '>': Result := Result + '&gt;';
      '&': Result := Result + '&amp;';
      '"': Result := Result + '&quot;';
    else
      Result := Result + S[I];
    end;
end;

procedure TWebForm.FormCreate(Sender: TObject);
begin
  OnShareReceived := ShareReceived;
  if HasShared then OpenShared else WebBrowser1.Navigate(HomePage);
end;

procedure TWebForm.ShareReceived(Sender: TObject);
begin
  OpenShared;
end;

{ what another app shared: the first address in its text opened, else the text and the files' names shown }
procedure TWebForm.OpenShared;
var
  S, Page: string;
  P, E, I: Integer;
begin
  S := SharedText;
  P := Pos('http://', S);
  if P = 0 then P := Pos('https://', S);
  if P > 0 then
  begin
    E := P;
    while (E <= Length(S)) and (S[E] > ' ') do Inc(E);
    WebBrowser1.Navigate(Copy(S, P, E - P));
  end
  else
  begin
    Page := '<html><head><meta name="viewport" content="width=device-width"><title>Shared with Web Demo</title>' +
      '</head><body><h3>' + HtmlText(SharedSubject) + '</h3><pre style="white-space: pre-wrap">' + HtmlText(S) +
      '</pre>';
    for I := 0 to SharedFiles.Count - 1 do
      Page := Page + '<p>File: ' + HtmlText(ExtractFileName(SharedFiles[I])) + '</p>';
    WebBrowser1.LoadHTML(Page + '</body></html>');
  end;
  ClearShared;
end;

procedure TWebForm.ButtonGoClick(Sender: TObject);
var
  URL: string;
begin
  URL := Trim(EditAddress.Text);
  if URL = '' then Exit;
  if Pos('://', URL) = 0 then URL := 'https://' + URL;
  WebBrowser1.Navigate(URL);
end;

procedure TWebForm.ButtonBackClick(Sender: TObject);
begin
  WebBrowser1.GoBack;
end;

procedure TWebForm.ButtonForwardClick(Sender: TObject);
begin
  WebBrowser1.GoForward;
end;

procedure TWebForm.ButtonReloadClick(Sender: TObject);
begin
  WebBrowser1.Refresh;
end;

procedure TWebForm.ButtonStopClick(Sender: TObject);
begin
  WebBrowser1.Stop;
end;

procedure TWebForm.WebBrowser1BeforeNavigate2(Sender: TObject; const pDisp: IDispatch; var URL, Flags,
  TargetFrameName, PostData, Headers: OleVariant; var Cancel: WordBool);
begin
  EditAddress.Text := URL;
end;

procedure TWebForm.WebBrowser1DocumentComplete(Sender: TObject; const pDisp: IDispatch; var URL: OleVariant);
begin
  { a page of its own (a shared text) has no address to show }
  if Pos('http', WebBrowser1.LocationURL) = 1 then EditAddress.Text := WebBrowser1.LocationURL;
end;

procedure TWebForm.WebBrowser1TitleChange(Sender: TObject; const Text: WideString);
begin
  StatusBar1.SimpleText := Text;
end;

procedure TWebForm.WebBrowser1ProgressChange(Sender: TObject; Progress, ProgressMax: Integer);
begin
  if (Progress < 0) or (ProgressMax <= 0) then ProgressBar1.Position := 0
  else ProgressBar1.Position := Progress * 100 div ProgressMax;
end;

procedure TWebForm.WebBrowser1CommandStateChange(Sender: TObject; Command: Integer; Enable: WordBool);
begin
  case Command of
    CSC_NAVIGATEBACK: ButtonBack.Enabled := Enable;
    CSC_NAVIGATEFORWARD: ButtonForward.Enabled := Enable;
  end;
end;

end.