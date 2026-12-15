{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit AndroidNotify;

{ D6 Studio - notifications of an Android program: shown in the status bar and the notification shade, a tap on one
  brings the program to the front. On Android 13 and later the first asks the user's leave (POST_NOTIFICATIONS) and
  waits for the answer. }

{$PERMISSION 'android.permission.POST_NOTIFICATIONS'}

interface

uses
  SysUtils, Classes, AndroidApi;

{ the user lets the program show notifications - asked first on Android 13 and later }
function NotificationsAllowed: Boolean;
{ notification Id shown (or changed) with Title and Text; False: the user does not allow notifications }
function ShowNotification(Id: Integer; const Title, Text: string): Boolean;
procedure CancelNotification(Id: Integer);
procedure CancelAllNotifications;
{ a notification of the program (Ongoing: one the user cannot swipe away - a foreground service's), shown by
  PostNotification as notification Id (again: changed) }
function BuildNotification(const Title, Text: string; Ongoing: Boolean): JNotification;
procedure PostNotification(Id: Integer; N: JNotification);

implementation

uses
  Forms, AndroidDevice;

type
  {$JAVA 'android/app/PendingIntent'}
  JPendingIntent = class(JObject)
  public
    class function getActivity(Ctx: JContext; Code: Integer; Intent: JIntent; Flags: Integer): JPendingIntent;
  end;

  {$JAVA 'android/app/Notification$Builder'}
  JNotificationBuilder = class(JObject)
  public
    constructor Create(Ctx: JContext; ChannelId: string);
    function setSmallIcon(Icon: Integer): JNotificationBuilder;
    function setContentTitle(Title: JCharSequence): JNotificationBuilder;
    function setContentText(Text: JCharSequence): JNotificationBuilder;
    function setAutoCancel(AutoCancel: Boolean): JNotificationBuilder;
    function setOngoing(Ongoing: Boolean): JNotificationBuilder;
    function setContentIntent(Intent: JPendingIntent): JNotificationBuilder;
    function build: JNotification;
  end;

  {$JAVA 'android/app/NotificationChannel'}
  JNotificationChannel = class(JObject)
  public
    constructor Create(Id: string; Name: JCharSequence; Importance: Integer);
  end;

  {$JAVA 'android/app/NotificationManager'}
  JNotificationManager = class(JObject)
  public
    procedure createNotificationChannel(Channel: JNotificationChannel);
    procedure notify(Id: Integer; N: JNotification);
    procedure cancel(Id: Integer);
    procedure cancelAll;
    function areNotificationsEnabled: Boolean;
  end;

const
  ChannelId = 'd7studio';
  { NotificationManager.IMPORTANCE_DEFAULT; android.R.drawable.ic_dialog_info; PendingIntent's FLAG_IMMUTABLE and
    FLAG_UPDATE_CURRENT }
  ImportanceDefault = 3;
  InfoIcon = 17301659;
  PendingFlags = $4000000 or $8000000;

var
  ChannelMade: Boolean;

function Manager: JNotificationManager;
begin
  Result := JNotificationManager(AndroidActivity.getSystemService('notification'));
end;

function NotificationsAllowed: Boolean;
begin
  if ApiLevel >= 33 then Result := RequestPermission('android.permission.POST_NOTIFICATIONS')
  else Result := Manager.areNotificationsEnabled;
end;

function BuildNotification(const Title, Text: string; Ongoing: Boolean): JNotification;
var
  B: JNotificationBuilder;
  Launch: JIntent;
begin
  if not ChannelMade then
  begin
    Manager.createNotificationChannel(JNotificationChannel.Create(ChannelId, 'Notifications', ImportanceDefault));
    ChannelMade := True;
  end;
  B := JNotificationBuilder.Create(AndroidActivity, ChannelId);
  B.setSmallIcon(InfoIcon);
  B.setContentTitle(Title);
  B.setContentText(Text);
  B.setAutoCancel(not Ongoing);
  B.setOngoing(Ongoing);
  Launch := AndroidActivity.getPackageManager.getLaunchIntentForPackage(AndroidActivity.getPackageName);
  if Launch <> nil then B.setContentIntent(JPendingIntent.getActivity(AndroidActivity, 0, Launch, PendingFlags));
  Result := B.build;
end;

procedure PostNotification(Id: Integer; N: JNotification);
begin
  Manager.notify(Id, N);
end;

function ShowNotification(Id: Integer; const Title, Text: string): Boolean;
begin
  Result := NotificationsAllowed;
  if Result then PostNotification(Id, BuildNotification(Title, Text, False));
end;

procedure CancelNotification(Id: Integer);
begin
  Manager.cancel(Id);
end;

procedure CancelAllNotifications;
begin
  Manager.cancelAll;
end;

end.
