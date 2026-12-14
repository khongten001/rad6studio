{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit Dialogs;

{ D6 Studio's Dialogs for Android programs: Delphi 7's message boxes and input boxes as Android's alert dialogs, in
  Material 3's look, that wait for their answer as Delphi 7's do (Forms' AlertBox: the message loop runs meanwhile).
  MessageDlg's title is its type's (Warning, Error ...; mtCustom: Application.Title), its buttons from the left in
  Delphi's order, more than three one under the other; Back answers as Esc does in Delphi 7 - Cancel, else No, else
  OK. }

interface

uses
  SysUtils, Classes, Controls;

type
  TMsgDlgType = (mtWarning, mtError, mtInformation, mtConfirmation, mtCustom);
  TMsgDlgBtn = (mbYes, mbNo, mbOK, mbCancel, mbAbort, mbRetry, mbIgnore, mbAll, mbNoToAll, mbYesToAll, mbHelp);
  TMsgDlgButtons = set of TMsgDlgBtn;

const
  mbYesNoCancel = [mbYes, mbNo, mbCancel];
  mbYesAllNoAllCancel = [mbYes, mbYesToAll, mbNo, mbNoToAll, mbCancel];
  mbOKCancel = [mbOK, mbCancel];
  mbAbortRetryIgnore = [mbAbort, mbRetry, mbIgnore];
  mbAbortIgnore = [mbAbort, mbIgnore];

{ Msg in an alert of DlgType's title with Buttons (mbHelp left out); the button's modal result (mrYes ...) }
function MessageDlg(const Msg: string; DlgType: TMsgDlgType; Buttons: TMsgDlgButtons; HelpCtx: Longint): Integer;
function MessageDlgPos(const Msg: string; DlgType: TMsgDlgType; Buttons: TMsgDlgButtons; HelpCtx: Longint;
  X, Y: Integer): Integer;
procedure ShowMessage(const Msg: string);
procedure ShowMessageFmt(const Msg: string; Params: array of const);
procedure ShowMessagePos(const Msg: string; X, Y: Integer);
{ ACaption's alert with APrompt and an edit of Value, OK and Cancel; OK: True, Value the edit's text }
function InputQuery(const ACaption, APrompt: string; var Value: string): Boolean;
function InputBox(const ACaption, APrompt, ADefault: string): string;

implementation

uses
  Forms, AndroidApi;

const
  Captions: array[TMsgDlgBtn] of string = ('Yes', 'No', 'OK', 'Cancel', 'Abort', 'Retry', 'Ignore', 'All', 'No to All',
    'Yes to All', 'Help');
  Results: array[TMsgDlgBtn] of Integer = (mrYes, mrNo, mrOk, mrCancel, mrAbort, mrRetry, mrIgnore, mrAll, mrNoToAll,
    mrYesToAll, mrNone);
  Titles: array[TMsgDlgType] of string = ('Warning', 'Error', 'Information', 'Confirm', '');

function MessageDlg(const Msg: string; DlgType: TMsgDlgType; Buttons: TMsgDlgButtons; HelpCtx: Longint): Integer;
var
  B, CancelBtn: TMsgDlgBtn;
  Texts: array of string;
  Btns: array of TMsgDlgBtn;
  Title: string;
  N, Cancel, I: Integer;
begin
  N := 0;
  for B := Low(TMsgDlgBtn) to High(TMsgDlgBtn) do
    if (B in Buttons) and (B <> mbHelp) then Inc(N);
  if N = 0 then
  begin
    Buttons := [mbOK];
    N := 1;
  end;
  SetLength(Texts, N);
  SetLength(Btns, N);
  if mbCancel in Buttons then CancelBtn := mbCancel
  else if mbNo in Buttons then CancelBtn := mbNo
  else CancelBtn := mbOK;
  Cancel := -1;
  N := 0;
  for B := Low(TMsgDlgBtn) to High(TMsgDlgBtn) do
    if (B in Buttons) and (B <> mbHelp) then
    begin
      Texts[N] := Captions[B];
      Btns[N] := B;
      if B = CancelBtn then Cancel := N;
      Inc(N);
    end;
  if DlgType = mtCustom then Title := Application.Title else Title := Titles[DlgType];
  I := AlertBox(Title, Msg, Texts, Cancel, nil);
  if I < 0 then Result := mrCancel else Result := Results[Btns[I]];
end;

function MessageDlgPos(const Msg: string; DlgType: TMsgDlgType; Buttons: TMsgDlgButtons; HelpCtx: Longint;
  X, Y: Integer): Integer;
begin
  Result := MessageDlg(Msg, DlgType, Buttons, HelpCtx);
end;

procedure ShowMessage(const Msg: string);
begin
  MessageDlg(Msg, mtCustom, [mbOK], 0);
end;

procedure ShowMessageFmt(const Msg: string; Params: array of const);
begin
  ShowMessage(Format(Msg, Params));
end;

procedure ShowMessagePos(const Msg: string; X, Y: Integer);
begin
  ShowMessage(Msg);
end;

function InputQuery(const ACaption, APrompt: string; var Value: string): Boolean;
var
  E: JEditText;
begin
  E := JEditText.Create(AndroidActivity);
  E.setSingleLine(True);
  E.setText(Value);
  E.selectAll;
  Result := AlertBox(ACaption, APrompt, ['OK', 'Cancel'], 1, E) = 0;
  if Result then Value := E.getText.toString;
end;

function InputBox(const ACaption, APrompt, ADefault: string): string;
begin
  Result := ADefault;
  InputQuery(ACaption, APrompt, Result);
end;

end.
