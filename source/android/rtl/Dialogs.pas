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
  Its dialog components: TOpenDialog and TSaveDialog on Android's document picker - a document opened is copied into the
  program's cache folder, whose path FileName gives; a document saved is that folder's file, copied to the document each
  time the program closes it after writing -; TColorDialog, TFontDialog, TFindDialog and TReplaceDialog as dialog forms
  laid out as Windows' (the find and replace dialogs modeless, their buttons calling OnFind and OnReplace).
  MessageDlg's title is its type's (Warning, Error ...; mtCustom: Application.Title), its buttons from the left in
  Delphi's order, more than three one under the other; Back answers as Esc does in Delphi 7 - Cancel, else No, else
  OK. }

interface

uses
  Types, SysUtils, Classes, Graphics, Controls, Forms, StdCtrls, ExtCtrls;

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

type
  { as the VCL's: the base of the dialog components - Execute shows the dialog (True: its OK) }
  TCommonDialog = class(TComponent)
  private
    FCtl3D: Boolean;
    FHelpContext: THelpContext;
    FOnClose, FOnShow: TNotifyEvent;
  protected
    procedure DoClose; virtual;
    procedure DoShow; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    function Execute: Boolean; virtual; abstract;
    property Ctl3D: Boolean read FCtl3D write FCtl3D;
    property HelpContext: THelpContext read FHelpContext write FHelpContext;
    property OnClose: TNotifyEvent read FOnClose write FOnClose;
    property OnShow: TNotifyEvent read FOnShow write FOnShow;
  end;

  TOpenOption = (ofReadOnly, ofOverwritePrompt, ofHideReadOnly, ofNoChangeDir, ofShowHelp, ofNoValidate,
    ofAllowMultiSelect, ofExtensionDifferent, ofPathMustExist, ofFileMustExist, ofCreatePrompt, ofShareAware,
    ofNoReadOnlyReturn, ofNoTestFileCreate, ofNoNetworkButton, ofNoLongNames, ofOldStyleDialog, ofNoDereferenceLinks,
    ofEnableIncludeNotify, ofEnableSizing, ofDontAddToRecent, ofForceShowHidden);
  TOpenOptions = set of TOpenOption;
  TOpenOptionEx = (ofExNoPlacesBar);
  TOpenOptionsEx = set of TOpenOptionEx;
  TFileEditStyle = (fsEdit, fsComboBox);

  { as the VCL's: Execute opens Android's document picker for the types of Filter's masks at FilterIndex (several with
    ofAllowMultiSelect); each document chosen is copied into the program's cache folder, FileName the first copy's path,
    Files every one's. OnCanClose may refuse the choice }
  TOpenDialog = class(TCommonDialog)
  private
    FDefaultExt, FFileName, FFilter, FInitialDir, FTitle: string;
    FFilterIndex: Integer;
    FFiles, FHistoryList: TStrings;
    FOptions: TOpenOptions;
    FOptionsEx: TOpenOptionsEx;
    FFileEditStyle: TFileEditStyle;
    FOnCanClose: TCloseQueryEvent;
    FOnFolderChange, FOnSelectionChange, FOnTypeChange: TNotifyEvent;
    procedure SetHistoryList(Value: TStrings);
  protected
    { the picker of an existing document or of a new one (Save); its documents in Files }
    function Pick(Save: Boolean): Boolean;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function Execute: Boolean; override;
    property Files: TStrings read FFiles;
    property HistoryList: TStrings read FHistoryList write SetHistoryList;
    property DefaultExt: string read FDefaultExt write FDefaultExt;
    property FileEditStyle: TFileEditStyle read FFileEditStyle write FFileEditStyle;
    property FileName: string read FFileName write FFileName;
    property Filter: string read FFilter write FFilter;
    property FilterIndex: Integer read FFilterIndex write FFilterIndex;
    property InitialDir: string read FInitialDir write FInitialDir;
    property Options: TOpenOptions read FOptions write FOptions;
    property OptionsEx: TOpenOptionsEx read FOptionsEx write FOptionsEx;
    property Title: string read FTitle write FTitle;
    property OnCanClose: TCloseQueryEvent read FOnCanClose write FOnCanClose;
    property OnFolderChange: TNotifyEvent read FOnFolderChange write FOnFolderChange;
    property OnSelectionChange: TNotifyEvent read FOnSelectionChange write FOnSelectionChange;
    property OnTypeChange: TNotifyEvent read FOnTypeChange write FOnTypeChange;
  end;

  { as the VCL's: Execute asks Android's document picker for a new document named as FileName (DefaultExt added when it
    has no extension); FileName is then a file of the program's cache folder, which goes into the document each time the
    program has written and closed it (SaveToFile, a TFileStream freed) }
  TSaveDialog = class(TOpenDialog)
  public
    function Execute: Boolean; override;
  end;

  TColorDialogOption = (cdFullOpen, cdPreventFullOpen, cdShowHelp, cdSolidColor, cdAnyColor);
  TColorDialogOptions = set of TColorDialogOption;

  { as the VCL's: Windows' 48 basic colours and the 16 of CustomColors ('ColorA=' ... 'ColorP=' and a colour in hex), a
    tap chooses one, OK takes it into Color }
  TColorDialog = class(TCommonDialog)
  private
    FColor, FShown: TColor;
    FCustomColors: TStrings;
    FOptions: TColorDialogOptions;
    FGrid: TPaintBox;
    procedure SetCustomColors(Value: TStrings);
    function SwatchColor(Index: Integer): TColor;
    procedure GridPaint(Sender: TObject);
    procedure GridMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function Execute: Boolean; override;
    property Color: TColor read FColor write FColor;
    property CustomColors: TStrings read FCustomColors write SetCustomColors;
    property Options: TColorDialogOptions read FOptions write FOptions;
  end;

  TFontDialogOption = (fdAnsiOnly, fdTrueTypeOnly, fdEffects, fdFixedPitchOnly, fdForceFontExist, fdNoFaceSel,
    fdNoOEMFonts, fdNoSimulations, fdNoSizeSel, fdNoStyleSel, fdNoVectorFonts, fdShowHelp, fdWysiwyg, fdLimitSize,
    fdScalableOnly, fdApplyButton);
  TFontDialogOptions = set of TFontDialogOption;
  TFontDialogDevice = (fdScreen, fdPrinter, fdBoth);

  { as the VCL's: the font's face, style, size and - with fdEffects - strikeout, underline and colour chosen in lists,
    a sample showing them; OK takes them into Font. The faces are the device's families and the Windows names it draws
    with one of them }
  TFontDialog = class(TCommonDialog)
  private
    FFont: TFont;
    FOptions: TFontDialogOptions;
    FDevice: TFontDialogDevice;
    FMinFontSize, FMaxFontSize: Integer;
    FOnApply: TNotifyEvent;
    FFaces, FStyles, FSizes: TListBox;
    FStrike, FUnder: TCheckBox;
    FColors: TColorBox;
    FSample: TLabel;
    procedure SetFont(Value: TFont);
    { the lists' choice as a font }
    procedure Chosen(Font: TFont);
    procedure ChoiceChanged(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function Execute: Boolean; override;
    property Font: TFont read FFont write SetFont;
    property Device: TFontDialogDevice read FDevice write FDevice;
    property MinFontSize: Integer read FMinFontSize write FMinFontSize;
    property MaxFontSize: Integer read FMaxFontSize write FMaxFontSize;
    property Options: TFontDialogOptions read FOptions write FOptions;
    property OnApply: TNotifyEvent read FOnApply write FOnApply;
  end;

  TFindOption = (frDown, frFindNext, frHideMatchCase, frHideWholeWord, frHideUpDown, frMatchCase, frDisableMatchCase,
    frDisableUpDown, frDisableWholeWord, frReplace, frReplaceAll, frWholeWord, frShowHelp);
  TFindOptions = set of TFindOption;

  { as the VCL's: a modeless dialog floating over the form - Execute shows it and returns -; Find Next sets Options'
    frFindNext and calls OnFind, Cancel or Back closes it (CloseDialog, OnClose) }
  TFindDialog = class(TCommonDialog)
  private
    FFindText, FReplaceText: string;
    FOptions: TFindOptions;
    FOnFind, FOnReplace: TNotifyEvent;
    FLeft, FTop: Integer;
    FForm: TForm;
    FFindEdit, FReplaceEdit: TEdit;
    FWholeWord, FMatchCase: TCheckBox;
    FDirection: TRadioGroup;
    procedure SetFindText(const Value: string);
    procedure SetReplaceText(const Value: string);
    function GetPosition: TPoint;
    procedure SetPosition(const Value: TPoint);
    { the form's choices into Options, FindText and ReplaceText, with the button's Flag }
    procedure TakeChoices(Flag: TFindOption);
    procedure FindClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
  protected
    procedure ReplaceClick(Sender: TObject);
    procedure ReplaceAllClick(Sender: TObject);
    { the dialog's form: Windows' Find, or with Replace Windows' Replace }
    procedure MakeForm(Replace: Boolean);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure CloseDialog;
    function Execute: Boolean; override;
    property Left: Integer read FLeft write FLeft;
    property Top: Integer read FTop write FTop;
    property Position: TPoint read GetPosition write SetPosition;
    property FindText: string read FFindText write SetFindText;
    property Options: TFindOptions read FOptions write FOptions;
    property OnFind: TNotifyEvent read FOnFind write FOnFind;
  end;

  { as the VCL's: the find dialog with Replace with, Replace (frReplace, OnReplace) and Replace All (frReplaceAll) }
  TReplaceDialog = class(TFindDialog)
  public
    function Execute: Boolean; override;
    property ReplaceText: string read FReplaceText write SetReplaceText;
    property OnReplace: TNotifyEvent read FOnReplace write FOnReplace;
  end;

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
  AndroidApi;

type
  {$JAVA 'android/webkit/MimeTypeMap'}
  JMimeTypeMap = class(JObject)
  public
    class function getSingleton: JMimeTypeMap;
    function getMimeTypeFromExtension(Ext: string): JString;
  end;

  {$JAVA 'android/os/FileObserver'}
  JFileObserver = class(JObject)
  public
    constructor Create(Path: string; Mask: Integer);
    procedure startWatching;
    procedure stopWatching;
    procedure onEvent(Event: Integer; Path: string);
  end;

  { a saved document's file in the cache folder: each time it is closed after writing, its bytes go to the document }
  TDocumentSave = class(JFileObserver)
  public
    FilePath: string;
    Uri: JUri;
    procedure onEvent(Event: Integer; Path: string); override;
  end;

const
  { FileObserver.CLOSE_WRITE }
  CloseWrite = 8;
  { Windows' basic colours of its colour dialog, as TColors, row by row }
  BasicColors: array[0..47] of TColor = (
    $8080FF, $80FFFF, $80FF80, $80FF00, $FFFF80, $FF8000, $C080FF, $FF80FF,
    $0000FF, $00FFFF, $00FF80, $40FF00, $FFFF00, $C08000, $C08080, $FF00FF,
    $404080, $4080FF, $00FF00, $808000, $804000, $FF8080, $400080, $8000FF,
    $000080, $0080FF, $008000, $408000, $FF0000, $A00000, $800080, $FF0080,
    $000040, $004080, $004000, $404000, $800000, $400000, $400040, $800040,
    $000000, $008080, $408080, $808080, $808040, $C0C0C0, $400040, $FFFFFF);
  { the colour grid: 8 swatches a row, each cell 26 x 22 with its swatch 2 px in; the custom colours from row 7 }
  CellW = 26;
  CellH = 22;
  CustomTop = 6;
  FontSizes: array[0..15] of Integer = (8, 9, 10, 11, 12, 14, 16, 18, 20, 22, 24, 26, 28, 36, 48, 72);
  FontStyles: array[0..3] of string = ('Regular', 'Italic', 'Bold', 'Bold Italic');
  { the faces the font dialog offers: Windows' names the device draws with one of its families (Graphics'
    FontTypeface), then the device's own }
  FontFaces: array[0..10] of string = ('Arial', 'Courier New', 'MS Sans Serif', 'Tahoma', 'Times New Roman', 'Verdana',
    'sans-serif', 'serif', 'monospace', 'cursive', 'casual');

var
  Saves: TList;

{ ---- the dialog forms ---- }

{ a floating dialog form of ClientW x ClientH made in code, in the main form's font }
function NewDialogForm(const ACaption: string; ClientW, ClientH: Integer): TForm;
begin
  Result := TForm.CreateNew(nil);
  Result.BorderStyle := bsDialog;
  Result.Caption := ACaption;
  Result.ClientWidth := ClientW;
  Result.ClientHeight := ClientH;
  if Application.MainForm <> nil then Result.Font.Assign(Application.MainForm.Font);
end;

procedure Place(C: TControl; Parent: TWinControl; L, T, W, H: Integer);
begin
  C.Parent := Parent;
  C.SetBounds(L, T, W, H);
end;

function AddLabel(Parent: TWinControl; const ACaption: string; L, T: Integer): TLabel;
begin
  Result := TLabel.Create(Parent);
  Result.Caption := ACaption;
  Place(Result, Parent, L, T, Result.Width, 13);
end;

function AddButton(Parent: TWinControl; const ACaption: string; L, T: Integer; Result_: TModalResult;
  Click: TNotifyEvent): TButton;
begin
  Result := TButton.Create(Parent);
  Result.Caption := ACaption;
  Result.ModalResult := Result_;
  Result.OnClick := Click;
  Place(Result, Parent, L, T, 75, 23);
end;

function AddCheck(Parent: TWinControl; const ACaption: string; L, T, W: Integer; IsChecked: Boolean): TCheckBox;
begin
  Result := TCheckBox.Create(Parent);
  Result.Caption := ACaption;
  Result.Checked := IsChecked;
  Place(Result, Parent, L, T, W, 17);
end;

function AddList(Parent: TWinControl; L, T, W, H: Integer; const Items: array of string; Click: TNotifyEvent): TListBox;
var
  I: Integer;
begin
  Result := TListBox.Create(Parent);
  Place(Result, Parent, L, T, W, H);
  for I := 0 to High(Items) do Result.Items.Add(Items[I]);
  Result.OnClick := Click;
end;

{ ---- TCommonDialog ---- }

constructor TCommonDialog.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FCtl3D := True;
end;

procedure TCommonDialog.DoClose;
begin
  if Assigned(FOnClose) then FOnClose(Self);
end;

procedure TCommonDialog.DoShow;
begin
  if Assigned(FOnShow) then FOnShow(Self);
end;

{ ---- TOpenDialog, TSaveDialog ---- }

procedure TDocumentSave.onEvent(Event: Integer; Path: string);
begin
  if Event and CloseWrite = 0 then Exit;
  try
    CopyStream(JFileInputStream.Create(FilePath), AndroidActivity.getContentResolver.openOutputStream(Uri, 'wt'));
  except
    { the document gone or no longer writable: the file stays in the cache folder }
    on E: JThrowable do stopWatching;
  end;
end;

{ S's parts between the Sep characters into Parts }
procedure Split(const S: string; Sep: Char; Parts: TStrings);
var
  I, From: Integer;
begin
  Parts.Clear;
  From := 1;
  for I := 1 to Length(S) + 1 do
    if (I > Length(S)) or (S[I] = Sep) then
    begin
      Parts.Add(Copy(S, From, I - From));
      From := I + 1;
    end;
end;

{ the MIME types of Filter's masks at Index ('*/*' for a mask of any file or of an extension without one) }
function FilterTypes(const Filter: string; Index: Integer; const DefaultExt: string): TJStringArray;
var
  Parts, Masks: TStringList;
  Map: JMimeTypeMap;
  Ext: string;
  T: JString;
  I, N: Integer;
begin
  Parts := TStringList.Create;
  Masks := TStringList.Create;
  try
    Split(Filter, '|', Parts);
    if (Index < 1) or (Index * 2 > Parts.Count) then Index := 1;
    if Parts.Count >= 2 then
    begin
      Split(Parts[Index * 2 - 1], ';', Masks);
    end
    else if DefaultExt <> '' then
      Masks.Add('*.' + DefaultExt);
    Map := JMimeTypeMap.getSingleton;
    SetLength(Result, Masks.Count);
    N := 0;
    for I := 0 to Masks.Count - 1 do
    begin
      Ext := LowerCase(Copy(ExtractFileExt(Trim(Masks[I])), 2, MaxInt));
      T := nil;
      if (Ext <> '') and (Pos('*', Ext) = 0) and (Pos('?', Ext) = 0) then T := Map.getMimeTypeFromExtension(Ext);
      if T = nil then
      begin
        SetLength(Result, 1);
        Result[0] := '*/*';
        Exit;
      end;
      Result[N] := T.toString;
      Inc(N);
    end;
    SetLength(Result, N);
    if N = 0 then
    begin
      SetLength(Result, 1);
      Result[0] := '*/*';
    end;
  finally
    Parts.Free;
    Masks.Free;
  end;
end;

constructor TOpenDialog.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FFiles := TStringList.Create;
  FHistoryList := TStringList.Create;
  FOptions := [ofHideReadOnly, ofEnableSizing];
  FFilterIndex := 1;
end;

destructor TOpenDialog.Destroy;
begin
  FFiles.Free;
  FHistoryList.Free;
  inherited Destroy;
end;

procedure TOpenDialog.SetHistoryList(Value: TStrings);
begin
  FHistoryList.Assign(Value);
end;

function TOpenDialog.Pick(Save: Boolean): Boolean;
var
  Intent, Data: JIntent;
  Types: TJStringArray;
  Clip: JClipData;
  Name, Path: string;
  Watch: TDocumentSave;
  I: Integer;
begin
  if Save then Intent := JIntent.Create('android.intent.action.CREATE_DOCUMENT')
  else Intent := JIntent.Create('android.intent.action.OPEN_DOCUMENT');
  Intent.addCategory('android.intent.category.OPENABLE');
  Types := FilterTypes(FFilter, FFilterIndex, FDefaultExt);
  if Length(Types) = 1 then Intent.setType(Types[0])
  else
  begin
    Intent.setType('*/*');
    Intent.putExtra('android.intent.extra.MIME_TYPES', Types);
  end;
  if Save then
  begin
    Name := ExtractFileName(FFileName);
    if Name = '' then Name := 'Untitled';
    if (ExtractFileExt(Name) = '') and (FDefaultExt <> '') then Name := Name + '.' + FDefaultExt;
    Intent.putExtra('android.intent.extra.TITLE', Name);
  end
  else if ofAllowMultiSelect in FOptions then
    Intent.putExtra('android.intent.extra.ALLOW_MULTIPLE', True);
  DoShow;
  Result := (StartActivityAndWait(Intent, Data) = RESULT_OK) and (Data <> nil) and
    ((Data.getData <> nil) or (Data.getClipData <> nil));
  if Result then
  begin
    FFiles.Clear;
    if Save then
    begin
      Path := DocumentsDir + '/' + DocumentName(Data.getData);
      JFileOutputStream.Create(Path).close;
      FFiles.Add(Path);
      Watch := TDocumentSave.Create(Path, CloseWrite);
      Watch.FilePath := Path;
      Watch.Uri := Data.getData;
      Watch.startWatching;
      Saves.Add(Watch);
    end
    else
    begin
      Clip := Data.getClipData;
      if Clip <> nil then
        for I := 0 to Clip.getItemCount - 1 do FFiles.Add(CopyDocument(Clip.getItemAt(I).getUri))
      else
        FFiles.Add(CopyDocument(Data.getData));
    end;
    FFileName := FFiles[0];
    if Assigned(FOnCanClose) then FOnCanClose(Self, Result);
  end;
  DoClose;
end;

function TOpenDialog.Execute: Boolean;
begin
  Result := Pick(False);
end;

function TSaveDialog.Execute: Boolean;
begin
  Result := Pick(True);
end;
{ ---- TColorDialog ---- }

constructor TColorDialog.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FCustomColors := TStringList.Create;
end;

destructor TColorDialog.Destroy;
begin
  FCustomColors.Free;
  inherited Destroy;
end;

procedure TColorDialog.SetCustomColors(Value: TStrings);
begin
  FCustomColors.Assign(Value);
end;

{ the colour of swatch Index: a basic one, then the custom ones (ColorA ... ColorP, white when not given) }
function TColorDialog.SwatchColor(Index: Integer): TColor;
var
  S: string;
begin
  if Index < 48 then
  begin
    Result := BasicColors[Index];
    Exit;
  end;
  S := FCustomColors.Values['Color' + Chr(Ord('A') + Index - 48)];
  Result := StrToIntDef('$' + S, clWhite);
end;

procedure TColorDialog.GridPaint(Sender: TObject);
var
  I, X, Y: Integer;
  C: TCanvas;
begin
  C := FGrid.Canvas;
  for I := 0 to 63 do
  begin
    X := (I mod 8) * CellW;
    Y := (I div 8) * CellH;
    if I >= 48 then Inc(Y, CellH);
    C.Brush.Style := bsSolid;
    C.Brush.Color := SwatchColor(I);
    C.Pen.Color := clGray;
    C.Pen.Width := 1;
    C.Rectangle(X + 3, Y + 3, X + CellW - 3, Y + CellH - 3);
    if SwatchColor(I) = FShown then
    begin
      C.Brush.Style := bsClear;
      C.Pen.Color := clHighlight;
      C.Pen.Width := 2;
      C.Rectangle(X + 1, Y + 1, X + CellW - 1, Y + CellH - 1);
    end;
  end;
  C.Brush.Style := bsClear;
  C.Font.Color := clBtnText;
  C.TextOut(0, CustomTop * CellH + 4, 'Custom colors:');
end;

procedure TColorDialog.GridMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Row, Col: Integer;
begin
  Col := X div CellW;
  Row := Y div CellH;
  if (Col < 0) or (Col > 7) or (Row = CustomTop) or (Row < 0) or (Row > CustomTop + 2) then Exit;
  if Row > CustomTop then Dec(Row);
  FShown := SwatchColor(Row * 8 + Col);
  FGrid.Invalidate;
end;

function TColorDialog.Execute: Boolean;
var
  F: TForm;
begin
  F := NewDialogForm('Color', 222, 270);
  try
    AddLabel(F, 'Basic colors:', 6, 6);
    FGrid := TPaintBox.Create(F);
    Place(FGrid, F, 6, 22, 8 * CellW, (CustomTop + 3) * CellH);
    FGrid.OnPaint := GridPaint;
    FGrid.OnMouseUp := GridMouseUp;
    AddButton(F, 'OK', 30, 240, mrOk, nil).Default := True;
    AddButton(F, 'Cancel', 113, 240, mrCancel, nil).Cancel := True;
    FShown := FColor;
    DoShow;
    Result := F.ShowModal = mrOk;
    if Result then FColor := FShown;
    DoClose;
  finally
    FGrid := nil;
    F.Free;
  end;
end;

{ ---- TFontDialog ---- }

constructor TFontDialog.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FFont := TFont.Create;
  FOptions := [fdEffects];
end;

destructor TFontDialog.Destroy;
begin
  FFont.Free;
  inherited Destroy;
end;

procedure TFontDialog.SetFont(Value: TFont);
begin
  FFont.Assign(Value);
end;

procedure TFontDialog.Chosen(Font: TFont);
var
  S: TFontStyles;
begin
  Font.Assign(FFont);
  if FFaces.ItemIndex >= 0 then Font.Name := FFaces.Items[FFaces.ItemIndex];
  if FSizes.ItemIndex >= 0 then Font.Size := StrToInt(FSizes.Items[FSizes.ItemIndex]);
  S := [];
  if FStyles.ItemIndex in [1, 3] then Include(S, fsItalic);
  if FStyles.ItemIndex in [2, 3] then Include(S, fsBold);
  if (FStrike <> nil) and FStrike.Checked then Include(S, fsStrikeOut);
  if (FUnder <> nil) and FUnder.Checked then Include(S, fsUnderline);
  Font.Style := S;
  if FColors <> nil then Font.Color := FColors.Selected;
end;

procedure TFontDialog.ChoiceChanged(Sender: TObject);
begin
  Chosen(FSample.Font);
end;

function TFontDialog.Execute: Boolean;
var
  F: TForm;
  G: TGroupBox;
  Sizes: array of string;
  I: Integer;
begin
  F := NewDialogForm('Font', 352, 258);
  try
    AddLabel(F, 'Font:', 8, 8);
    FFaces := AddList(F, 8, 24, 150, 112, FontFaces, ChoiceChanged);
    if FFaces.Items.IndexOf(FFont.Name) < 0 then FFaces.Items.Add(FFont.Name);
    FFaces.ItemIndex := FFaces.Items.IndexOf(FFont.Name);
    AddLabel(F, 'Font style:', 166, 8);
    FStyles := AddList(F, 166, 24, 110, 112, FontStyles, ChoiceChanged);
    FStyles.ItemIndex := Ord(fsItalic in FFont.Style) + 2 * Ord(fsBold in FFont.Style);
    AddLabel(F, 'Size:', 284, 8);
    SetLength(Sizes, 0);
    for I := 0 to High(FontSizes) do
      if ((FMinFontSize <= 0) or (FontSizes[I] >= FMinFontSize)) and
        ((FMaxFontSize <= 0) or (FontSizes[I] <= FMaxFontSize)) then
      begin
        SetLength(Sizes, Length(Sizes) + 1);
        Sizes[High(Sizes)] := IntToStr(FontSizes[I]);
      end;
    FSizes := AddList(F, 284, 24, 60, 112, Sizes, ChoiceChanged);
    if FSizes.Items.IndexOf(IntToStr(FFont.Size)) < 0 then FSizes.Items.Add(IntToStr(FFont.Size));
    FSizes.ItemIndex := FSizes.Items.IndexOf(IntToStr(FFont.Size));
    if fdEffects in FOptions then
    begin
      G := TGroupBox.Create(F);
      G.Caption := 'Effects';
      Place(G, F, 8, 144, 150, 74);
      FStrike := AddCheck(G, 'Strikeout', 8, 16, 130, fsStrikeOut in FFont.Style);
      FStrike.OnClick := ChoiceChanged;
      FUnder := AddCheck(G, 'Underline', 8, 34, 130, fsUnderline in FFont.Style);
      FUnder.OnClick := ChoiceChanged;
      FColors := TColorBox.Create(G);
      Place(FColors, G, 8, 52, 134, 22);
      FColors.Selected := FFont.Color;
      FColors.OnChange := ChoiceChanged;
    end;
    G := TGroupBox.Create(F);
    G.Caption := 'Sample';
    Place(G, F, 166, 144, 178, 74);
    FSample := TLabel.Create(G);
    FSample.AutoSize := False;
    FSample.Alignment := taCenter;
    FSample.Layout := tlCenter;
    FSample.Caption := 'AaBbYyZz';
    Place(FSample, G, 8, 16, 162, 50);
    ChoiceChanged(nil);
    AddButton(F, 'OK', 188, 228, mrOk, nil).Default := True;
    AddButton(F, 'Cancel', 269, 228, mrCancel, nil).Cancel := True;
    DoShow;
    Result := F.ShowModal = mrOk;
    if Result then Chosen(FFont);
    DoClose;
  finally
    FFaces := nil;
    FStyles := nil;
    FSizes := nil;
    FStrike := nil;
    FUnder := nil;
    FColors := nil;
    FSample := nil;
    F.Free;
  end;
end;

{ ---- TFindDialog, TReplaceDialog ---- }

constructor TFindDialog.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FOptions := [frDown];
end;

destructor TFindDialog.Destroy;
begin
  FForm.Free;
  inherited Destroy;
end;

procedure TFindDialog.SetFindText(const Value: string);
begin
  FFindText := Value;
  if FFindEdit <> nil then FFindEdit.Text := Value;
end;

procedure TFindDialog.SetReplaceText(const Value: string);
begin
  FReplaceText := Value;
  if FReplaceEdit <> nil then FReplaceEdit.Text := Value;
end;

function TFindDialog.GetPosition: TPoint;
begin
  Result := Point(FLeft, FTop);
end;

procedure TFindDialog.SetPosition(const Value: TPoint);
begin
  FLeft := Value.X;
  FTop := Value.Y;
end;

procedure TFindDialog.MakeForm(Replace: Boolean);
var
  F: TForm;
  Gap, T: Integer;
begin
  if Replace then
  begin
    F := NewDialogForm('Replace', 352, 122);
    Gap := 80;
  end
  else
  begin
    F := NewDialogForm('Find', 352, 96);
    Gap := 72;
  end;
  FForm := F;
  F.OnClose := FormClose;
  AddLabel(F, 'Find what:', 8, 12);
  FFindEdit := TEdit.Create(F);
  Place(FFindEdit, F, Gap, 8, 262 - Gap, 21);
  T := 40;
  if Replace then
  begin
    AddLabel(F, 'Replace with:', 8, 40);
    FReplaceEdit := TEdit.Create(F);
    Place(FReplaceEdit, F, Gap, 36, 262 - Gap, 21);
    T := 68;
  end;
  FWholeWord := AddCheck(F, 'Match whole word only', 8, T, 150, False);
  FMatchCase := AddCheck(F, 'Match case', 8, T + 22, 150, False);
  AddButton(F, 'Find Next', 272, 8, mrNone, FindClick).Default := True;
  if Replace then
  begin
    AddButton(F, 'Replace', 272, 36, mrNone, ReplaceClick);
    AddButton(F, 'Replace All', 272, 64, mrNone, ReplaceAllClick);
    AddButton(F, 'Cancel', 272, 92, mrNone, CancelClick).Cancel := True;
  end
  else
  begin
    FDirection := TRadioGroup.Create(F);
    FDirection.Caption := 'Direction';
    FDirection.Columns := 2;
    FDirection.Items.Add('Up');
    FDirection.Items.Add('Down');
    Place(FDirection, F, 160, 34, 102, 44);
    AddButton(F, 'Cancel', 272, 36, mrNone, CancelClick).Cancel := True;
  end;
end;

procedure TFindDialog.TakeChoices(Flag: TFindOption);
begin
  FFindText := FFindEdit.Text;
  if FReplaceEdit <> nil then FReplaceText := FReplaceEdit.Text;
  FOptions := FOptions - [frFindNext, frReplace, frReplaceAll, frMatchCase, frWholeWord] + [Flag];
  if FMatchCase.Checked then Include(FOptions, frMatchCase);
  if FWholeWord.Checked then Include(FOptions, frWholeWord);
  if FDirection <> nil then
    if FDirection.ItemIndex = 0 then Exclude(FOptions, frDown) else Include(FOptions, frDown);
end;

procedure TFindDialog.FindClick(Sender: TObject);
begin
  TakeChoices(frFindNext);
  if Assigned(FOnFind) then FOnFind(Self);
end;

procedure TFindDialog.ReplaceClick(Sender: TObject);
begin
  TakeChoices(frReplace);
  if Assigned(FOnReplace) then FOnReplace(Self);
end;

procedure TFindDialog.ReplaceAllClick(Sender: TObject);
begin
  TakeChoices(frReplaceAll);
  if Assigned(FOnReplace) then FOnReplace(Self);
end;

procedure TFindDialog.CancelClick(Sender: TObject);
begin
  CloseDialog;
end;

{ Back or Cancel: the form hidden, OnClose }
procedure TFindDialog.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  Action := caHide;
  DoClose;
end;

procedure TFindDialog.CloseDialog;
begin
  if (FForm <> nil) and FForm.Visible then FForm.Close;
end;

function TFindDialog.Execute: Boolean;
begin
  if FForm = nil then MakeForm(Self is TReplaceDialog);
  FFindEdit.Text := FFindText;
  if FReplaceEdit <> nil then FReplaceEdit.Text := FReplaceText;
  FMatchCase.Checked := frMatchCase in FOptions;
  FMatchCase.Visible := not (frHideMatchCase in FOptions);
  FMatchCase.Enabled := not (frDisableMatchCase in FOptions);
  FWholeWord.Checked := frWholeWord in FOptions;
  FWholeWord.Visible := not (frHideWholeWord in FOptions);
  FWholeWord.Enabled := not (frDisableWholeWord in FOptions);
  if FDirection <> nil then
  begin
    FDirection.ItemIndex := Ord(frDown in FOptions);
    FDirection.Visible := not (frHideUpDown in FOptions);
    FDirection.Enabled := not (frDisableUpDown in FOptions);
  end;
  DoShow;
  FForm.Show;
  Result := True;
end;

function TReplaceDialog.Execute: Boolean;
begin
  Result := inherited Execute;
end;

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

initialization
  Saves := TList.Create;
end.
