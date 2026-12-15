{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit ActnList;

{ Delphi 7's action lists on Android: TActionList and its TActions - their caption, enabled and visible state, checks
  and groups passed to the controls and menu items that name them (Controls' and Menus' action links), OnExecute
  when a client is tapped, OnUpdate while the program is idle (Forms), a client's action disabled when it has no
  OnExecute (DisableIfNoHandler). Left out: shortcuts (an Android device has no menu shortcuts), the registration of
  action classes for the designer, the standard actions. }

interface

uses
  Classes, ImgList;

type
  TCustomActionList = class;

  TContainedAction = class(TBasicAction)
  private
    FCategory: string;
    FActionList: TCustomActionList;
    function GetIndex: Integer;
    procedure SetIndex(Value: Integer);
    procedure SetActionList(AActionList: TCustomActionList);
  public
    destructor Destroy; override;
    function Execute: Boolean; override;
    function Update: Boolean; override;
    property ActionList: TCustomActionList read FActionList write SetActionList;
    property Index: Integer read GetIndex write SetIndex;
    property Category: string read FCategory write FCategory;
  end;

  TContainedActionClass = class of TContainedAction;

  TActionEvent = procedure(Action: TBasicAction; var Handled: Boolean) of object;
  TActionListState = (asNormal, asSuspended, asSuspendedEnabled);

  TCustomActionList = class(TComponent)
  private
    FActions: TList;
    FImages: TCustomImageList;
    FOnChange: TNotifyEvent;
    FOnExecute: TActionEvent;
    FOnUpdate: TActionEvent;
    FState: TActionListState;
    FOnStateChange: TNotifyEvent;
    function GetAction(Index: Integer): TContainedAction;
    function GetActionCount: Integer;
    procedure SetState(const Value: TActionListState);
  protected
    procedure AddAction(Action: TContainedAction);
    procedure RemoveAction(Action: TContainedAction);
    procedure Change; virtual;
    procedure SetImages(Value: TCustomImageList); virtual;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnExecute: TActionEvent read FOnExecute write FOnExecute;
    property OnUpdate: TActionEvent read FOnUpdate write FOnUpdate;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function ExecuteAction(Action: TBasicAction): Boolean; virtual;
    function UpdateAction(Action: TBasicAction): Boolean; virtual;
    property Actions[Index: Integer]: TContainedAction read GetAction; default;
    property ActionCount: Integer read GetActionCount;
    property Images: TCustomImageList read FImages write SetImages;
    property State: TActionListState read FState write SetState;
    property OnStateChange: TNotifyEvent read FOnStateChange write FOnStateChange;
  end;

  TActionList = class(TCustomActionList)
  published
    property Images;
    property State;
    property OnChange;
    property OnExecute;
    property OnStateChange;
    property OnUpdate;
  end;

  { a list of shortcuts as their texts (an action's SecondaryShortCuts): kept, not used }
  TShortCutList = class(TStringList)
  end;

  THintEvent = procedure(var HintStr: string; var CanShow: Boolean) of object;

  TCustomAction = class(TContainedAction)
  private
    FDisableIfNoHandler: Boolean;
    FCaption: string;
    FChecked: Boolean;
    FEnabled: Boolean;
    FGroupIndex: Integer;
    FHelpType: THelpType;
    FHelpContext: THelpContext;
    FHelpKeyword: string;
    FHint: string;
    FImageIndex: TImageIndex;
    FShortCut: TShortCut;
    FVisible: Boolean;
    FOnHint: THintEvent;
    FSecondaryShortCuts: TShortCutList;
    FAutoCheck: Boolean;
    FChecking: Boolean;
    procedure SetCaption(const Value: string);
    procedure SetChecked(Value: Boolean);
    procedure SetEnabled(Value: Boolean);
    procedure SetGroupIndex(const Value: Integer);
    procedure SetHint(const Value: string);
    procedure SetImageIndex(Value: TImageIndex);
    procedure SetVisible(Value: Boolean);
    function GetSecondaryShortCuts: TShortCutList;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function DoHint(var HintStr: string): Boolean;
    function Execute: Boolean; override;
    function Update: Boolean; override;
    property AutoCheck: Boolean read FAutoCheck write FAutoCheck;
    property Caption: string read FCaption write SetCaption;
    property Checked: Boolean read FChecked write SetChecked;
    property DisableIfNoHandler: Boolean read FDisableIfNoHandler write FDisableIfNoHandler;
    property Enabled: Boolean read FEnabled write SetEnabled;
    property GroupIndex: Integer read FGroupIndex write SetGroupIndex;
    property HelpContext: THelpContext read FHelpContext write FHelpContext;
    property HelpKeyword: string read FHelpKeyword write FHelpKeyword;
    property HelpType: THelpType read FHelpType write FHelpType;
    property Hint: string read FHint write SetHint;
    property ImageIndex: TImageIndex read FImageIndex write SetImageIndex;
    property ShortCut: TShortCut read FShortCut write FShortCut;
    property SecondaryShortCuts: TShortCutList read GetSecondaryShortCuts;
    property Visible: Boolean read FVisible write SetVisible;
    property OnHint: THintEvent read FOnHint write FOnHint;
  end;

  TAction = class(TCustomAction)
  published
    property AutoCheck;
    property Caption;
    property Checked;
    property Enabled;
    property GroupIndex;
    property HelpContext;
    property HelpKeyword;
    property HelpType;
    property Hint;
    property ImageIndex;
    property ShortCut;
    property SecondaryShortCuts;
    property Visible;
    property OnExecute;
    property OnHint;
    property OnUpdate;
  end;

  { a client's link to its action: what of the action it takes; a client overrides the setters it shows }
  TActionLink = class(TBasicActionLink)
  protected
    function IsCaptionLinked: Boolean; virtual;
    function IsCheckedLinked: Boolean; virtual;
    function IsEnabledLinked: Boolean; virtual;
    function IsGroupIndexLinked: Boolean; virtual;
    function IsHelpContextLinked: Boolean; virtual;
    function IsHintLinked: Boolean; virtual;
    function IsImageIndexLinked: Boolean; virtual;
    function IsShortCutLinked: Boolean; virtual;
    function IsVisibleLinked: Boolean; virtual;
    function IsOnExecuteLinked: Boolean; virtual;
    procedure SetAutoCheck(Value: Boolean); virtual;
    procedure SetCaption(const Value: string); virtual;
    procedure SetChecked(Value: Boolean); virtual;
    procedure SetEnabled(Value: Boolean); virtual;
    procedure SetGroupIndex(Value: Integer); virtual;
    procedure SetHint(const Value: string); virtual;
    procedure SetImageIndex(Value: Integer); virtual;
    procedure SetVisible(Value: Boolean); virtual;
  end;

  TActionLinkClass = class of TActionLink;

implementation

{ ---- TContainedAction ---- }

destructor TContainedAction.Destroy;
begin
  if FActionList <> nil then FActionList.RemoveAction(Self);
  inherited Destroy;
end;

function TContainedAction.GetIndex: Integer;
begin
  if FActionList <> nil then Result := FActionList.FActions.IndexOf(Self) else Result := -1;
end;

procedure TContainedAction.SetIndex(Value: Integer);
var
  Cur: Integer;
begin
  Cur := GetIndex;
  if (Cur >= 0) and (Value >= 0) and (Value < FActionList.FActions.Count) and (Value <> Cur) then
  begin
    FActionList.FActions.Move(Cur, Value);
    FActionList.Change;
  end;
end;

procedure TContainedAction.SetActionList(AActionList: TCustomActionList);
begin
  if AActionList = FActionList then Exit;
  if FActionList <> nil then FActionList.RemoveAction(Self);
  if AActionList <> nil then AActionList.AddAction(Self);
end;

function TContainedAction.Execute: Boolean;
begin
  Result := (FActionList <> nil) and FActionList.ExecuteAction(Self) or inherited Execute;
end;

function TContainedAction.Update: Boolean;
begin
  Result := (FActionList <> nil) and FActionList.UpdateAction(Self) or inherited Update;
end;

{ ---- TCustomActionList ---- }

constructor TCustomActionList.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FActions := TList.Create;
end;

destructor TCustomActionList.Destroy;
begin
  while FActions.Count > 0 do TContainedAction(FActions.Last).Free;
  FActions.Free;
  inherited Destroy;
end;

function TCustomActionList.GetAction(Index: Integer): TContainedAction;
begin
  Result := TContainedAction(FActions[Index]);
end;

function TCustomActionList.GetActionCount: Integer;
begin
  Result := FActions.Count;
end;

procedure TCustomActionList.AddAction(Action: TContainedAction);
begin
  FActions.Add(Action);
  Action.FActionList := Self;
  Change;
end;

procedure TCustomActionList.RemoveAction(Action: TContainedAction);
begin
  if FActions.Remove(Action) >= 0 then
  begin
    Action.FActionList := nil;
    Change;
  end;
end;

procedure TCustomActionList.Change;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TCustomActionList.SetImages(Value: TCustomImageList);
begin
  FImages := Value;
end;

procedure TCustomActionList.SetState(const Value: TActionListState);
begin
  if Value = FState then Exit;
  FState := Value;
  if Assigned(FOnStateChange) then FOnStateChange(Self);
end;

{ the list's OnExecute first: Handled, the action's own is not run }
function TCustomActionList.ExecuteAction(Action: TBasicAction): Boolean;
begin
  Result := False;
  if (FState = asNormal) and Assigned(FOnExecute) then FOnExecute(Action, Result);
end;

function TCustomActionList.UpdateAction(Action: TBasicAction): Boolean;
begin
  Result := False;
  if (FState = asNormal) and Assigned(FOnUpdate) then FOnUpdate(Action, Result);
end;

{ ---- TCustomAction ---- }

constructor TCustomAction.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDisableIfNoHandler := True;
  FEnabled := True;
  FVisible := True;
  FImageIndex := -1;
end;

destructor TCustomAction.Destroy;
begin
  FSecondaryShortCuts.Free;
  inherited Destroy;
end;

function TCustomAction.GetSecondaryShortCuts: TShortCutList;
begin
  if FSecondaryShortCuts = nil then FSecondaryShortCuts := TShortCutList.Create;
  Result := FSecondaryShortCuts;
end;

procedure TCustomAction.SetCaption(const Value: string);
var
  I: Integer;
begin
  if Value = FCaption then Exit;
  for I := 0 to FClients.Count - 1 do TActionLink(FClients[I]).SetCaption(Value);
  FCaption := Value;
  Change;
end;

{ checked: the other actions of its list with its GroupIndex unchecked }
procedure TCustomAction.SetChecked(Value: Boolean);
var
  I: Integer;
  A: TContainedAction;
begin
  if FChecking or (Value = FChecked) then Exit;
  FChecking := True;
  try
    for I := 0 to FClients.Count - 1 do TActionLink(FClients[I]).SetChecked(Value);
    FChecked := Value;
    if Value and (FGroupIndex > 0) and (ActionList <> nil) then
      for I := 0 to ActionList.ActionCount - 1 do
      begin
        A := ActionList.Actions[I];
        if (A <> Self) and (A is TCustomAction) and (TCustomAction(A).FGroupIndex = FGroupIndex) then
          TCustomAction(A).Checked := False;
      end;
    Change;
  finally
    FChecking := False;
  end;
end;

procedure TCustomAction.SetEnabled(Value: Boolean);
var
  I: Integer;
begin
  if Value = FEnabled then Exit;
  for I := 0 to FClients.Count - 1 do TActionLink(FClients[I]).SetEnabled(Value);
  FEnabled := Value;
  Change;
end;

procedure TCustomAction.SetGroupIndex(const Value: Integer);
var
  I: Integer;
begin
  if Value = FGroupIndex then Exit;
  FGroupIndex := Value;
  for I := 0 to FClients.Count - 1 do TActionLink(FClients[I]).SetGroupIndex(Value);
  Change;
end;

procedure TCustomAction.SetHint(const Value: string);
var
  I: Integer;
begin
  if Value = FHint then Exit;
  for I := 0 to FClients.Count - 1 do TActionLink(FClients[I]).SetHint(Value);
  FHint := Value;
  Change;
end;

procedure TCustomAction.SetImageIndex(Value: TImageIndex);
var
  I: Integer;
begin
  if Value = FImageIndex then Exit;
  for I := 0 to FClients.Count - 1 do TActionLink(FClients[I]).SetImageIndex(Value);
  FImageIndex := Value;
  Change;
end;

procedure TCustomAction.SetVisible(Value: Boolean);
var
  I: Integer;
begin
  if Value = FVisible then Exit;
  for I := 0 to FClients.Count - 1 do TActionLink(FClients[I]).SetVisible(Value);
  FVisible := Value;
  Change;
end;

function TCustomAction.DoHint(var HintStr: string): Boolean;
begin
  Result := True;
  if Assigned(FOnHint) then FOnHint(HintStr, Result);
end;

{ as Delphi 7's: brought up to date, checked or unchecked with AutoCheck, then run while enabled }
function TCustomAction.Execute: Boolean;
begin
  Result := False;
  if (ActionList <> nil) and (ActionList.State <> asNormal) then Exit;
  Update;
  if FAutoCheck and (not FChecked or (FGroupIndex = 0)) then Checked := not FChecked;
  Result := FEnabled and inherited Execute;
end;

{ the list's or its own OnUpdate; with neither, an action with DisableIfNoHandler is enabled when it has an OnExecute
  - Delphi 7's application does it when no form handles the update }
function TCustomAction.Update: Boolean;
begin
  if (ActionList <> nil) and (ActionList.State = asSuspendedEnabled) then
  begin
    Enabled := True;
    Result := True;
    Exit;
  end;
  if (ActionList <> nil) and (ActionList.State = asSuspended) then
  begin
    Result := False;
    Exit;
  end;
  Result := inherited Update;
  if not Result and FEnabled and FDisableIfNoHandler then Enabled := Assigned(OnExecute);
end;

{ ---- TActionLink ---- }

function TActionLink.IsCaptionLinked: Boolean;
begin
  Result := FAction is TCustomAction;
end;

function TActionLink.IsCheckedLinked: Boolean;
begin
  Result := FAction is TCustomAction;
end;

function TActionLink.IsEnabledLinked: Boolean;
begin
  Result := FAction is TCustomAction;
end;

function TActionLink.IsGroupIndexLinked: Boolean;
begin
  Result := FAction is TCustomAction;
end;

function TActionLink.IsHelpContextLinked: Boolean;
begin
  Result := FAction is TCustomAction;
end;

function TActionLink.IsHintLinked: Boolean;
begin
  Result := FAction is TCustomAction;
end;

function TActionLink.IsImageIndexLinked: Boolean;
begin
  Result := FAction is TCustomAction;
end;

function TActionLink.IsShortCutLinked: Boolean;
begin
  Result := FAction is TCustomAction;
end;

function TActionLink.IsVisibleLinked: Boolean;
begin
  Result := FAction is TCustomAction;
end;

function TActionLink.IsOnExecuteLinked: Boolean;
begin
  Result := True;
end;

procedure TActionLink.SetAutoCheck(Value: Boolean);
begin
end;

procedure TActionLink.SetCaption(const Value: string);
begin
end;

procedure TActionLink.SetChecked(Value: Boolean);
begin
end;

procedure TActionLink.SetEnabled(Value: Boolean);
begin
end;

procedure TActionLink.SetGroupIndex(Value: Integer);
begin
end;

procedure TActionLink.SetHint(const Value: string);
begin
end;

procedure TActionLink.SetImageIndex(Value: Integer);
begin
end;

procedure TActionLink.SetVisible(Value: Boolean);
begin
end;

end.
