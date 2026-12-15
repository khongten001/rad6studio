{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit AndroidShare;

{ D6 Studio - an Android program in Android's share sheet: other apps share text and files with it. A program that uses
  the unit is offered for text and for files of any kind (its INTENTFILTERs); what was shared is read here - at the start
  when a share started the program, OnShareReceived when one comes while it runs. Shared files are copied into the
  program's cache folder (Forms' DocumentsDir), as the open dialog copies the documents it is given. }

{$INTENTFILTER 'android.intent.action.SEND text/*'}
{$INTENTFILTER 'android.intent.action.SEND */*'}
{$INTENTFILTER 'android.intent.action.SEND_MULTIPLE */*'}

interface

uses
  SysUtils, Classes;

{ True: a share is waiting - the program was started or brought back by one, and ClearShared has not been called }
function HasShared: Boolean;
{ the shared text ('' none: files only) and its subject ('' none) }
function SharedText: string;
function SharedSubject: string;
{ the shared files' copies, their paths (none: text only); the list is the unit's }
function SharedFiles: TStrings;
{ the share taken: HasShared False, the texts empty, the list empty (the copies stay in the cache folder) }
procedure ClearShared;

var
  { a share while the program runs, after HasShared and the rest give it; Sender is nil }
  OnShareReceived: TNotifyEvent;

implementation

uses
  Forms, AndroidApi;

type
  { OnShareReceived once the activity's new intent is handled }
  TShareRunner = class(TObject, JRunnable)
  public
    procedure run;
  end;

const
  ActionSend = 'android.intent.action.SEND';
  ActionSendMultiple = 'android.intent.action.SEND_MULTIPLE';
  ExtraText = 'android.intent.extra.TEXT';
  ExtraSubject = 'android.intent.extra.SUBJECT';
  ExtraStream = 'android.intent.extra.STREAM';

var
  Waiting: Boolean;
  Text, Subject: string;
  Files: TStringList;

function HasShared: Boolean;
begin
  Result := Waiting;
end;

function SharedText: string;
begin
  Result := Text;
end;

function SharedSubject: string;
begin
  Result := Subject;
end;

function SharedFiles: TStrings;
begin
  Result := Files;
end;

procedure ClearShared;
begin
  Waiting := False;
  Text := '';
  Subject := '';
  Files.Clear;
end;

{ a document of the share copied; False: it cannot be read, and is left out }
function AddFile(Uri: JUri): Boolean;
begin
  Result := Uri <> nil;
  if Result then
  try
    Files.Add(CopyDocument(Uri));
  except
    on E: JThrowable do Result := False;
  end;
end;

{ Intent's share taken in; False: Intent is no share }
function TakeShare(Intent: JIntent): Boolean;
var
  Action: string;
  List: JArrayList;
  I: Integer;
begin
  Result := False;
  if Intent = nil then Exit;
  Action := Intent.getAction;
  if (Action <> ActionSend) and (Action <> ActionSendMultiple) then Exit;
  ClearShared;
  Text := Intent.getStringExtra(ExtraText);
  Subject := Intent.getStringExtra(ExtraSubject);
  if Action = ActionSend then AddFile(JUri(Intent.getParcelableExtra(ExtraStream)))
  else
  begin
    List := Intent.getParcelableArrayListExtra(ExtraStream);
    if List <> nil then
      for I := 0 to List.size - 1 do AddFile(JUri(List.get(I)));
  end;
  Waiting := True;
  Result := True;
end;

procedure TShareRunner.run;
begin
  if Assigned(OnShareReceived) then OnShareReceived(nil);
end;

procedure NewIntent(Intent: JObject);
begin
  if TakeShare(JIntent(Intent)) then PostRunnable(TShareRunner.Create, 0);
end;

initialization
  Files := TStringList.Create;
  NewIntentHook := NewIntent;
  TakeShare(AndroidActivity.getIntent);
end.
