{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit Forms;

{ D6 Studio's Forms for Android programs: a form is a view the Activity shows, the designed form scaled as one picture
  - the form and its controls, their fonts, frames and marks - so that its designed width is always the window's,
  larger or smaller than the design; its client area at least as tall as the window (Align and Anchors use the spare
  height), a taller form scrolling; laid out and scaled again whenever Android sizes the window (a turn, a fold). Its components come from its .dfm: the compiler gives the form's
  class a _DfmLoad method that makes them, which the constructor calls; then OnCreate. Application.CreateForm makes a
  form and shows the first one. }

interface

uses
  Classes, Graphics, Controls, AndroidApi;

type
  TCloseAction = (caNone, caHide, caFree, caMinimize);
  TCustomForm = class;

  { the window's size, to its form }
  TFormLayout = class(TObject, JOnGlobalLayoutListener)
  public
    Form: TCustomForm;
    procedure onGlobalLayout;
  end;

  TCustomForm = class(TWinControl)
  private
    FClientWidth, FClientHeight: Integer;
    FScale: Double;
    FOnCreate, FOnShow, FOnDestroy: TNotifyEvent;
    FRoot: JScrollView;
    FSideways: JHorizontalScrollView; // inside FRoot: a form wider than the window scrolls sideways
    FLayout: TFormLayout;
    FRootW, FRootH: Integer;        // the window's size the form was last laid out for
    FWidthNow, FHeightNow: Integer; // the client area's size there
    procedure SetClientWidth(Value: Integer);
    procedure SetClientHeight(Value: Integer);
    procedure Measure;
    procedure WindowSized;
    { the client area's size of the .dfm: ClientWidth / ClientHeight, else Width / Height }
    function DesignWidth: Integer;
    function DesignHeight: Integer;
    { the scale that makes the designed width W screen pixels, larger or smaller than the design }
    function FitScale(W: Integer): Double;
  protected
    function ClientW: Integer; override;
    function ClientH: Integer; override;
    procedure SetCaption(const Value: string); override;
    procedure UpdateView; override;
    { the components of the form's .dfm made (the compiler writes it for each form) }
    procedure _DfmLoad; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    function Scale: Double; override;
    procedure Show;
    procedure Close;
    property ClientWidth: Integer read FClientWidth write SetClientWidth;
    property ClientHeight: Integer read FClientHeight write SetClientHeight;
    property OnCreate: TNotifyEvent read FOnCreate write FOnCreate;
    property OnShow: TNotifyEvent read FOnShow write FOnShow;
    property OnDestroy: TNotifyEvent read FOnDestroy write FOnDestroy;
  end;

  TForm = class(TCustomForm)
  end;

  TFormClass = class of TForm;

  TApplication = class(TComponent)
  private
    FMainForm: TCustomForm;
    FTitle: string;
  public
    procedure Initialize;
    procedure CreateForm(InstanceClass: TComponentClass; var Reference);
    procedure Run;
    procedure Terminate;
    procedure ProcessMessages;
    property MainForm: TCustomForm read FMainForm;
    property Title: string read FTitle write FTitle;
  end;

var
  Application: TApplication;

implementation

constructor TCustomForm.Create(AOwner: TComponent);
var
  Ctx: JContext;
begin
  inherited Create(AOwner);
  FScale := 1;
  Ctx := AndroidActivity;
  SetView(JFrameLayout.Create(Ctx));
  FRoot := JScrollView.Create(Ctx);
  FRoot.setFitsSystemWindows(True);
  FSideways := JHorizontalScrollView.Create(Ctx);
  FRoot.addView(FSideways);
  FSideways.addView(View);
  Color := clBtnFace;
  _DfmLoad;
  KeepAnchors;
  Measure;
  FLayout := TFormLayout.Create;
  FLayout.Form := Self;
  FRoot.getViewTreeObserver.addOnGlobalLayoutListener(FLayout);
  if Assigned(FOnCreate) then FOnCreate(Self);
end;

procedure TCustomForm._DfmLoad;
begin
end;

function TCustomForm.ClientW: Integer;
begin
  if FWidthNow > 0 then Result := FWidthNow else Result := DesignWidth;
end;

function TCustomForm.ClientH: Integer;
begin
  if FHeightNow > 0 then Result := FHeightNow else Result := DesignHeight;
end;

procedure TFormLayout.onGlobalLayout;
begin
  Form.WindowSized;
end;

{ the window has its size: the form scaled to its width (FitScale), its client area as tall as the window at least - a
  taller one scrolls -, the controls laid out and shown again in the scale }
procedure TCustomForm.WindowSized;
var
  W, H: Integer;
begin
  { inside the padding of the system's bars (fitsSystemWindows) }
  W := FRoot.getWidth - FRoot.getPaddingLeft - FRoot.getPaddingRight;
  H := FRoot.getHeight - FRoot.getPaddingTop - FRoot.getPaddingBottom;
  if (W <= 0) or (H <= 0) or ((W = FRootW) and (H = FRootH)) then Exit;
  FRootW := W;
  FRootH := H;
  FScale := FitScale(W);
  FWidthNow := DesignWidth;
  FHeightNow := Trunc(H / FScale);
  if FHeightNow < DesignHeight then FHeightNow := DesignHeight;
  View.setLayoutParams(JFrameLayoutParams.Create(W, Round(FHeightNow * FScale)));
  Realign;
  Refresh;
end;

function TCustomForm.FitScale(W: Integer): Double;
begin
  Result := W / DesignWidth;
  if Result <= 0 then Result := 1;
end;

function TCustomForm.Scale: Double;
begin
  Result := FScale;
end;

{ the scale until the window has its size (WindowSized): the designed width as the screen's; the form's view as large
  as its client area }
procedure TCustomForm.Measure;
var
  M: JDisplayMetrics;
begin
  M := AndroidActivity.getResources.getDisplayMetrics;
  FScale := FitScale(M.widthPixels);
  View.setLayoutParams(JFrameLayoutParams.Create(Round(DesignWidth * FScale), Round(DesignHeight * FScale)));
end;

function TCustomForm.DesignWidth: Integer;
begin
  if FClientWidth > 0 then Result := FClientWidth else Result := Width;
end;

function TCustomForm.DesignHeight: Integer;
begin
  if FClientHeight > 0 then Result := FClientHeight else Result := Height;
end;

procedure TCustomForm.SetClientWidth(Value: Integer);
begin
  FClientWidth := Value;
  Measure;
end;

procedure TCustomForm.SetClientHeight(Value: Integer);
begin
  FClientHeight := Value;
  Measure;
end;

procedure TCustomForm.SetCaption(const Value: string);
begin
  inherited SetCaption(Value);
  if (Application <> nil) and (Application.MainForm = Self) then AndroidActivity.setTitle(Value);
end;

procedure TCustomForm.UpdateView;
begin
  inherited UpdateView;
  if View <> nil then View.setBackgroundColor(ColorToArgb(Color));
end;

procedure TCustomForm.Show;
begin
  AndroidActivity.setContentView(FRoot);
  AndroidActivity.setTitle(Caption);
  _SetHasContent;
  if Assigned(FOnShow) then FOnShow(Self);
end;

procedure TCustomForm.Close;
begin
  if Application.MainForm = Self then AndroidActivity.finish;
end;

procedure TApplication.Initialize;
begin
end;

procedure TApplication.CreateForm(InstanceClass: TComponentClass; var Reference);
var
  Inst: TComponent;
begin
  Inst := TComponent(JClass(InstanceClass).newInstance);
  TComponent(Reference) := Inst;
  Inst.Create(Self);
  if (FMainForm = nil) and (Inst is TCustomForm) then
  begin
    FMainForm := TCustomForm(Inst);
    FMainForm.Show;
  end;
end;

procedure TApplication.Run;
begin
end;

procedure TApplication.Terminate;
begin
  AndroidActivity.finish;
end;

procedure TApplication.ProcessMessages;
begin
end;

initialization
  Application := TApplication.Create(nil);
end.
