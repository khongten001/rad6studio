{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit Mask;

{ Delphi 7's TMaskEdit on Android: an edit whose EditMask (MaskUtils' places) takes only the characters its places
  allow, each typed into the next place, the literals kept, Backspace and Delete blanking places. EditText is the text
  with its literals and blanks, Text what the mask's save field keeps. ValidateEdit raises EDBEditError while a
  required place is blank. }

interface

uses
  SysUtils, Classes, Controls, StdCtrls, MaskUtils, AndroidApi;

type
  EDBEditError = class(Exception);

  TMaskEdit = class;

  { the text a typed change gives, set once the edit's own change is over (Android's input filter cannot move the
    caret) }
  TMaskApply = class(TObject, JRunnable)
  public
    Edit: TMaskEdit;
    Text: string;
    Caret: Integer;
    procedure run;
  end;

  TMaskEdit = class(TEdit)
  private
    FEditMask: TEditMask;
    FPlaces: TMaskPlaces;
    FTyped: Boolean;               // the text changed by typing since the program set it (Delphi's Modified)
    procedure SetEditMask(const Value: TEditMask);
    function GetEditText: string;
    procedure SetEditText(const Value: string);
    function GetMaskedText: string;
    procedure SetMaskedText(const Value: string);
    { Typed over S .. E (0-based) of the edit text: the new text and the caret after it }
    procedure Edited(S, E: Integer; const Typed: string; var NewText: string; var Caret: Integer);
    procedure Apply(const NewText: string; Caret: Integer);
  protected
    procedure TextKey(Key: Word; Ch: Char); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function filter(Source: JCharSequence; Start, Stop: Integer; Dest: JSpanned; DStart, DEnd: Integer): JCharSequence;
      override;
    { the mask's required places all filled once the user changed the text; else EDBEditError }
    procedure ValidateEdit;
    function IsMasked: Boolean;
    property EditMask: TEditMask read FEditMask write SetEditMask;
    property EditText: string read GetEditText write SetEditText;
    property Text: string read GetMaskedText write SetMaskedText;
  end;

implementation

procedure TMaskApply.run;
begin
  Edit.Apply(Text, Caret);
end;

constructor TMaskEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPlaces := TMaskPlaces.Create;
end;

destructor TMaskEdit.Destroy;
begin
  FPlaces.Free;
  inherited Destroy;
end;

function TMaskEdit.IsMasked: Boolean;
begin
  Result := FPlaces.IsMasked;
end;

procedure TMaskEdit.SetEditMask(const Value: TEditMask);
var
  Old: string;
begin
  Old := GetMaskedText;
  FEditMask := Value;
  FPlaces.Parse(Value);
  SetMaskedText(Old);
end;

procedure TMaskEdit.Edited(S, E: Integer; const Typed: string; var NewText: string; var Caret: Integer);
var
  I, P: Integer;
  C: Char;
begin
  NewText := GetEditText;
  { a deletion blanks the places of its range }
  for I := S to E - 1 do
    if (I < FPlaces.Count) and not FPlaces.Literal[I] then NewText[I + 1] := FPlaces.Blank;
  Caret := S;
  P := S;
  for I := 1 to Length(Typed) do
  begin
    P := FPlaces.NextPlace(P);
    if P >= FPlaces.Count then Break;
    C := Typed[I];
    if FPlaces.Fits(P, C) then
    begin
      NewText[P + 1] := C;
      Inc(P);
      Caret := FPlaces.NextPlace(P);
    end;
  end;
end;

procedure TMaskEdit.Apply(const NewText: string; Caret: Integer);
begin
  inherited Text := NewText;
  FTyped := True;
  if (View <> nil) and (Caret <= Length(NewText)) then JEditText(View).setSelection(Caret);
end;

function TMaskEdit.filter(Source: JCharSequence; Start, Stop: Integer; Dest: JSpanned; DStart, DEnd: Integer):
  JCharSequence;
var
  R: TMaskApply;
begin
  if not IsMasked or FQuiet then
  begin
    Result := inherited filter(Source, Start, Stop, Dest, DStart, DEnd);
    Exit;
  end;
  { the edit's own change refused; the masked text set after it }
  Result := Dest.subSequence(DStart, DEnd);
  if ReadOnly then Exit;
  R := TMaskApply.Create;
  R.Edit := Self;
  Edited(DStart, DEnd, Source.subSequence(Start, Stop).toString, R.Text, R.Caret);
  PostRunnable(R, 0);
end;

{ a key of the device's keyboard, as a typed text }
procedure TMaskEdit.TextKey(Key: Word; Ch: Char);
var
  TV: JTextView;
  S, E, Caret: Integer;
  NewText: string;
begin
  if not IsMasked then
  begin
    inherited TextKey(Key, Ch);
    Exit;
  end;
  if (View = nil) or ReadOnly then Exit;
  TV := JTextView(View);
  S := TV.getSelectionStart;
  E := TV.getSelectionEnd;
  if S < 0 then S := 0;
  if E < S then E := S;
  if Ch >= ' ' then Edited(S, E, Ch, NewText, Caret)
  else
  begin
    if (S = E) and (Ch = #8) then
    begin
      if S = 0 then Exit;
      Dec(S);
    end
    else if S = E then Inc(E);
    Edited(S, E, '', NewText, Caret);
  end;
  Apply(NewText, Caret);
end;

function TMaskEdit.GetEditText: string;
begin
  if IsMasked then Result := FPlaces.EditTextOf(inherited Text) else Result := inherited Text;
end;

procedure TMaskEdit.SetEditText(const Value: string);
begin
  FTyped := False;
  if IsMasked then inherited Text := FPlaces.EditTextOf(Value) else inherited Text := Value;
end;

function TMaskEdit.GetMaskedText: string;
begin
  if IsMasked then Result := FPlaces.TextOf(GetEditText) else Result := inherited Text;
end;

procedure TMaskEdit.SetMaskedText(const Value: string);
begin
  FTyped := False;
  if IsMasked then inherited Text := FPlaces.FromText(Value) else inherited Text := Value;
end;

procedure TMaskEdit.ValidateEdit;
var
  I: Integer;
  E: string;
begin
  { as Delphi 7's: only a text typed since the program set it }
  if not IsMasked or not FTyped then Exit;
  E := GetEditText;
  for I := 0 to FPlaces.Count - 1 do
    if FPlaces.Required(I) and (E[I + 1] = FPlaces.Blank) then
      raise EDBEditError.Create('Invalid input value.  Use escape key to abandon changes');
end;

end.
