{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit CheckLst;

{ D6 Studio's CheckLst for Android programs: Delphi 7's TCheckListBox - a list box whose rows have Material's check box
  where the VCL draws its own, a tap on it changing the item's state (OnClickCheck), a tap on the text choosing the item
  as a list box's. }

interface

uses
  Classes, Graphics, Controls, StdCtrls, AndroidApi, MaterialRoles;

type
  TCheckListBox = class(TListBox)
  private
    FStates: array of TCheckBoxState;
    FDisabled: array of Boolean;
    FAllowGrayed: Boolean;
    FOnClickCheck: TNotifyEvent;
    { the states as many as the items }
    procedure Fit;
    function GetChecked(Index: Integer): Boolean;
    procedure SetChecked(Index: Integer; Value: Boolean);
    function GetState(Index: Integer): TCheckBoxState;
    procedure SetState(Index: Integer; Value: TCheckBoxState);
    function GetItemEnabled(Index: Integer): Boolean;
    procedure SetItemEnabled(Index: Integer; Value: Boolean);
  protected
    { the VCL's row: its check box 1 px into the first 15, the text after them }
    function MakeRow(I, H: Integer): JTextView; override;
    { the check box's part changes the state: unchecked, checked, then grayed (AllowGrayed) }
    procedure RowTapped(I: Integer; X: Single); override;
    procedure ShowItems; override;
  public
    property Checked[Index: Integer]: Boolean read GetChecked write SetChecked;
    property State[Index: Integer]: TCheckBoxState read GetState write SetState;
    property ItemEnabled[Index: Integer]: Boolean read GetItemEnabled write SetItemEnabled;
    property AllowGrayed: Boolean read FAllowGrayed write FAllowGrayed;
    property OnClickCheck: TNotifyEvent read FOnClickCheck write FOnClickCheck;
  end;

implementation

const
  { the VCL's: the check box's part of a row, the gap before the text; its rows at least that tall }
  CheckPart = 15;
  TextGap = 2;

procedure TCheckListBox.Fit;
var
  I, Old: Integer;
begin
  Old := Length(FStates);
  if Old = Items.Count then Exit;
  SetLength(FStates, Items.Count);
  SetLength(FDisabled, Items.Count);
  for I := Old to Items.Count - 1 do
  begin
    FStates[I] := cbUnchecked;
    FDisabled[I] := False;
  end;
end;

function TCheckListBox.GetChecked(Index: Integer): Boolean;
begin
  Result := GetState(Index) = cbChecked;
end;

procedure TCheckListBox.SetChecked(Index: Integer; Value: Boolean);
begin
  if Value then SetState(Index, cbChecked) else SetState(Index, cbUnchecked);
end;

function TCheckListBox.GetState(Index: Integer): TCheckBoxState;
begin
  Fit;
  Result := FStates[Index];
end;

procedure TCheckListBox.SetState(Index: Integer; Value: TCheckBoxState);
begin
  Fit;
  FStates[Index] := Value;
  ShowItems;
end;

function TCheckListBox.GetItemEnabled(Index: Integer): Boolean;
begin
  Fit;
  Result := not FDisabled[Index];
end;

procedure TCheckListBox.SetItemEnabled(Index: Integer; Value: Boolean);
begin
  Fit;
  FDisabled[Index] := not Value;
  ShowItems;
end;

procedure TCheckListBox.ShowItems;
begin
  Fit;
  if ItemHeight < CheckPart then ItemHeight := CheckPart else inherited ShowItems;
end;

function TCheckListBox.MakeRow(I, H: Integer): JTextView;
var
  Mark: TMarkDrawable;
  M: Integer;
  On: Boolean;
begin
  Result := inherited MakeRow(I, H);
  Mark := TMarkDrawable.Create;
  if FStates[I] = cbGrayed then Mark.Kind := mkGrayed else Mark.Kind := mkCheck;
  Mark.Checked := FStates[I] <> cbUnchecked;
  On := Enabled and not FDisabled[I];
  if On then
  begin
    Mark.Accent := ThemeColor(trPrimary);
    Mark.Border := ThemeColor(trOnSurfaceVariant);
    Mark.Tick := ThemeColor(trOnPrimary);
  end
  else
  begin
    Mark.Accent := Faded(ThemeColor(trOnSurface), 38);
    Mark.Border := Mark.Accent;
    Mark.Tick := ColorToArgb(clWindow);
    Result.setTextColor(Faded(ColorToArgb(Font.Color), 38));
  end;
  M := Px(MarkSize);
  Mark.setBounds(0, 0, M, M);
  Result.setCompoundDrawables(Mark, nil, nil, nil);
  Result.setPadding(Px((CheckPart - MarkSize) div 2 + 1), 0, Px(1), 0);
  Result.setCompoundDrawablePadding(Px(CheckPart + TextGap + 1) - Px((CheckPart - MarkSize) div 2 + 1) - M);
end;

procedure TCheckListBox.RowTapped(I: Integer; X: Single);
begin
  Fit;
  if (X >= Px(CheckPart + 1)) or not Enabled or FDisabled[I] then
  begin
    inherited RowTapped(I, X);
    Exit;
  end;
  case FStates[I] of
    cbUnchecked: FStates[I] := cbChecked;
    cbChecked: if FAllowGrayed then FStates[I] := cbGrayed else FStates[I] := cbUnchecked;
  else
    FStates[I] := cbUnchecked;
  end;
  ShowItems;
  if Assigned(FOnClickCheck) then FOnClickCheck(Self);
end;

end.
