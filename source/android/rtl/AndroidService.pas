{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit AndroidService;

{ D6 Studio - work that goes on while an Android program is in the background: StartBackgroundWork starts a foreground
  service with a notification of its own, and while it runs Android neither freezes nor ends the program - its threads,
  timers and sockets go on when the user switches to another app or the screen goes off. StopBackgroundWork ends it.
  The service is a data synchronisation's (Android 15 and later allow such a service six hours a day). On Android 13 and
  later the user may not allow notifications: the work goes on, its notification is shown in the task manager only. }

{$PERMISSION 'android.permission.FOREGROUND_SERVICE'}
{$PERMISSION 'android.permission.FOREGROUND_SERVICE_DATA_SYNC'}
{$SERVICE 'androidservice.TBackgroundService dataSync'}

interface

uses
  SysUtils, Classes, AndroidApi;

type
  {$JAVA 'android/os/IBinder'}
  JIBinder = interface
  end;

  {$JAVA 'android/app/Service'}
  JService = class(JContext)
  public
    constructor Create;
    function onBind(Intent: JIntent): JIBinder;
    function onStartCommand(Intent: JIntent; Flags, StartId: Integer): Integer;
    procedure onDestroy;
    procedure startForeground(Id: Integer; Notification: JNotification); overload;
    procedure startForeground(Id: Integer; Notification: JNotification; ServiceType: Integer); overload;
    procedure stopSelf;
  end;

  { the program's service: Android makes it by its Java name, which the manifest declares (SERVICE) }
  TBackgroundService = class(JService)
  public
    constructor Create;
    function onBind(Intent: JIntent): JIBinder; override;
    function onStartCommand(Intent: JIntent; Flags, StartId: Integer): Integer; override;
    procedure onDestroy; override;
  end;

{ the work goes on in the background, Title and Text in its notification; again while it runs: the notification changed }
procedure StartBackgroundWork(const Title, Text: string);
{ the notification's text changed (nothing when the work is not running) }
procedure UpdateBackgroundWork(const Text: string);
{ the service stopped: Android may freeze and end the program in the background again }
procedure StopBackgroundWork;
function BackgroundWorkRunning: Boolean;

implementation

uses
  AndroidNotify, AndroidDevice;

const
  ServiceClass = 'androidservice.TBackgroundService';
  { the notification's id, apart from those a program gives ShowNotification }
  WorkNotification = $7D7;
  { Service.START_NOT_STICKY: not made again after Android ended the process; ServiceInfo's
    FOREGROUND_SERVICE_TYPE_DATA_SYNC }
  StartNotSticky = 2;
  TypeDataSync = 1;

var
  Running: Boolean;
  WorkTitle, WorkText: string;

function ServiceIntent: JIntent;
begin
  Result := JIntent.Create(AndroidActivity, JClass.forName(ServiceClass));
end;

{ ---- TBackgroundService ---- }

constructor TBackgroundService.Create;
begin
  inherited Create;
end;

function TBackgroundService.onBind(Intent: JIntent): JIBinder;
begin
  Result := nil;
end;

function TBackgroundService.onStartCommand(Intent: JIntent; Flags, StartId: Integer): Integer;
var
  N: JNotification;
begin
  N := BuildNotification(WorkTitle, WorkText, True);
  if ApiLevel >= 29 then startForeground(WorkNotification, N, TypeDataSync)
  else startForeground(WorkNotification, N);
  Result := StartNotSticky;
end;

procedure TBackgroundService.onDestroy;
begin
  inherited onDestroy;
  Running := False;
end;

{ ---- the program's calls ---- }

procedure StartBackgroundWork(const Title, Text: string);
begin
  WorkTitle := Title;
  WorkText := Text;
  if Running then
  begin
    UpdateBackgroundWork(Text);
    Exit;
  end;
  { the notification asked for first, so that the user sees it; the work goes on without it }
  NotificationsAllowed;
  Running := True;
  AndroidActivity.startForegroundService(ServiceIntent);
end;

procedure UpdateBackgroundWork(const Text: string);
begin
  if not Running then Exit;
  WorkText := Text;
  PostNotification(WorkNotification, BuildNotification(WorkTitle, WorkText, True));
end;

procedure StopBackgroundWork;
begin
  if not Running then Exit;
  Running := False;
  AndroidActivity.stopService(ServiceIntent);
end;

function BackgroundWorkRunning: Boolean;
begin
  Result := Running;
end;

end.
