{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit Contnrs;

{ D6 Studio's Contnrs for Android programs: TObjectList (OwnsObjects frees an item taken out of it), TObjectStack,
  TObjectQueue. }

interface

uses
  SysUtils, Classes;

type
  TObjectList = class(TList)
  private
    FOwnsObjects: Boolean;
    function GetItem(Index: Integer): TObject;
    procedure SetItem(Index: Integer; AObject: TObject);
  public
    constructor Create; overload;
    constructor Create(AOwnsObjects: Boolean); overload;
    procedure Clear; override;
    function Remove(AObject: TObject): Integer;
    function IndexOf(AObject: TObject): Integer;
    property OwnsObjects: Boolean read FOwnsObjects write FOwnsObjects;
    property Items[Index: Integer]: TObject read GetItem write SetItem; default;
  end;

  TOrderedList = class(TObject)
  private
    FList: TList;
  public
    constructor Create;
    destructor Destroy; override;
    function Count: Integer;
    function AtLeast(ACount: Integer): Boolean;
    { AObject added: the top of a stack, the end of a queue }
    function Push(AObject: TObject): TObject;
  end;

  TObjectStack = class(TOrderedList)
  public
    function Pop: TObject;
    function Peek: TObject;
  end;

  TObjectQueue = class(TOrderedList)
  public
    function Pop: TObject;
    function Peek: TObject;
  end;

implementation

constructor TObjectList.Create;
begin
  FOwnsObjects := True;
end;

constructor TObjectList.Create(AOwnsObjects: Boolean);
begin
  FOwnsObjects := AOwnsObjects;
end;

function TObjectList.GetItem(Index: Integer): TObject;
begin
  Result := Get(Index);
end;

procedure TObjectList.SetItem(Index: Integer; AObject: TObject);
begin
  if FOwnsObjects and (Get(Index) <> nil) and (Get(Index) <> AObject) then TObject(Get(Index)).Free;
  Put(Index, AObject);
end;

procedure TObjectList.Clear;
var
  I: Integer;
begin
  if FOwnsObjects then
    for I := 0 to Count - 1 do
      if Get(I) <> nil then TObject(Get(I)).Free;
  inherited Clear;
end;

function TObjectList.Remove(AObject: TObject): Integer;
begin
  Result := inherited Remove(AObject);
  if (Result >= 0) and FOwnsObjects and (AObject <> nil) then AObject.Free;
end;

function TObjectList.IndexOf(AObject: TObject): Integer;
begin
  Result := inherited IndexOf(AObject);
end;

constructor TOrderedList.Create;
begin
  FList := TList.Create;
end;

destructor TOrderedList.Destroy;
begin
  FList.Free;
  inherited Destroy;
end;

function TOrderedList.Count: Integer;
begin
  Result := FList.Count;
end;

function TOrderedList.AtLeast(ACount: Integer): Boolean;
begin
  Result := FList.Count >= ACount;
end;

function TOrderedList.Push(AObject: TObject): TObject;
begin
  FList.Add(AObject);
  Result := AObject;
end;

function TObjectStack.Pop: TObject;
begin
  Result := FList.Last;
  FList.Delete(FList.Count - 1);
end;

function TObjectStack.Peek: TObject;
begin
  Result := FList.Last;
end;


function TObjectQueue.Pop: TObject;
begin
  Result := FList.First;
  FList.Delete(0);
end;

function TObjectQueue.Peek: TObject;
begin
  Result := FList.First;
end;

end.