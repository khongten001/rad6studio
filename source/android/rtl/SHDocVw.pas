{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit SHDocVw;

{ D6 Studio - Delphi 7's TWebBrowser on Android's WebView: Navigate and the history (GoBack, GoForward, Refresh, Stop),
  LocationURL, LocationName and Busy, and the events a Delphi 7 program has - OnBeforeNavigate2 (Cancel keeps the page),
  OnNavigateComplete2 and OnDocumentComplete, OnTitleChange, OnProgressChange, OnCommandStateChange (Back and Forward
  possible). Pages run JavaScript and keep their storage, as Internet Explorer's control does; the user zooms them with
  two fingers. A program with a web browser may go on the network (INTERNET). }

{$PERMISSION 'android.permission.INTERNET'}

interface

uses
  SysUtils, Classes, Variants, Graphics, Controls, OleCtrls, AndroidApi;

const
  { OnCommandStateChange's commands }
  CSC_UPDATECOMMANDS = -1;
  CSC_NAVIGATEFORWARD = 1;
  CSC_NAVIGATEBACK = 2;

type
  TWebBrowserBeforeNavigate2 = procedure(Sender: TObject; const pDisp: IDispatch; var URL, Flags, TargetFrameName,
    PostData, Headers: OleVariant; var Cancel: WordBool) of object;
  TWebBrowserNavigateComplete2 = procedure(Sender: TObject; const pDisp: IDispatch; var URL: OleVariant) of object;
  TWebBrowserDocumentComplete = procedure(Sender: TObject; const pDisp: IDispatch; var URL: OleVariant) of object;
  TWebBrowserTitleChange = procedure(Sender: TObject; const Text: WideString) of object;
  TWebBrowserStatusTextChange = procedure(Sender: TObject; const Text: WideString) of object;
  TWebBrowserProgressChange = procedure(Sender: TObject; Progress, ProgressMax: Integer) of object;
  TWebBrowserCommandStateChange = procedure(Sender: TObject; Command: Integer; Enable: WordBool) of object;

  {$JAVA 'android/webkit/WebSettings'}
  JWebSettings = class(JObject)
  public
    procedure setJavaScriptEnabled(Flag: Boolean);
    procedure setDomStorageEnabled(Flag: Boolean);
    procedure setBuiltInZoomControls(Flag: Boolean);
    procedure setDisplayZoomControls(Flag: Boolean);
    procedure setLoadWithOverviewMode(Flag: Boolean);
    procedure setUseWideViewPort(Flag: Boolean);
  end;

  {$JAVA 'android/webkit/WebResourceRequest'}
  JWebResourceRequest = interface
    function getUrl: JUri;
    function isForMainFrame: Boolean;
  end;

  {$JAVA 'android/webkit/WebView'}
  JWebView = class;

  {$JAVA 'android/webkit/WebViewClient'}
  JWebViewClient = class(JObject)
  public
    constructor Create;
    function shouldOverrideUrlLoading(View: JWebView; Request: JWebResourceRequest): Boolean;
    procedure onPageStarted(View: JWebView; Url: string; Favicon: JBitmap);
    procedure onPageFinished(View: JWebView; Url: string);
  end;

  {$JAVA 'android/webkit/WebChromeClient'}
  JWebChromeClient = class(JObject)
  public
    constructor Create;
    procedure onProgressChanged(View: JWebView; NewProgress: Integer);
    procedure onReceivedTitle(View: JWebView; Title: string);
  end;

  {$JAVA 'android/webkit/WebView'}
  JWebView = class(JView)
  public
    constructor Create(Ctx: JContext);
    function getSettings: JWebSettings;
    procedure setWebViewClient(Client: JWebViewClient);
    procedure setWebChromeClient(Client: JWebChromeClient);
    procedure loadUrl(Url: string);
    procedure loadDataWithBaseURL(BaseUrl, Data, MimeType, Encoding, HistoryUrl: string);
    procedure reload;
    procedure stopLoading;
    procedure goBack;
    procedure goForward;
    function canGoBack: Boolean;
    function canGoForward: Boolean;
    function getUrl: string;
    function getTitle: string;
  end;

  TWebBrowser = class;

  { the page's navigation, to its browser }
  TWebClient = class(JWebViewClient)
  public
    Browser: TWebBrowser;
    function shouldOverrideUrlLoading(View: JWebView; Request: JWebResourceRequest): Boolean; override;
    procedure onPageStarted(View: JWebView; Url: string; Favicon: JBitmap); override;
    procedure onPageFinished(View: JWebView; Url: string); override;
  end;

  { the page's progress and title, to its browser }
  TChromeClient = class(JWebChromeClient)
  public
    Browser: TWebBrowser;
    procedure onProgressChanged(View: JWebView; NewProgress: Integer); override;
    procedure onReceivedTitle(View: JWebView; Title: string); override;
  end;

  TWebBrowser = class(TOleControl)
  private
    FWeb: JWebView;
    FClient: TWebClient;
    FChrome: TChromeClient;
    FPending: string;              // the address asked for before the view was made
    FBusy: Boolean;
    FSilent, FOffline, FRegisterAsBrowser, FRegisterAsDropTarget: Boolean;
    FOnBeforeNavigate2: TWebBrowserBeforeNavigate2;
    FOnNavigateComplete2: TWebBrowserNavigateComplete2;
    FOnDocumentComplete: TWebBrowserDocumentComplete;
    FOnTitleChange: TWebBrowserTitleChange;
    FOnStatusTextChange: TWebBrowserStatusTextChange;
    FOnProgressChange: TWebBrowserProgressChange;
    FOnCommandStateChange: TWebBrowserCommandStateChange;
    FOnDownloadBegin, FOnDownloadComplete: TNotifyEvent;
    function GetLocationURL: WideString;
    function GetLocationName: WideString;
    { Back and Forward told to OnCommandStateChange }
    procedure CommandStates;
  protected
    function CreateView(Ctx: JContext): JView; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Navigate(const URL: WideString); overload;
    procedure Navigate(const URL: WideString; var Flags, TargetFrameName, PostData, Headers: OleVariant); overload;
    { HTML shown as the page, BaseURL its address for its relative links ('' none) - beyond Delphi 7, whose programs
      write the document through its IPersistStreamInit }
    procedure LoadHTML(const HTML: string; const BaseURL: string = '');
    procedure GoBack;
    procedure GoForward;
    procedure GoHome;
    procedure GoSearch;
    { the page loaded again (the control's look: TControl's Refresh) }
    procedure Refresh; reintroduce;
    procedure Stop;
    { the page, when a page is shown ('' none) }
    property LocationURL: WideString read GetLocationURL;
    property LocationName: WideString read GetLocationName;
    { a page is loading }
    property Busy: Boolean read FBusy;
    property Silent: Boolean read FSilent write FSilent;
    property Offline: Boolean read FOffline write FOffline;
    property RegisterAsBrowser: Boolean read FRegisterAsBrowser write FRegisterAsBrowser;
    property RegisterAsDropTarget: Boolean read FRegisterAsDropTarget write FRegisterAsDropTarget;
    property OnBeforeNavigate2: TWebBrowserBeforeNavigate2 read FOnBeforeNavigate2 write FOnBeforeNavigate2;
    property OnNavigateComplete2: TWebBrowserNavigateComplete2 read FOnNavigateComplete2 write FOnNavigateComplete2;
    property OnDocumentComplete: TWebBrowserDocumentComplete read FOnDocumentComplete write FOnDocumentComplete;
    property OnTitleChange: TWebBrowserTitleChange read FOnTitleChange write FOnTitleChange;
    property OnStatusTextChange: TWebBrowserStatusTextChange read FOnStatusTextChange write FOnStatusTextChange;
    property OnProgressChange: TWebBrowserProgressChange read FOnProgressChange write FOnProgressChange;
    property OnCommandStateChange: TWebBrowserCommandStateChange read FOnCommandStateChange
      write FOnCommandStateChange;
    property OnDownloadBegin: TNotifyEvent read FOnDownloadBegin write FOnDownloadBegin;
    property OnDownloadComplete: TNotifyEvent read FOnDownloadComplete write FOnDownloadComplete;
  end;

implementation

const
  HomePage = 'https://www.google.com/';

{ ---- TWebClient ---- }

{ a link followed in the page: OnBeforeNavigate2, which may keep the page (Cancel) }
function TWebClient.shouldOverrideUrlLoading(View: JWebView; Request: JWebResourceRequest): Boolean;
var
  URL, Flags, Frame, PostData, Headers: OleVariant;
  Cancel: WordBool;
begin
  Result := False;
  if not Request.isForMainFrame or not Assigned(Browser.FOnBeforeNavigate2) then Exit;
  URL := Request.getUrl.toString;
  Flags := 0;
  Frame := '';
  PostData := Unassigned;
  Headers := '';
  Cancel := False;
  Browser.FOnBeforeNavigate2(Browser, nil, URL, Flags, Frame, PostData, Headers, Cancel);
  Result := Cancel;
end;

procedure TWebClient.onPageStarted(View: JWebView; Url: string; Favicon: JBitmap);
begin
  inherited onPageStarted(View, Url, Favicon);
  Browser.FBusy := True;
  if Assigned(Browser.FOnDownloadBegin) then Browser.FOnDownloadBegin(Browser);
  Browser.CommandStates;
end;

procedure TWebClient.onPageFinished(View: JWebView; Url: string);
var
  V: OleVariant;
begin
  inherited onPageFinished(View, Url);
  Browser.FBusy := False;
  V := Url;
  if Assigned(Browser.FOnDownloadComplete) then Browser.FOnDownloadComplete(Browser);
  if Assigned(Browser.FOnNavigateComplete2) then Browser.FOnNavigateComplete2(Browser, nil, V);
  Browser.CommandStates;
  if Assigned(Browser.FOnDocumentComplete) then Browser.FOnDocumentComplete(Browser, nil, V);
end;

{ ---- TChromeClient ---- }

procedure TChromeClient.onProgressChanged(View: JWebView; NewProgress: Integer);
begin
  inherited onProgressChanged(View, NewProgress);
  if Assigned(Browser.FOnProgressChange) then
    if NewProgress >= 100 then Browser.FOnProgressChange(Browser, -1, 100)
    else Browser.FOnProgressChange(Browser, NewProgress, 100);
end;

procedure TChromeClient.onReceivedTitle(View: JWebView; Title: string);
begin
  inherited onReceivedTitle(View, Title);
  if Assigned(Browser.FOnTitleChange) then Browser.FOnTitleChange(Browser, Title);
end;

{ ---- TWebBrowser ---- }

constructor TWebBrowser.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 300;
  Height := 150;
  FRegisterAsBrowser := False;
  FRegisterAsDropTarget := True;
end;

function TWebBrowser.CreateView(Ctx: JContext): JView;
var
  S: JWebSettings;
begin
  FWeb := JWebView.Create(Ctx);
  S := FWeb.getSettings;
  S.setJavaScriptEnabled(True);
  S.setDomStorageEnabled(True);
  S.setBuiltInZoomControls(True);
  S.setDisplayZoomControls(False);
  S.setLoadWithOverviewMode(True);
  S.setUseWideViewPort(True);
  FClient := TWebClient.Create;
  FClient.Browser := Self;
  FWeb.setWebViewClient(FClient);
  FChrome := TChromeClient.Create;
  FChrome.Browser := Self;
  FWeb.setWebChromeClient(FChrome);
  if FPending <> '' then FWeb.loadUrl(FPending);
  FPending := '';
  Result := FWeb;
end;

procedure TWebBrowser.CommandStates;
begin
  if not Assigned(FOnCommandStateChange) or (FWeb = nil) then Exit;
  FOnCommandStateChange(Self, CSC_NAVIGATEBACK, FWeb.canGoBack);
  FOnCommandStateChange(Self, CSC_NAVIGATEFORWARD, FWeb.canGoForward);
end;

procedure TWebBrowser.Navigate(const URL: WideString);
begin
  if FWeb = nil then FPending := URL else FWeb.loadUrl(URL);
end;

procedure TWebBrowser.Navigate(const URL: WideString; var Flags, TargetFrameName, PostData, Headers: OleVariant);
begin
  Navigate(URL);
end;

procedure TWebBrowser.LoadHTML(const HTML: string; const BaseURL: string);
begin
  if FWeb = nil then Exit;
  if BaseURL = '' then FWeb.loadDataWithBaseURL('about:blank', HTML, 'text/html', 'utf-8', '')
  else FWeb.loadDataWithBaseURL(BaseURL, HTML, 'text/html', 'utf-8', '');
end;

procedure TWebBrowser.GoBack;
begin
  if (FWeb <> nil) and FWeb.canGoBack then FWeb.goBack;
end;

procedure TWebBrowser.GoForward;
begin
  if (FWeb <> nil) and FWeb.canGoForward then FWeb.goForward;
end;

procedure TWebBrowser.GoHome;
begin
  Navigate(HomePage);
end;

procedure TWebBrowser.GoSearch;
begin
  Navigate(HomePage);
end;

procedure TWebBrowser.Refresh;
begin
  if FWeb <> nil then FWeb.reload;
end;

procedure TWebBrowser.Stop;
begin
  if FWeb <> nil then FWeb.stopLoading;
end;

function TWebBrowser.GetLocationURL: WideString;
begin
  Result := '';
  if FWeb <> nil then Result := FWeb.getUrl;
end;

function TWebBrowser.GetLocationName: WideString;
begin
  Result := '';
  if FWeb <> nil then Result := FWeb.getTitle;
end;

end.
