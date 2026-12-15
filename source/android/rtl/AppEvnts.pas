{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit AppEvnts;

{ D6 Studio's AppEvnts for Android programs: TApplicationEvents, as Delphi 7's - the application's events for a form or
  data module to drop, as many as it likes. The first one made takes Application's events and passes each to every one,
  the last made (or Activate'd) first, until one calls CancelDispatch. OnException without a handler of any is
  Application's ShowException. }

interface

uses
  SysUtils, Classes, Forms;

type
  TCustomApplicationEvents = class(TComponent)
  private
    FOnActivate, FOnDeactivate, FOnMinimize, FOnRestore: TNotifyEvent;
    FOnException: TExceptionEvent;
    FOnSettingChange: TSettingChangeEvent;
    FOnIdle: TIdleEvent;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { this one's events first from now on }
    procedure Activate;
    { the event being passed reaches no other one }
    procedure CancelDispatch;
    property OnActivate: TNotifyEvent read FOnActivate write FOnActivate;
    property OnDeactivate: TNotifyEvent read FOnDeactivate write FOnDeactivate;
    property OnException: TExceptionEvent read FOnException write FOnException;
    property OnMinimize: TNotifyEvent read FOnMinimize write FOnMinimize;
    property OnRestore: TNotifyEvent read FOnRestore write FOnRestore;
    property OnSettingChange: TSettingChangeEvent read FOnSettingChange write FOnSettingChange;
    property OnIdle: TIdleEvent read FOnIdle write FOnIdle;
  end;

  TApplicationEvents = class(TCustomApplicationEvents)
  end;

implementation

type
  { Application's events, passed to every TApplicationEvents }
  TMultiCaster = class(TComponent)
  private
    FList: TList;
    FCancel: Boolean;
    function Item(I: Integer): TCustomApplicationEvents;
  public
    constructor Create(AOwner: TComponent); override;
    procedure DoActivate(Sender: TObject);
    procedure DoDeactivate(Sender: TObject);
    procedure DoMinimize(Sender: TObject);
    procedure DoRestore(Sender: TObject);
    procedure DoException(Sender: TObject; E: Exception);
    procedure DoSettingChange(Sender: TObject; Flag: Integer; const Section: string; var Result: Longint);
    procedure DoIdle(Sender: TObject; var Done: Boolean);
  end;

var
  MultiCaster: TMultiCaster;

constructor TMultiCaster.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FList := TList.Create;
  Application.OnActivate := DoActivate;
  Application.OnDeactivate := DoDeactivate;
  Application.OnMinimize := DoMinimize;
  Application.OnRestore := DoRestore;
  Application.OnException := DoException;
  Application.OnSettingChange := DoSettingChange;
  Application.OnIdle := DoIdle;
end;

function TMultiCaster.Item(I: Integer): TCustomApplicationEvents;
begin
  Result := TCustomApplicationEvents(FList[I]);
end;

procedure TMultiCaster.DoIdle(Sender: TObject; var Done: Boolean);
var
  I: Integer;
begin
  FCancel := False;
  for I := FList.Count - 1 downto 0 do
  begin
    if Assigned(Item(I).FOnIdle) then Item(I).FOnIdle(Sender, Done);
    if FCancel then Break;
  end;
end;

procedure TMultiCaster.DoActivate(Sender: TObject);
var
  I: Integer;
begin
  FCancel := False;
  for I := FList.Count - 1 downto 0 do
  begin
    if Assigned(Item(I).FOnActivate) then Item(I).FOnActivate(Sender);
    if FCancel then Break;
  end;
end;

procedure TMultiCaster.DoDeactivate(Sender: TObject);
var
  I: Integer;
begin
  FCancel := False;
  for I := FList.Count - 1 downto 0 do
  begin
    if Assigned(Item(I).FOnDeactivate) then Item(I).FOnDeactivate(Sender);
    if FCancel then Break;
  end;
end;

procedure TMultiCaster.DoMinimize(Sender: TObject);
var
  I: Integer;
begin
  FCancel := False;
  for I := FList.Count - 1 downto 0 do
  begin
    if Assigned(Item(I).FOnMinimize) then Item(I).FOnMinimize(Sender);
    if FCancel then Break;
  end;
end;

procedure TMultiCaster.DoRestore(Sender: TObject);
var
  I: Integer;
begin
  FCancel := False;
  for I := FList.Count - 1 downto 0 do
  begin
    if Assigned(Item(I).FOnRestore) then Item(I).FOnRestore(Sender);
    if FCancel then Break;
  end;
end;

procedure TMultiCaster.DoException(Sender: TObject; E: Exception);
var
  I: Integer;
  Handled: Boolean;
begin
  FCancel := False;
  Handled := False;
  for I := FList.Count - 1 downto 0 do
  begin
    if Assigned(Item(I).FOnException) then
    begin
      Item(I).FOnException(Sender, E);
      Handled := True;
    end;
    if FCancel then Break;
  end;
  if not Handled then Application.ShowException(E);
end;

procedure TMultiCaster.DoSettingChange(Sender: TObject; Flag: Integer; const Section: string; var Result: Longint);
var
  I: Integer;
begin
  FCancel := False;
  for I := FList.Count - 1 downto 0 do
  begin
    if Assigned(Item(I).FOnSettingChange) then Item(I).FOnSettingChange(Sender, Flag, Section, Result);
    if FCancel then Break;
  end;
end;

constructor TCustomApplicationEvents.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  if MultiCaster = nil then MultiCaster := TMultiCaster.Create(nil);
  MultiCaster.FList.Add(Self);
end;

destructor TCustomApplicationEvents.Destroy;
begin
  if MultiCaster <> nil then MultiCaster.FList.Remove(Self);
  inherited Destroy;
end;

procedure TCustomApplicationEvents.Activate;
begin
  MultiCaster.FList.Remove(Self);
  MultiCaster.FList.Add(Self);
end;

procedure TCustomApplicationEvents.CancelDispatch;
begin
  MultiCaster.FCancel := True;
end;

end.
