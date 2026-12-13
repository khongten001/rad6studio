{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit Menus;

{ D6 Studio's Menus for Android programs: TMainMenu is the Activity's options menu (the action bar's overflow; an item
  with items is a submenu, the levels below it shown in that submenu), TPopupMenu Android's popup menu, shown by a
  long press on a control whose PopupMenu it is or by Popup. A caption '-' is a separator, which Android's menus do not
  draw. }

interface

uses
  Classes, AndroidApi;

type
  TMenuItem = class(TComponent)
  private
    FCaption: string;
    FChecked, FEnabled, FVisible, FAutoCheck, FRadioItem: Boolean;
    FGroupIndex: Byte;
    FShortCut: Integer;
    FHint: string;
    FId: Integer;
    FItems: TList;                 // its items (nil: none yet)
    FParent: TMenuItem;
    FOnClick: TNotifyEvent;
    function GetItem(Index: Integer): TMenuItem;
    function GetCount: Integer;
    procedure SetParent(Value: TMenuItem);
    procedure SetCaption(const Value: string);
    procedure SetChecked(Value: Boolean);
    procedure SetEnabled(Value: Boolean);
    procedure SetVisible(Value: Boolean);
    procedure Changed;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Add(Item: TMenuItem);
    procedure Insert(Index: Integer; Item: TMenuItem);
    procedure Delete(Index: Integer);
    procedure Remove(Item: TMenuItem);
    procedure Clear;
    function IndexOf(Item: TMenuItem): Integer;
    { the item of an Android menu item's id, this one or one below it }
    function FindById(Id: Integer): TMenuItem;
    { the command of an Android menu item's id clicked; False: none of these items' }
    function ClickById(Id: Integer): Boolean;
    { its visible items into an Android menu (a JMenu or JSubMenu) }
    procedure FillMenu(Menu: JObject; Sub: Boolean);
    procedure Click; virtual;
    property Items[Index: Integer]: TMenuItem read GetItem; default;
    property Count: Integer read GetCount;
    property Parent: TMenuItem read FParent write SetParent;
    property Caption: string read FCaption write SetCaption;
    property Checked: Boolean read FChecked write SetChecked;
    property Enabled: Boolean read FEnabled write SetEnabled;
    property Visible: Boolean read FVisible write SetVisible;
    property AutoCheck: Boolean read FAutoCheck write FAutoCheck;
    property RadioItem: Boolean read FRadioItem write FRadioItem;
    property GroupIndex: Byte read FGroupIndex write FGroupIndex;
    property ShortCut: Integer read FShortCut write FShortCut;
    property Hint: string read FHint write FHint;
    property OnClick: TNotifyEvent read FOnClick write FOnClick;
  end;

  TMenu = class(TComponent)
  private
    FItems: TMenuItem;
  public
    constructor Create(AOwner: TComponent); override;
    property Items: TMenuItem read FItems;
  end;

  { the options menu's items and choices, for System's hooks }
  TMainMenuHook = class(TOptionsMenuHook)
  public
    Menu: TMenu;
    function Prepare(AMenu: JObject): Boolean; override;
    function Chosen(Item: JObject): Boolean; override;
  end;

  TMainMenu = class(TMenu)
  private
    FHook: TMainMenuHook;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TPopupMenu = class(TMenu, JOnMenuItemClickListener)
  private
    FPopupComponent: TComponent;
    FAutoPopup: Boolean;
    FOnPopup: TNotifyEvent;
  public
    constructor Create(AOwner: TComponent); override;
    { shown at Anchor, a control's view }
    procedure PopupAt(Anchor: JView);
    { shown at the Activity's content: Android places a popup menu at a view, not at a point }
    procedure Popup(X, Y: Integer);
    function onMenuItemClick(Item: JMenuItem): Boolean;
    property PopupComponent: TComponent read FPopupComponent write FPopupComponent;
    property AutoPopup: Boolean read FAutoPopup write FAutoPopup;
    property OnPopup: TNotifyEvent read FOnPopup write FOnPopup;
  end;

{ '&File' as 'File', '&&' as '&' }
function StripHotkey(const Text: string): string;

implementation

const
  ContentId = $01020002;           // android.R.id.content

var
  NextId: Integer;

function StripHotkey(const Text: string): string;
var
  I: Integer;
begin
  Result := '';
  I := 1;
  while I <= Length(Text) do
  begin
    if Text[I] = '&' then Inc(I);
    if I <= Length(Text) then Result := Result + Text[I];
    Inc(I);
  end;
end;

{ the options menu made again when an item of a main menu changes }
procedure MenuChanged;
begin
  if (OptionsMenuHook <> nil) and (_Activity <> nil) then AndroidActivity.invalidateOptionsMenu;
end;

constructor TMenuItem.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FEnabled := True;
  FVisible := True;
  Inc(NextId);
  FId := NextId;
end;

function TMenuItem.GetItem(Index: Integer): TMenuItem;
begin
  Result := TMenuItem(FItems[Index]);
end;

function TMenuItem.GetCount: Integer;
begin
  if FItems = nil then Result := 0 else Result := FItems.Count;
end;

{ a form's items are given their parent item as Delphi's form reader adds them }
procedure TMenuItem.SetParent(Value: TMenuItem);
begin
  if FParent = Value then Exit;
  if FParent <> nil then FParent.Remove(Self);
  if Value <> nil then Value.Add(Self);
end;

procedure TMenuItem.Insert(Index: Integer; Item: TMenuItem);
begin
  if Item.FParent <> nil then Item.FParent.Remove(Item);
  if FItems = nil then FItems := TList.Create;
  FItems.Insert(Index, Item);
  Item.FParent := Self;
  Changed;
end;

procedure TMenuItem.Add(Item: TMenuItem);
begin
  Insert(Count, Item);
end;

procedure TMenuItem.Delete(Index: Integer);
begin
  Items[Index].FParent := nil;
  FItems.Delete(Index);
  Changed;
end;

procedure TMenuItem.Remove(Item: TMenuItem);
var
  I: Integer;
begin
  I := IndexOf(Item);
  if I >= 0 then Delete(I);
end;

procedure TMenuItem.Clear;
begin
  while Count > 0 do Delete(Count - 1);
end;

function TMenuItem.IndexOf(Item: TMenuItem): Integer;
begin
  if FItems = nil then Result := -1 else Result := FItems.IndexOf(Item);
end;

function TMenuItem.FindById(Id: Integer): TMenuItem;
var
  I: Integer;
begin
  if FId = Id then
  begin
    Result := Self;
    Exit;
  end;
  Result := nil;
  I := 0;
  while (Result = nil) and (I < Count) do
  begin
    Result := Items[I].FindById(Id);
    Inc(I);
  end;
end;

function TMenuItem.ClickById(Id: Integer): Boolean;
var
  M: TMenuItem;
begin
  M := FindById(Id);
  Result := (M <> nil) and (M <> Self) and (M.Count = 0);
  if Result then M.Click;
end;

procedure TMenuItem.FillMenu(Menu: JObject; Sub: Boolean);
var
  I: Integer;
  Item: TMenuItem;
  M: JMenuItem;
  S: JSubMenu;
begin
  for I := 0 to Count - 1 do
  begin
    Item := Items[I];
    if not Item.FVisible or (Item.FCaption = '-') then Continue;
    if (Item.Count > 0) and not Sub then
    begin
      S := JMenu(Menu).addSubMenu(0, Item.FId, I, StripHotkey(Item.FCaption));
      M := S.getItem;
      Item.FillMenu(S, True);
    end
    else if Item.Count > 0 then
    begin
      { Android's submenus hold no submenus: the items below follow their item }
      M := JSubMenu(Menu).add(0, Item.FId, I, StripHotkey(Item.FCaption));
      Item.FillMenu(Menu, True);
    end
    else if Sub then M := JSubMenu(Menu).add(0, Item.FId, I, StripHotkey(Item.FCaption))
    else M := JMenu(Menu).add(0, Item.FId, I, StripHotkey(Item.FCaption));
    M.setEnabled(Item.FEnabled);
    if Item.FChecked or Item.FAutoCheck or Item.FRadioItem then
    begin
      M.setCheckable(True);
      M.setChecked(Item.FChecked);
    end;
  end;
end;

procedure TMenuItem.Changed;
begin
  MenuChanged;
end;

procedure TMenuItem.SetCaption(const Value: string);
begin
  FCaption := Value;
  Changed;
end;

{ a radio item checked clears the others of its group }
procedure TMenuItem.SetChecked(Value: Boolean);
var
  I: Integer;
begin
  FChecked := Value;
  if Value and FRadioItem and (FParent <> nil) then
    for I := 0 to FParent.Count - 1 do
      if (FParent.Items[I] <> Self) and FParent.Items[I].FRadioItem and
        (FParent.Items[I].FGroupIndex = FGroupIndex) then
        FParent.Items[I].FChecked := False;
  Changed;
end;

procedure TMenuItem.SetEnabled(Value: Boolean);
begin
  FEnabled := Value;
  Changed;
end;

procedure TMenuItem.SetVisible(Value: Boolean);
begin
  FVisible := Value;
  Changed;
end;

procedure TMenuItem.Click;
begin
  if FAutoCheck then Checked := not FChecked;
  if Assigned(FOnClick) then FOnClick(Self);
end;

constructor TMenu.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems := TMenuItem.Create(Self);
end;

function TMainMenuHook.Prepare(AMenu: JObject): Boolean;
begin
  JMenu(AMenu).clear;
  Menu.Items.FillMenu(AMenu, False);
  Result := Menu.Items.Count > 0;
end;

function TMainMenuHook.Chosen(Item: JObject): Boolean;
begin
  Result := Menu.Items.ClickById(JMenuItem(Item).getItemId);
end;

{ the first main menu made is the Activity's options menu }
constructor TMainMenu.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  if OptionsMenuHook = nil then
  begin
    FHook := TMainMenuHook.Create;
    FHook.Menu := Self;
    OptionsMenuHook := FHook;
    MenuChanged;
  end;
end;

constructor TPopupMenu.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FAutoPopup := True;
end;

procedure TPopupMenu.PopupAt(Anchor: JView);
var
  P: JPopupMenu;
begin
  if Assigned(FOnPopup) then FOnPopup(Self);
  P := JPopupMenu.Create(AndroidActivity, Anchor);
  Items.FillMenu(P.getMenu, False);
  P.setOnMenuItemClickListener(Self);
  P.show;
end;

procedure TPopupMenu.Popup(X, Y: Integer);
begin
  PopupAt(AndroidActivity.findViewById(ContentId));
end;

function TPopupMenu.onMenuItemClick(Item: JMenuItem): Boolean;
begin
  Result := Items.ClickById(Item.getItemId);
end;

end.
