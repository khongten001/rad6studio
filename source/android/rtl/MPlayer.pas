{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit MPlayer;

{ D6 Studio's MPlayer for Android programs: Delphi 7's TMediaPlayer on Android's MediaPlayer - a sound or a video of
  FileName (a file, or an http:// or https:// address) opened, played, paused, stopped and moved through, its length
  and position in milliseconds; a video shown in Display. Its buttons are Material's outlined segments with Material's
  media icons, enabled by the mode as Delphi's AutoEnable does; a tap runs OnClick, the button's action, OnPostClick.
  Recording and eject are not available: their buttons stay disabled. }

interface

uses
  Types, SysUtils, Classes, Graphics, Controls, AndroidApi, MaterialRoles;

type
  TMPBtnType = (btPlay, btPause, btStop, btNext, btPrev, btStep, btBack, btRecord, btEject);
  TButtonSet = set of TMPBtnType;
  TMPModes = (mpNotReady, mpStopped, mpPlaying, mpRecording, mpSeeking, mpPaused, mpOpen);
  TMPNotifyValues = (nvSuccessful, nvSuperseded, nvAborted, nvFailure);
  TMPDeviceTypes = (dtAutoSelect, dtAVIVideo, dtCDAudio, dtDAT, dtDigitalVideo, dtMMMovie, dtOther, dtOverlay,
    dtScanner, dtSequencer, dtVCR, dtVideodisc, dtWaveAudio);
  TMPTimeFormats = (tfMilliseconds, tfHMS, tfMSF, tfFrames, tfSMPTE24, tfSMPTE25, tfSMPTE30, tfSMPTE30Drop, tfBytes,
    tfSamples, tfTMSF);
  TMPDevCaps = (mpCanStep, mpCanEject, mpCanPlay, mpCanRecord, mpUsesWindow);
  TMPDevCapsSet = set of TMPDevCaps;
  TMPBtnClickEvent = procedure(Sender: TObject; Button: TMPBtnType; var DoDefault: Boolean) of object;
  TMPBtnPostClickEvent = procedure(Sender: TObject; Button: TMPBtnType) of object;

  EMCIDeviceError = class(Exception);

  {$JAVA 'android/media/MediaPlayer'}
  JMediaPlayer = class;
  {$JAVA 'android/view/SurfaceHolder'}
  JSurfaceHolder = interface;

  {$JAVA 'android/media/MediaPlayer$OnCompletionListener'}
  JOnCompletionListener = interface
    procedure onCompletion(P: JMediaPlayer);
  end;

  {$JAVA 'android/view/SurfaceHolder$Callback'}
  JSurfaceHolderCallback = interface
    procedure surfaceCreated(H: JSurfaceHolder);
    procedure surfaceChanged(H: JSurfaceHolder; Format, Width, Height: Integer);
    procedure surfaceDestroyed(H: JSurfaceHolder);
  end;

  JSurfaceHolder = interface
    procedure addCallback(C: JSurfaceHolderCallback);
  end;

  JMediaPlayer = class(JObject)
  public
    constructor Create;
    procedure setDataSource(Path: string);
    procedure prepare;
    procedure start;
    procedure pause;
    procedure stop;
    procedure reset;
    procedure release;
    procedure seekTo(Msec: Integer);
    function getCurrentPosition: Integer;
    function getDuration: Integer;
    function isPlaying: Boolean;
    procedure setOnCompletionListener(L: JOnCompletionListener);
    procedure setDisplay(H: JSurfaceHolder);
    function getVideoWidth: Integer;
    function getVideoHeight: Integer;
  end;

  {$JAVA 'android/view/SurfaceView'}
  JSurfaceView = class(JView)
  public
    constructor Create(Ctx: JContext);
    function getHolder: JSurfaceHolder;
  end;

  { as the VCL's: the media player's buttons and its media }
  TMediaPlayer = class(TDrawnControl, JOnCompletionListener, JSurfaceHolderCallback)
  private
    FPlayer: JMediaPlayer;
    FSurface: JSurfaceView;
    FHolder: JSurfaceHolder;
    FFileName: string;
    FMode: TMPModes;
    FAutoEnable, FAutoOpen, FAutoRewind, FNotify, FShareable, FWait, FPlayNotify: Boolean;
    FVisibleButtons, FEnabledButtons, FColoredButtons: TButtonSet;
    FDeviceType: TMPDeviceTypes;
    FTimeFormat: TMPTimeFormats;
    FDisplay: TWinControl;
    FDisplayRect: TRect;
    FFrames, FStartPos, FEndPos, FError: Integer;
    FErrorMessage: string;
    FNotifyValue: TMPNotifyValues;
    FPressed: Integer;             // the button a press began on (-1: none)
    FOnClick: TMPBtnClickEvent;
    FOnPostClick: TMPBtnPostClickEvent;
    FOnNotify: TNotifyEvent;
    procedure SetMode(Value: TMPModes);
    procedure SetVisibleButtons(Value: TButtonSet);
    procedure SetEnabledButtons(Value: TButtonSet);
    procedure SetDisplay(Value: TWinControl);
    function GetLength: Longint;
    function GetPosition: Longint;
    procedure SetPosition(Value: Longint);
    function GetDeviceID: Word;
    function GetCapabilities: TMPDevCapsSet;
    function GetTrackLength(TrackNum: Integer): Longint;
    function GetTracks: Longint;
    { the buttons shown, in order; the one at X (-1: none) }
    function Shown: TButtonSet;
    function ButtonAt(X: Integer): Integer;
    function ButtonEnabled(B: TMPBtnType): Boolean;
    { a method done: OnNotify with Value when Notify is on }
    procedure Done(Value: TMPNotifyValues);
    procedure CheckOpen;
    { Display's view given the surface the video plays on - in DisplayRect when set, else as large as Display lets it be in
  the video's proportions, in its middle -; a sound's leaves Display as it is }
    procedure ShowSurface;
    procedure HideSurface;
  protected
    procedure Paint; override;
    function WantsTouches: Boolean; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Open;
    procedure Close;
    procedure Play;
    procedure Pause;
    procedure PauseOnly;
    procedure Resume;
    procedure Stop;
    procedure Next;
    procedure Previous;
    procedure Step;
    procedure Back;
    procedure Rewind;
    procedure StartRecording;
    procedure Eject;
    procedure Save;
    { a button's action, as a tap on it does it (OnClick and OnPostClick around it) }
    procedure ClickButton(Button: TMPBtnType);
    procedure onCompletion(P: JMediaPlayer);
    procedure surfaceCreated(H: JSurfaceHolder);
    procedure surfaceChanged(H: JSurfaceHolder; Format, AWidth, AHeight: Integer);
    procedure surfaceDestroyed(H: JSurfaceHolder);
    property Capabilities: TMPDevCapsSet read GetCapabilities;
    property DeviceID: Word read GetDeviceID;
    property DisplayRect: TRect read FDisplayRect write FDisplayRect;
    property EndPos: Longint read FEndPos write FEndPos;
    property Error: Longint read FError;
    property ErrorMessage: string read FErrorMessage;
    property Frames: Longint read FFrames write FFrames;
    property Length: Longint read GetLength;
    property Mode: TMPModes read FMode;
    property NotifyValue: TMPNotifyValues read FNotifyValue;
    property Position: Longint read GetPosition write SetPosition;
    property Start: Longint read FStartPos;
    property StartPos: Longint read FStartPos write FStartPos;
    property TrackLength[TrackNum: Integer]: Longint read GetTrackLength;
    property Tracks: Longint read GetTracks;
    property AutoEnable: Boolean read FAutoEnable write FAutoEnable;
    property AutoOpen: Boolean read FAutoOpen write FAutoOpen;
    property AutoRewind: Boolean read FAutoRewind write FAutoRewind;
    property ColoredButtons: TButtonSet read FColoredButtons write FColoredButtons;
    property DeviceType: TMPDeviceTypes read FDeviceType write FDeviceType;
    property Display: TWinControl read FDisplay write SetDisplay;
    property EnabledButtons: TButtonSet read FEnabledButtons write SetEnabledButtons;
    property FileName: string read FFileName write FFileName;
    property Notify: Boolean read FNotify write FNotify;
    property Shareable: Boolean read FShareable write FShareable;
    property TimeFormat: TMPTimeFormats read FTimeFormat write FTimeFormat;
    property VisibleButtons: TButtonSet read FVisibleButtons write SetVisibleButtons;
    property Wait: Boolean read FWait write FWait;
    property OnClick: TMPBtnClickEvent read FOnClick write FOnClick;
    property OnPostClick: TMPBtnPostClickEvent read FOnPostClick write FOnPostClick;
    property OnNotify: TNotifyEvent read FOnNotify write FOnNotify;
  end;

implementation

uses
  StdCtrls, Forms;

const
  Icons: array[TMPBtnType] of TMarkKind = (mkPlay, mkPause, mkStop, mkLast, mkFirst, mkForward, mkRewind, mkRecord,
    mkEject);
  AllButtons = [btPlay, btPause, btStop, btNext, btPrev, btStep, btBack, btRecord, btEject];

constructor TMediaPlayer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FAutoEnable := True;
  FAutoRewind := True;
  FVisibleButtons := AllButtons;
  FEnabledButtons := AllButtons;
  FColoredButtons := AllButtons;
  FPressed := -1;
  SetBounds(Left, Top, 253, 30);
end;

destructor TMediaPlayer.Destroy;
begin
  if FPlayer <> nil then FPlayer.release;
  inherited Destroy;
end;

procedure TMediaPlayer.Loaded;
begin
  inherited Loaded;
  if FAutoOpen and (FFileName <> '') then Open;
end;

function TMediaPlayer.Shown: TButtonSet;
begin
  Result := FVisibleButtons;
end;

function TMediaPlayer.ButtonEnabled(B: TMPBtnType): Boolean;
begin
  if not Enabled or (B in [btRecord, btEject]) then
    Result := False
  else if not FAutoEnable then
    Result := B in FEnabledButtons
  else
    case FMode of
      mpStopped, mpOpen: Result := B in [btPlay, btNext, btPrev, btStep, btBack];
      mpPlaying: Result := B in [btPause, btStop, btNext, btPrev, btStep, btBack];
      mpPaused: Result := B in [btPlay, btPause, btStop, btNext, btPrev, btStep, btBack];
    else
      Result := False;
    end;
end;

{ the buttons side by side, each Width div their count wide, as Delphi's; Material's outlined segments - the outer
  corners round, a line between two -, the icon in the middle, faded when disabled, the pressed one filled }
procedure TMediaPlayer.Paint;
var
  B: TMPBtnType;
  N, I, W, X, S: Integer;
  M: TMarkDrawable;
  Outline: TColor;
begin
  Canvas.Brush.Color := Parent.Color;
  Canvas.FillRect(Rect(0, 0, Width, Height));
  N := 0;
  for B := Low(TMPBtnType) to High(TMPBtnType) do
    if B in Shown then Inc(N);
  if N = 0 then Exit;
  W := Width div N;
  Outline := ArgbToColor(ThemeColor(trOutline));
  if not Enabled then Outline := ArgbToColor(Faded(ThemeColor(trOnSurface), 12));
  Canvas.Pen.Color := Outline;
  Canvas.Pen.Width := 1;
  Canvas.Brush.Style := bsClear;
  Canvas.RoundRect(0, 0, W * N, Height, 2 * FieldRadius, 2 * FieldRadius);
  I := 0;
  for B := Low(TMPBtnType) to High(TMPBtnType) do
    if B in Shown then
    begin
      X := I * W;
      if Ord(B) = FPressed then
      begin
        Canvas.Brush.Style := bsSolid;
        Canvas.Brush.Color := ArgbToColor(ThemeColor(trSecondaryContainer));
        Canvas.FillRect(Rect(X + 1, 1, X + W - 1, Height - 1));
      end;
      if I > 0 then
      begin
        Canvas.Brush.Style := bsSolid;
        Canvas.Brush.Color := Outline;
        Canvas.FillRect(Rect(X, 0, X + 1, Height));
      end;
      S := Height - 10;
      if S > 18 then S := 18;
      M := TMarkDrawable.Create;
      M.Kind := Icons[B];
      if ButtonEnabled(B) then M.Accent := ThemeColor(trOnSurface)
      else M.Accent := Faded(ThemeColor(trOnSurface), 38);
      M.setBounds(X + (W - S) div 2, (Height - S) div 2, X + (W - S) div 2 + S, (Height - S) div 2 + S);
      M.draw(Canvas.Handle);
      Inc(I);
    end;
end;

function TMediaPlayer.WantsTouches: Boolean;
begin
  Result := True;
end;

function TMediaPlayer.ButtonAt(X: Integer): Integer;
var
  B: TMPBtnType;
  N, I, W: Integer;
begin
  Result := -1;
  N := 0;
  for B := Low(TMPBtnType) to High(TMPBtnType) do
    if B in Shown then Inc(N);
  if (N = 0) or (X < 0) then Exit;
  W := Width div N;
  I := 0;
  for B := Low(TMPBtnType) to High(TMPBtnType) do
    if B in Shown then
    begin
      if (X >= I * W) and (X < (I + 1) * W) then
      begin
        if ButtonEnabled(B) then Result := Ord(B);
        Exit;
      end;
      Inc(I);
    end;
end;

procedure TMediaPlayer.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  FPressed := ButtonAt(X);
  Changed;
end;

procedure TMediaPlayer.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  B: Integer;
begin
  inherited MouseUp(Button, Shift, X, Y);
  B := FPressed;
  FPressed := -1;
  Changed;
  if (B >= 0) and (ButtonAt(X) = B) then ClickButton(TMPBtnType(B));
end;

procedure TMediaPlayer.ClickButton(Button: TMPBtnType);
var
  DoDefault: Boolean;
begin
  DoDefault := True;
  if Assigned(FOnClick) then FOnClick(Self, Button, DoDefault);
  if DoDefault then
    case Button of
      btPlay: Play;
      btPause: Pause;
      btStop: Stop;
      btNext: Next;
      btPrev: Previous;
      btStep: Step;
      btBack: Back;
      btRecord: StartRecording;
      btEject: Eject;
    end;
  if Assigned(FOnPostClick) then FOnPostClick(Self, Button);
end;

procedure TMediaPlayer.SetMode(Value: TMPModes);
begin
  FMode := Value;
  Changed;
end;

procedure TMediaPlayer.SetVisibleButtons(Value: TButtonSet);
begin
  FVisibleButtons := Value;
  Changed;
end;

procedure TMediaPlayer.SetEnabledButtons(Value: TButtonSet);
begin
  FEnabledButtons := Value;
  Changed;
end;

procedure TMediaPlayer.SetDisplay(Value: TWinControl);
begin
  FDisplay := Value;
  if FPlayer <> nil then ShowSurface;
end;

procedure TMediaPlayer.Done(Value: TMPNotifyValues);
begin
  if not FNotify then Exit;
  FNotifyValue := Value;
  if Assigned(FOnNotify) then FOnNotify(Self);
end;

procedure TMediaPlayer.CheckOpen;
begin
  if FPlayer = nil then raise EMCIDeviceError.Create('Not open');
end;

function TMediaPlayer.GetDeviceID: Word;
begin
  if FPlayer = nil then Result := 0 else Result := 1;
end;

{ playing, stepping and a window for a video; no recording, no eject }
function TMediaPlayer.GetCapabilities: TMPDevCapsSet;
begin
  if FPlayer = nil then Result := [] else Result := [mpCanPlay, mpCanStep, mpUsesWindow];
end;

{ one track: the media }
function TMediaPlayer.GetTrackLength(TrackNum: Integer): Longint;
begin
  Result := GetLength;
end;

function TMediaPlayer.GetTracks: Longint;
begin
  if FPlayer = nil then Result := 0 else Result := 1;
end;

function TMediaPlayer.GetLength: Longint;
begin
  if FPlayer = nil then Result := 0 else Result := FPlayer.getDuration;
end;

function TMediaPlayer.GetPosition: Longint;
begin
  if FPlayer = nil then Result := 0 else Result := FPlayer.getCurrentPosition;
end;

procedure TMediaPlayer.SetPosition(Value: Longint);
begin
  CheckOpen;
  FPlayer.seekTo(Value);
end;

procedure TMediaPlayer.HideSurface;
begin
  if FSurface <> nil then
    if FSurface.getParent is JViewGroup then JViewGroup(FSurface.getParent).removeView(FSurface);
end;

procedure TMediaPlayer.ShowSurface;
var
  L, T, W, H, VW, VH: Integer;
  S: Double;
begin
  HideSurface;
  if (FDisplay = nil) or not (FDisplay.View is JViewGroup) or (FPlayer = nil) or (FPlayer.getVideoWidth <= 0) then Exit;
  if FSurface = nil then
  begin
    FSurface := JSurfaceView.Create(AndroidActivity);
    FSurface.getHolder.addCallback(Self);
  end;
  JViewGroup(FDisplay.View).addView(FSurface);
  if (FDisplayRect.Right > FDisplayRect.Left) and (FDisplayRect.Bottom > FDisplayRect.Top) then
  begin
    L := FDisplayRect.Left;
    T := FDisplayRect.Top;
    W := FDisplayRect.Right - FDisplayRect.Left;
    H := FDisplayRect.Bottom - FDisplayRect.Top;
  end
  else
  begin
    VW := FPlayer.getVideoWidth;
    VH := FPlayer.getVideoHeight;
    W := FDisplay.Width;
    H := FDisplay.Width * VH div VW;
    if H > FDisplay.Height then
    begin
      H := FDisplay.Height;
      W := FDisplay.Height * VW div VH;
    end;
    L := (FDisplay.Width - W) div 2;
    T := (FDisplay.Height - H) div 2;
  end;
  S := FDisplay.Scale;
  FSurface.setLayoutParams(LayoutAt(Round(L * S), Round(T * S), Round(W * S), Round(H * S)));
end;

procedure TMediaPlayer.Open;
begin
  if FPlayer <> nil then Close;
  FPlayer := JMediaPlayer.Create;
  try
    FPlayer.setDataSource(ExpandFileName(FFileName));
    FPlayer.prepare;
  except
    on E: JThrowable do
    begin
      FPlayer.release;
      FPlayer := nil;
      FError := 1;
      FErrorMessage := 'The media file cannot be opened: ' + FFileName;
      SetMode(mpNotReady);
      Done(nvFailure);
      raise EMCIDeviceError.Create(FErrorMessage);
    end;
  end;
  FError := 0;
  FErrorMessage := '';
  FPlayer.setOnCompletionListener(Self);
  if FFrames = 0 then FFrames := FPlayer.getDuration div 10;
  ShowSurface;
  SetMode(mpStopped);
  Done(nvSuccessful);
end;

procedure TMediaPlayer.Close;
begin
  if FPlayer = nil then Exit;
  if FPlayNotify then Done(nvAborted);
  FPlayNotify := False;
  FPlayer.release;
  FPlayer := nil;
  HideSurface;
  SetMode(mpNotReady);
  Done(nvSuccessful);
end;

procedure TMediaPlayer.Play;
begin
  if (FPlayer = nil) and FAutoOpen then Open;
  CheckOpen;
  if FPlayNotify then Done(nvSuperseded);
  if FAutoRewind and (FMode = mpStopped) and (FPlayer.getCurrentPosition >= FPlayer.getDuration) then
    FPlayer.seekTo(0);
  FPlayer.start;
  FPlayNotify := FNotify;
  SetMode(mpPlaying);
end;

{ a pause, or play again when paused, as Delphi's Pause }
procedure TMediaPlayer.Pause;
begin
  if FMode = mpPaused then Resume else PauseOnly;
end;

procedure TMediaPlayer.PauseOnly;
begin
  CheckOpen;
  if FMode <> mpPlaying then Exit;
  FPlayer.pause;
  SetMode(mpPaused);
  Done(nvSuccessful);
end;

procedure TMediaPlayer.Resume;
begin
  CheckOpen;
  FPlayer.start;
  SetMode(mpPlaying);
end;

{ stopped where it is, as Delphi's Stop: Play goes on from there (from the start once it ended, with AutoRewind) }
procedure TMediaPlayer.Stop;
begin
  CheckOpen;
  if FPlayer.isPlaying then FPlayer.pause;
  if FPlayNotify then Done(nvAborted);
  FPlayNotify := False;
  SetMode(mpStopped);
  Done(nvSuccessful);
end;

procedure TMediaPlayer.Next;
begin
  CheckOpen;
  FPlayer.seekTo(FPlayer.getDuration);
  Done(nvSuccessful);
end;

procedure TMediaPlayer.Previous;
begin
  CheckOpen;
  FPlayer.seekTo(0);
  Done(nvSuccessful);
end;

procedure TMediaPlayer.Rewind;
begin
  Previous;
end;

{ Frames milliseconds on (a tenth of the length unless set) }
procedure TMediaPlayer.Step;
var
  P: Integer;
begin
  CheckOpen;
  P := FPlayer.getCurrentPosition + FFrames;
  if P > FPlayer.getDuration then P := FPlayer.getDuration;
  FPlayer.seekTo(P);
  Done(nvSuccessful);
end;

procedure TMediaPlayer.Back;
var
  P: Integer;
begin
  CheckOpen;
  P := FPlayer.getCurrentPosition - FFrames;
  if P < 0 then P := 0;
  FPlayer.seekTo(P);
  Done(nvSuccessful);
end;

procedure TMediaPlayer.StartRecording;
begin
  raise EMCIDeviceError.Create('Recording is not available');
end;

procedure TMediaPlayer.Eject;
begin
  raise EMCIDeviceError.Create('Eject is not available');
end;

procedure TMediaPlayer.Save;
begin
  raise EMCIDeviceError.Create('Save is not available');
end;

{ the end reached: stopped, and Play's OnNotify }
procedure TMediaPlayer.onCompletion(P: JMediaPlayer);
begin
  SetMode(mpStopped);
  if FPlayNotify then
  begin
    FPlayNotify := False;
    Done(nvSuccessful);
  end;
end;

procedure TMediaPlayer.surfaceCreated(H: JSurfaceHolder);
begin
  FHolder := H;
  if FPlayer <> nil then FPlayer.setDisplay(H);
end;

procedure TMediaPlayer.surfaceChanged(H: JSurfaceHolder; Format, AWidth, AHeight: Integer);
begin
end;

procedure TMediaPlayer.surfaceDestroyed(H: JSurfaceHolder);
begin
  FHolder := nil;
  if FPlayer <> nil then FPlayer.setDisplay(nil);
end;

end.