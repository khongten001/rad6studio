{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit SdFormReload;

{ D6 Studio - Run | Apply Form Changes for the main window: what an Android program's forms changed since Run started it
  on the device given to the program as it runs - the properties that changed compiled into a part of their own (the
  compile with TSdBuildJob.FormReload: SdDroidBuild.DroidFormReload), put into the program's files with adb and loaded
  by it (the runtime's Forms), its state kept. What only a new package brings - a component added or removed, a picture
  - offers Run. The main form (SdMain's TAppBuilder) owns one. }

interface

uses
  Windows, Classes, Forms, SdProject, SdBuildRun;

type
  TSdFormReload = class
  private
    FMain: TForm;                  // the main form (TAppBuilder: this unit's interface cannot name it)
    FChanges: TSdFormChanges;      // while Apply's compile runs: what it finds (nil otherwise)
    FProject: TSdProject;          // its project
    function Title: PChar;
  public
    constructor Create(Main: TForm);
    { Run | Apply Form Changes can be given: the active project an Android program, no compile runs }
    function CanApply: Boolean;
    { Run | Apply Form Changes }
    procedure Apply;
    { Apply's step after its compile, in the Compiling dialog (TSdBuildJob.AfterBuild): the changes sent to the
      running program, which applies them }
    function SendChanges: Boolean;
    { while Apply's compile runs: what it finds (TSdBuildJob.FormReload); nil otherwise }
    property Pending: TSdFormChanges read FChanges;
  end;

implementation

uses
  SysUtils, SdMain, SdHash, SdFileNames, SdDroidBuild, SdDroidDevices;

constructor TSdFormReload.Create(Main: TForm);
begin
  inherited Create;
  FMain := Main;
end;

function TSdFormReload.Title: PChar;
begin
  Result := 'Apply Form Changes';
end;

function TSdFormReload.CanApply: Boolean;
var
  P: TSdProject;
begin
  P := TAppBuilder(FMain).CurrentProject;
  Result := IsAndroid(P) and not P.IsLibrary and not TAppBuilder(FMain).ProjectCompiler.Running;
end;

procedure TSdFormReload.Apply;
var
  App: TAppBuilder;
  P: TSdProject;
  Adb, Error: string;
  Debugged: Boolean;

  { Run of the program again, offered with Text; under the debugger only said }
  procedure OfferRun(const Text: string);
  begin
    if Debugged then
      MessageBox(App.Handle, PChar(Text + #13#10#13#10'Reset the program and run it again to see them.'), Title,
        MB_OK or MB_ICONINFORMATION)
    else if MessageBox(App.Handle, PChar(Text + #13#10#13#10'Run it now?'), Title, MB_YESNO or MB_ICONQUESTION) = IDYES
    then
      App.RunOnDevice(False);
  end;

begin
  if not CanApply then Exit;
  App := TAppBuilder(FMain);
  P := App.CurrentProject;
  if not App.DeviceAdb(Adb, Error) then
  begin
    MessageBox(App.Handle, PChar(Error + '.'), Title, MB_OK or MB_ICONERROR);
    Exit;
  end;
  Debugged := App.DebugControl.Active and (App.DebugProject = P);
  if not FileExistsU(DroidRunningFormsFile(P.ExeName)) or
    not AdbProgramRunning(Adb, GetEnvironmentVariable('ANDROID_SERIAL'), AndroidPackage(P)) then
  begin
    Debugged := False;
    OfferRun(Format('%s does not run on the device, or was not started by Run.', [ExtractFileName(P.ExeName)]));
    Exit;
  end;
  FChanges := TSdFormChanges.Create;
  FProject := P;
  try
    if not App.CompileProject(P, False, False, False) then Exit;
    if FChanges.Why <> '' then
      OfferRun(Format('The form changes need the program built and run again: %s.', [FChanges.Why]))
    else if FChanges.Forms = 0 then
      App.ShowStatus('No form changes to apply.')
    else
      App.ShowStatus(Format('Form changes applied: %s.', [CountText(FChanges.Forms, 'form')]));
  finally
    FreeAndNil(FChanges);
    FProject := nil;
  end;
end;

function TSdFormReload.SendChanges: Boolean;
var
  Commands, Titles: TStringList;
begin
  Result := True;
  if (FChanges = nil) or (FChanges.Why <> '') or (FChanges.Forms = 0) then Exit;
  Commands := TStringList.Create;
  Titles := TStringList.Create;
  try
    AdbReloadCommands(AdbExe, DroidReloadDexFile(FProject.ExeName), AndroidPackage(FProject), Commands, Titles);
    Result := TAppBuilder(FMain).RunDeviceSteps(FProject, Commands, Titles);
    if Result then DroidFormsApplied(FProject.ExeName);
  finally
    Titles.Free;
    Commands.Free;
  end;
end;

end.
