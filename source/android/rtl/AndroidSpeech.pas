{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit AndroidSpeech;

{ D6 Studio - text spoken by the device's speech engine (Android's TextToSpeech): Speak with the device's voice, or a
  TTextToSpeech of a language, speed and pitch of its own. The engine starts in the background; what is said before it
  is ready is said once it is. OnDone comes on the main thread when a text has been said. Android 11 and later show the
  program the speech engine only when it names the engine's intent (QUERY). }

{$QUERY 'android.intent.action.TTS_SERVICE'}

interface

uses
  SysUtils, Classes, AndroidApi;

type
  {$JAVA 'android/speech/tts/TextToSpeech$OnInitListener'}
  JTextToSpeechOnInitListener = interface
    procedure onInit(Status: Integer);
  end;

  {$JAVA 'android/speech/tts/UtteranceProgressListener'}
  JUtteranceProgressListener = class(JObject)
  public
    constructor Create;
    procedure onStart(UtteranceId: string);
    procedure onDone(UtteranceId: string);
    procedure onError(UtteranceId: string);
  end;

  TTextToSpeech = class;

  { the engine's word on a text, from its thread to the main thread's OnDone }
  TSpeechProgress = class(JUtteranceProgressListener, JRunnable)
  public
    Owner: TTextToSpeech;
    procedure onStart(UtteranceId: string); override;
    procedure onDone(UtteranceId: string); override;
    procedure onError(UtteranceId: string); override;
    procedure run;
  end;

  TTextToSpeech = class(TComponent, JTextToSpeechOnInitListener)
  private
    FEngine: JObject;
    FProgress: TSpeechProgress;
    FReady, FFailed: Boolean;
    FWaiting: TStringList;         // said before the engine was ready
    FLanguage: string;
    FRate, FPitch: Double;
    FCount: Integer;
    FSpeaking: Integer;
    FOnReady, FOnDone: TNotifyEvent;
    procedure Apply;
    procedure SetLanguage(const Value: string);
    procedure SetRate(Value: Double);
    procedure SetPitch(Value: Double);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { Text said; Queue: after what is being said, else in its place }
    procedure Speak(const Text: string; Queue: Boolean = False);
    procedure Stop;
    function Speaking: Boolean;
    procedure onInit(Status: Integer);
    { the engine started (False: still starting, or the device has none - Failed) }
    property Ready: Boolean read FReady;
    property Failed: Boolean read FFailed;
    { a language tag - 'en-US', 'el', 'de' ... -; '' the device's }
    property Language: string read FLanguage write SetLanguage;
    { 1 the normal speed and pitch, 0.5 half, 2 twice }
    property Rate: Double read FRate write SetRate;
    property Pitch: Double read FPitch write SetPitch;
    property OnReady: TNotifyEvent read FOnReady write FOnReady;
    property OnDone: TNotifyEvent read FOnDone write FOnDone;
  end;

{ Text said in the device's voice and language (a TTextToSpeech of the unit's, made when first needed) }
procedure Speak(const Text: string);

implementation

type
  {$JAVA 'java/util/Locale'}
  JLocale = class(JObject)
  public
    class function forLanguageTag(Tag: string): JLocale;
    class function getDefault: JLocale;
  end;

  {$JAVA 'android/speech/tts/TextToSpeech'}
  JTextToSpeech = class(JObject)
  public
    constructor Create(Ctx: JContext; Listener: JTextToSpeechOnInitListener);
    function speak(Text: JCharSequence; QueueMode: Integer; Params: JBundle; UtteranceId: string): Integer;
    function stop: Integer;
    procedure shutdown;
    function setLanguage(Locale: JLocale): Integer;
    function setSpeechRate(Rate: Single): Integer;
    function setPitch(Pitch: Single): Integer;
    function setOnUtteranceProgressListener(Listener: JUtteranceProgressListener): Integer;
  end;

const
  { TextToSpeech.SUCCESS, QUEUE_FLUSH, QUEUE_ADD }
  Success = 0;
  QueueFlush = 0;
  QueueAdd = 1;

var
  Shared: TTextToSpeech;

{ ---- TSpeechProgress ---- }

procedure TSpeechProgress.onStart(UtteranceId: string);
begin
end;

procedure TSpeechProgress.onDone(UtteranceId: string);
begin
  PostRunnable(Self, 0);
end;

procedure TSpeechProgress.onError(UtteranceId: string);
begin
  PostRunnable(Self, 0);
end;

procedure TSpeechProgress.run;
begin
  if Owner.FSpeaking > 0 then Dec(Owner.FSpeaking);
  if Assigned(Owner.FOnDone) then Owner.FOnDone(Owner);
end;

{ ---- TTextToSpeech ---- }

constructor TTextToSpeech.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FRate := 1;
  FPitch := 1;
  FWaiting := TStringList.Create;
  FEngine := JTextToSpeech.Create(AndroidActivity, Self);
end;

destructor TTextToSpeech.Destroy;
begin
  if FEngine <> nil then JTextToSpeech(FEngine).shutdown;
  FWaiting.Free;
  inherited Destroy;
end;

procedure TTextToSpeech.onInit(Status: Integer);
var
  I: Integer;
begin
  if Status <> Success then
  begin
    FFailed := True;
    Exit;
  end;
  FReady := True;
  FProgress := TSpeechProgress.Create;
  FProgress.Owner := Self;
  JTextToSpeech(FEngine).setOnUtteranceProgressListener(FProgress);
  Apply;
  for I := 0 to FWaiting.Count - 1 do Speak(FWaiting[I], True);
  FWaiting.Clear;
  if Assigned(FOnReady) then FOnReady(Self);
end;

procedure TTextToSpeech.Apply;
begin
  if not FReady then Exit;
  if FLanguage = '' then JTextToSpeech(FEngine).setLanguage(JLocale.getDefault)
  else JTextToSpeech(FEngine).setLanguage(JLocale.forLanguageTag(FLanguage));
  JTextToSpeech(FEngine).setSpeechRate(FRate);
  JTextToSpeech(FEngine).setPitch(FPitch);
end;

procedure TTextToSpeech.SetLanguage(const Value: string);
begin
  FLanguage := Value;
  Apply;
end;

procedure TTextToSpeech.SetRate(Value: Double);
begin
  FRate := Value;
  Apply;
end;

procedure TTextToSpeech.SetPitch(Value: Double);
begin
  FPitch := Value;
  Apply;
end;

procedure TTextToSpeech.Speak(const Text: string; Queue: Boolean);
begin
  if FFailed or (Text = '') then Exit;
  if not FReady then
  begin
    if not Queue then FWaiting.Clear;
    FWaiting.Add(Text);
    Exit;
  end;
  Inc(FCount);
  if Queue then
  begin
    JTextToSpeech(FEngine).speak(Text, QueueAdd, nil, IntToStr(FCount));
    Inc(FSpeaking);
  end
  else
  begin
    JTextToSpeech(FEngine).speak(Text, QueueFlush, nil, IntToStr(FCount));
    FSpeaking := 1;
  end;
end;

procedure TTextToSpeech.Stop;
begin
  FWaiting.Clear;
  if FReady then JTextToSpeech(FEngine).stop;
  FSpeaking := 0;
end;

function TTextToSpeech.Speaking: Boolean;
begin
  Result := (FSpeaking > 0) or (FWaiting.Count > 0);
end;

procedure Speak(const Text: string);
begin
  if Shared = nil then Shared := TTextToSpeech.Create(nil);
  Shared.Speak(Text);
end;

end.
