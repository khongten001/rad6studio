# Android programs with D6 Studio

D6 Studio builds Android programs from Delphi 6 Pascal and Delphi 6's forms by itself: its own compiler turns the
program and its units into Android's bytecode, and D6 Studio writes and signs the package (`.apk`), installs it on a
device and debugs it there. It needs neither RAD Studio, nor Free Pascal, nor Android's SDK. D6 Studio's Setup installs
this file into Delphi 6's `Bin`; *Help ▸ Android Programs with D6 Studio* opens it.

> **Experimental.** This is a first version: what it builds may change from one version to the next, and the
> compiler does not take all of Delphi 6's Pascal (see [What is not available](#what-is-not-available)).

What D6 Studio is and how Setup installs it: [README.md](README.md). What its IDE adds to Delphi 6's:
[FEATURES.md](FEATURES.md). Building on a build server: [D6BUILD.md](D6BUILD.md).

D6 Studio also builds Android programs from C++Builder 6's C++ (a first version, a subset) - see
[C++ programs](#c-programs).

## What you need

- D6 Studio, installed by its Setup into your Delphi 6 (the Android runtime comes with it, as sources in Delphi 6's
  `Source\Android`).
- To run and debug: an Android device with Android 7.0 or later and *USB debugging* on (*Settings ▸ Developer
  options*), or an Android emulator, and Android's platform tools - `adb.exe` on the PATH or in the Android SDK's
  `platform-tools`. Building the package needs none of them.

## Your first program

1. *File ▸ New ▸ Other... ▸ Android Application*: a project with a form, phone-sized (360 x 640), whose target platform
   is Android.
2. Design the form with Delphi 6's components. The Components view and the palette offer only those the Android
   runtime has (below).
3. *Run* (F9): D6 Studio compiles the program, writes `<project>.apk` into the output folder, installs it on the device
   `adb` reaches and starts it under the debugger. The first time, the device asks you to allow USB debugging from this
   computer. *Run Without Debugging* starts it alone; *Compile* and *Build* only write the package.

Any program becomes an Android program when *Project ▸ Options ▸ Application ▸ Target platform* is Android. A console
program's `Writeln` lines show on the device's screen and in Android's log under the tag `D7`
(`adb logcat -s D7`).

## The project's options

*Project ▸ Options ▸ Android*:

| Option | What it is |
|---|---|
| Package name | The program's name on Android, such as `com.example.hello`: a device keeps one program of each name. |
| Label | The name under the program's icon (empty: the project's name). |
| Version code, Version name | The number a newer version must raise, and the version users see. |
| Minimum SDK, Target SDK | The oldest Android it installs on (24, Android 7.0, by default) and the one it is made for (35). |
| Theme | *Follow the device* (the default): light or dark as the phone's theme is, switching with it while the program runs; or always *Light* or *Dark*. |
| Debuggable | Lets a debugger attach: on by default, off for a release. |
| Permissions | What the program asks Android for, one a line: `android.permission.CAMERA` ... The runtime's units add those they need themselves: a program with sockets gets `android.permission.INTERNET`, one with `AndroidLocation` the location's. |
| Keystore | A PKCS #12 keystore (`.p12`, `.pfx`) whose RSA key signs a release; empty: D6 Studio's debug key, one per Windows user (`%LOCALAPPDATA%\D6Studio\Android\debug.key`) for every copy of D6 Studio and `d6build`, kept when D6 Studio is installed again - Android updates an installed program only with a package of the same key. |
| Also write an App Bundle (.aab) for Google Play | Each build writes `<project>.aab` beside the `.apk`, signed by the same key: the package Google Play takes. |

The launcher icon is the project's icon (*Project ▸ Options ▸ Application*). D6 Studio asks for the keystore's
password at the first build of a session and keeps it in memory only.

## Forms and controls

On the device the controls are Android's own views at the form's places, at their designed sizes, drawn in Material 3's
look - filled rounded buttons, outlined fields, Material's check boxes, radio buttons and drop-down arrows - in the
phone's own colours (Android 12 and later), their texts in the form's font.

**Light and dark.** A program follows the phone's theme (*Theme* on *Project ▸ Options ▸ Android*). In the dark theme
Delphi's system colours are dark - clBtnFace and clWindow Material's dark surfaces, clWindowText and clBtnText
light -, the frames, marks and buttons take Material's dark colours, and so do the title bar, the message boxes and the
menus. A colour of your own (clWhite, $00E0FFFF) stays as it is, so a form with colours of its own may want
*Theme* Light. A switch while the program runs keeps everything as it was - the forms, a dialog form, a message box
waiting for its answer - in the new colours, and tells OnSettingChange (below).

- TLabel, TButton, TEdit and TMemo (OnChange), TCheckBox, TRadioButton;
- TListBox (OnClick on a tap), TComboBox (Android's drop-down list: OnChange);
- TGroupBox, TRadioGroup, TPanel, TBevel;
- TImage (its picture goes into the package: BMP, PNG, JPEG, GIF, icon; its Canvas draws on its bitmap), TPaintBox (its
  OnPaint draws on its Canvas), TTimer, TApplicationEvents;
- TMainMenu (the menu of the screen's title bar) and TPopupMenu (shown by a long press on its control);
- ComCtrls' TPageControl with its TTabSheets (a tap on a tab: OnChanging, OnChange), TProgressBar, TTrackBar (a drag of
  its thumb: OnChange), TStatusBar (its Panels, or SimplePanel's SimpleText) and TListView in its report view (Columns
  and Items, a tap on a row: OnChange, OnSelectItem, OnClick) - Material's tabs, linear progress and slider, drawn where
  the designer has Windows' parts;
- TShape (in its Pen and Brush, as Delphi draws it), TSplitter (a drag sizes the control before it: OnCanResize,
  OnMoved), TScrollBox (its controls scroll when they reach past it);
- Buttons' TSpeedButton (Material's outlined button; Down, GroupIndex and AllowAllUp as in Delphi; Flat) and TBitBtn (a
  Kind's caption, ModalResult and Material icon, or its Glyph - the colour of its bottom left pixel transparent);
- ComCtrls' TUpDown (a tap on a half steps Position, held it repeats; its Associate edit shows it), TDateTimePicker (a
  tap opens Android's date or time dialog: OnChange; its Format in Windows' codes, else the short date or the time) and
  TTreeView (its Items from the form or added in code; a tap on a node's arrow expands or collapses it, on its row
  selects it; a drag scrolls it; Images);
- CheckLst's TCheckListBox (a tap on an item's check box changes it - OnClickCheck -, on its text chooses it; Checked,
  State with AllowGrayed), Grids' TStringGrid and TDrawGrid (a drag scrolls the cells past the fixed ones, a tap selects
  one - OnSelectCell -; with goEditing a tap on the selected cell edits it in an input box; OnDrawCell) and TImageList
  (its images taken from the form; Draw, GetBitmap - a speed button's Glyph -, AddMasked).

The designed form is what the device shows: the form and its controls are scaled together so that its width is the
screen's on every phone; a taller screen gives the form more height, which Align and Anchors use, and a form taller
than the screen scrolls. With AutoScroll on (Delphi's default) it scrolls far enough for every control, as on Windows:
controls below the form's client area, and those aligned to its bottom under them. The form's own controls aligned to
its top or bottom - a tool bar, a status bar - stay at the screen's edges while the rest scrolls between them (as long
as they take no more than half the screen's height). Turned sideways, the form fills the wider screen. Events and OnCreate work as in
Delphi; properties Android's views do not have are left out. Switching to another app and back keeps the form as it
was, and the program's block runs once, as on Windows, also when Android makes the program's window again. Save forms
as text, not binary. A new Android form keeps
the size of its client area (AutoScroll off), the width the device fills.

**Several forms and dialogs.** `Show` puts a form over the one before it, filling the screen at its own designed width;
a form whose `BorderStyle` is `bsDialog` floats instead, in a window of its own over the form beneath - its caption
above its client area, at the main form's scale, in its colour with round corners. Back closes the top form (`Close`:
`OnCloseQuery`, `OnClose`, then hidden or freed as its action says); Back on the main form ends the program.
`ShowModal` waits until `ModalResult` is set - by the form or by a button's `ModalResult` - and the form lets itself
close, and returns it; Back on a modal form answers `mrCancel`. A button's `Default` and `Cancel` take Enter and Esc of
a keyboard. `OnShow`, `OnHide`, `OnActivate` and `OnDeactivate` come as in Delphi 6. `MessageDlg`, `ShowMessage`,
`InputQuery`, `InputBox` and `Application.MessageBox` are Material alerts that wait for their answer, as Delphi 6's
(more than three buttons one under the other); Back answers Cancel, else No, else OK. `Application.Run` keeps the
program going after an exception an event lets out: `Application.OnException`, else its message in an error box, as
Delphi 6's. A modal form or dialog shown from `OnCreate` of the main form does not show: show it once the form is up
(a button, a timer).

**The application's events.** As a Windows program's: `Application.OnActivate` and `OnDeactivate` when the program
comes to the front and leaves it (another app, the home screen, the recent apps over it), `OnMinimize` and
`OnRestore` when it goes to the background and comes back - save your data in `OnDeactivate` or `OnMinimize`:
Android may end a program in the background -, and `OnSettingChange` with `Section` `'ImmersiveColorSet'` when the
phone's theme switches between light and dark, as Windows sends it. `Application.Active` tells whether the program is
in front. Drop a `TApplicationEvents` (`AppEvnts`) on a form to have them there, as many as you like, as in Delphi 6.

**Drawing.** A paint box's and a form's `OnPaint` draw on their `Canvas` (the form's under its controls), an image's
`Canvas` on its picture's bitmap, a `TBitmap`'s on itself: Delphi 6's `TCanvas` - `Pen`, `Brush`, `Font` (with its `Style`),
`MoveTo` / `LineTo`, `Rectangle`, `Ellipse`, `RoundRect`, `Polygon`, `Polyline`, `Arc`, `Pie`, `Chord`, `FillRect`,
`FrameRect`, `TextOut`, `TextRect`, `TextWidth` / `TextHeight` / `TextExtent`, `Draw`, `StretchDraw`, `CopyRect`,
`Pixels` and `ClipRect`. A control's canvas draws in the form's pixels, scaled with the form, smoothed (anti-aliased);
`Invalidate` or `Repaint` has the control painted again. Outside its `OnPaint` a paint box's canvas draws nothing, and its
`Pixels` read -1 (a bitmap's read its colours). A hatched brush fills as a solid one; `Pen.Mode` is not available.
`TBitmap.Handle` is Android's bitmap.

**Touch and keys.** A touch is the left mouse button: `OnMouseDown`, `OnMouseMove` and `OnMouseUp` of the control touched,
in its pixels, with `ssLeft` held while the finger is down. A control without taps of its own keeps the touch to its end,
as a Windows control keeps the mouse captured - its moves come to it past its edges, and the form does not scroll under
it -; a button's or a panel's taps still come as `OnClick`, after `OnMouseUp`. The keys of a keyboard attached to the
device are `OnKeyDown`, `OnKeyPress` and `OnKeyUp` of the control that has the focus - the form's own when none has it -,
with Windows' virtual keys (`VK_RETURN`, `VK_LEFT`, `Ord('A')` ...; `Windows` declares them), the shift state and the
characters Windows gives (Enter `#13`, Backspace `#8`, Ctrl+A `#1`); with `KeyPreview` the form has them first. Setting
`Key` to 0 or `#0` takes the key or the character, as in Delphi; a character changed in `OnKeyPress` is typed changed.
The characters typed into an edit or a memo with the soft keyboard come as `OnKeyPress` (a pasted text's too), without
`OnKeyDown` and `OnKeyUp`; `OnChange` follows every change of the text, typed or set. Enter stays in an edit, as in
Windows. Android's own keys - Back, the volume - are not passed to the program. Any of these events may show a box that
waits for its answer (`ShowMessage`, `MessageDlg`, `ShowModal`): they run once Android has handed the touch or the key
over, so Android does not take the program for one that no longer responds.

## The language

Delphi 6 Pascal: units, classes with virtual methods, properties and class references, interfaces, records, static
and dynamic arrays, open arrays and `array of const`, sets, strings, `Int64` and `Double`, exceptions, `with`, `case`,
overloads and default parameters, nested routines, events, `goto`, `SizeOf` with Delphi 6's sizes, and:

- **pointers** - `New`, `Dispose`, `P^`, `Pointer`, `@` of a variable, a parameter, an array's element, a field (`@R.X`,
  `@Obj.FCount`) or a property that reads one, `Inc` / `Dec`
  of a typed pointer, `@` of a routine for a procedural variable, an object kept as an `Integer` (`Integer(Obj)`,
  `TObject(I)`), `@S[I]` (a `PChar` over a copy of the string), System's `PInteger`, `PByte`, `PWord` and the rest;
- **memory read as another type** - a pointer to one type taken as a pointer to another (`PByte(@I)^`,
  `PInteger(@Bytes[0])^`, `PPair(@I)^.Hi := 7`, a `PChar` over bytes, an untyped `Pointer` as any typed pointer), and
  `absolute` over a variable of another type (`var DB: array[0..7] of Byte absolute D;`) or of one object type over
  another (`var Btn: TButton absolute Sender;`): read and written through Delphi 6's bytes, low byte first;
- **`PChar`**, indexed, added to, subtracted and compared, and SysUtils' `StrLen`, `StrCopy`, `StrPCopy`, `StrComp`,
  `StrPos` and the rest;
- **memory** - `GetMem`, `ReallocMem`, `AllocMem` and `FreeMem` for a typed pointer (a block of its type; a pointer to
  an array type gets that array), `FillChar`, `Move` and `CompareMem` on whole variables and ranges of arrays, between
  values of different types too, through Delphi 6's bytes (an `Integer` moved into a `Byte` array gives its four bytes,
  low byte first);
- **untyped `var` and `const` parameters** (`procedure Swap(var X, Y; Size: Integer)`), read by a typecast (`Integer(X)`)
  or `@X` - a dynamic array is passed as its variable, as in Delphi 6 (`SetLength(TIntArr(Arr), N)` reaches the
  caller's) -, and `TStream`'s `Read`, `Write`, `ReadBuffer` and `WriteBuffer` with Delphi 6's untyped buffers;
- **files** - text, typed and untyped files with Delphi 6's routines, `IOResult` under `{$I-}`, `EInOutError` under
  `{$I+}`; a typed file's records are laid out as Delphi 6 lays them out, so a data file written by a Windows program
  reads on the device;
- **variant records**, their variant part's fields overlaying one another at Delphi 6's offsets;
- **`Variant`** and `OleVariant` with Delphi 6's operators and conversions, `Null`, `Unassigned`, a `TDateTime` as
  `varDate`, variant arrays of one or more dimensions, and the `Variants` unit;
- **old-style `object` types** with an ancestor, methods, virtual methods and `inherited`, `TypeOf`, `New(P, Init)` and
  `Dispose(P, Done)`, laid out as Delphi 6 lays them out (`SizeOf`, typed files);
- **threads** - `TThread` (`Classes`) with `Execute`, `Terminate` / `Terminated`, `WaitFor`, `ReturnValue`, `Priority`,
  `OnTerminate`, `FreeOnTerminate`, `FatalException` and `Synchronize` - its method run on the main thread, by the
  main thread's message loop, or by `WaitFor` and `CheckSynchronize` while the main thread waits -, `threadvar`s (each
  thread its own, starting at 0, `''` or `nil`), `SyncObjs`' `TCriticalSection`, `TEvent` and `TSimpleEvent`, the
  `Interlocked` routines (atomic), `MainThreadID` and `GetCurrentThreadId`; a thread starts after its constructor
  (`AfterConstruction`), as in Delphi 6. A form's controls are used on the main thread only, through `Synchronize` from
  another one, as Delphi 6 asks - Android stops a program that touches its views from another thread.

A `string` is Android's: its characters are UTF-16. Memory is the garbage collector's: `Free` runs the destructor (your
code in it), the memory goes when nothing refers to it.

### What is not available

- `asm` (Android runs on ARM processors, Delphi 6's assembler is x86 code): keep a unit's assembler under
  `{$IFNDEF ANDROID}` with Pascal beside it;
- `exports`;
- the Windows API and the units over it (`Windows`' window, GDI and file functions, `Messages`, `ComObj` ...);
- arithmetic on a pointer turned into an integer (`Pointer(Integer(P) + 4)`): `Inc(P)` and `PChar` arithmetic do it.

`array of const` is a parameter's type only, as in Delphi 6.

The compiler stops at what it does not take, with the reason, at its place. While the active project is an Android
program the code editor warns of `asm` and `exports` as you type (*Tools ▸ Editor Options ▸
Inspections ▸ Android*).

### Unlike Delphi 6

- The operands of an expression are evaluated from the left; Delphi 6 evaluates first the one that takes more work
  (in `F - F * 10` the product). A call's arguments are evaluated in Delphi 6's order: those that call something from
  the last, then the variables and constants.
- `TThread.Suspend` cannot stop a running thread: it raises `EThread` (a thread created suspended starts with `Resume`).
- `PChar(S)` and `@S[I]` are copies of the string's characters: writing through them leaves the string as it was.
- A constant put into a Variant is a `varInteger` (Delphi 6 takes the smallest type that holds it).
- An `object` copied into a variable that was never constructed can call its virtual methods.
- An `Extended` field takes 8 bytes in a record's layout; `Readln` from the console reads the end of the file.
- A value read through a pointer to another type's memory is read when the pointer is dereferenced: kept, it is a copy.

## The runtime's units

A program uses D6 Studio's Android runtime, compiled with it from Delphi 6's `Source\Android`: `System`, `SysUtils`,
`Types`, `Classes`, `Contnrs`, `Math`, `StrUtils`, `DateUtils`, `IniFiles`, `Variants`, `SyncObjs`, `Graphics`, `Controls`,
`StdCtrls`, `ExtCtrls`, `Menus`, `Forms`, `Dialogs`, `AppEvnts`, `Buttons`, `CheckLst`, `Grids`, `ImgList`, `ScktComp`, Indy's `Id*` units, `Clipbrd`, `ShellAPI`, the device's `Android*` units (below), `AndroidApi` and `Windows` - `Sleep`, `MulDiv`, `InterlockedIncrement` and the
other `Interlocked` routines, `RGB` / `GetRValue`, `MakeLong` / `LoWord` / `HiWord`, `ZeroMemory` / `FillMemory` /
`CopyMemory` / `MoveMemory`, `QueryPerformanceCounter`, `OutputDebugString` (into Android's log, tag
`D7`) and Types' `TPoint` and `TRect`; `Messages` is empty, so that the uses clause the form designer writes compiles. A file name without a folder is in the program's own files folder.
`SysUtils`' `UpperCase`, `LowerCase`, `CompareText` and `SameText` change and compare ASCII's letters only, as Delphi 6's,
and its `Ansi` routines (`AnsiCompareText`, `AnsiCompareStr`, `AnsiUpperCase`, `AnsiSameText`, `AnsiQuotedStr`,
`AnsiPos` ...) go by the device's language, as by Windows': a `TStringList` sorts and finds by them. Code insight
reads these units for an Android project, not Delphi 6's.

A class of Android's own is declared with the directive `$JAVA` right before its type, its methods as Android names
them, and is then used as any class:

```pascal
type
  {$JAVA 'java/util/UUID'}
  JUUID = class(JObject)
  public
    class function randomUUID: JUUID;
  end;

procedure TForm1.Button1Click(Sender: TObject);
begin
  Label1.Caption := JUUID.randomUUID.toString;
end;
```

`AndroidApi.pas` declares those the runtime uses; code insight completes their members.

## Sockets

Delphi 6's socket components and Indy 9's TCP and UDP components work as on Windows, on Android's sockets; text goes
over the network in UTF-8.

- **ScktComp**: `TClientSocket` and `TServerSocket`. Non-blocking (the default), their events come as on Windows, in the
  same order - OnLookup, OnConnecting, OnConnect, OnWrite, OnRead whenever bytes came, OnDisconnect, OnError with
  WinSock's code (10061: refused, 10060: timed out, 11001: host not found) - and a server's OnClientConnect, OnAccept,
  OnClientRead and OnClientDisconnect; `Socket.SendText`, `ReceiveText`, `SendBuf`, `ReceiveBuf`, `SendStream`.
  Blocking, a client waits in `Open` and reads through a `TWinSocketStream`; a thread-blocking server serves each
  connection in a `TServerClientThread`, its OnClientRead synchronized, or in a thread class of the program's own
  (OnGetThread, `ClientExecute`). Delphi 6 does not put them on the palette by itself: install its `dclsockets60.bpl`
  (*Component ▸ Install Packages ▸ Add*, Delphi 6's `Bin`), as for a Windows program.
- **Indy**: `TIdTCPClient` (`Connect`, `ReadLn` with its time limit and `ReadLnTimedOut`, `WriteLn`, `ReadInteger` /
  `WriteInteger`, `ReadString`, `ReadStream` / `WriteStream`, `AllData`, `Disconnect`), `TIdTCPServer` (OnConnect,
  OnExecute again and again while a connection lasts and OnDisconnect, each connection in a thread of its own -
  `TIdPeerThread`, `ThreadClass` -; `Bindings`, `DefaultPort`, `Threads`, `MaxConnections`, OnException),
  `TIdUDPClient` (`Send`, `ReceiveString`) and `TIdUDPServer` (OnUDPRead; `ABinding.SendTo` answers), `GStack`'s
  `LocalAddress`, and the exceptions `EIdSocketError` (`LastError`), `EIdConnClosedGracefully`, `EIdReadTimeout`.
- A call that waits on the network - `Connect`, a blocking read, `ReadLn` - waits while the screen, the timers and
  other threads' `Synchronize` go on, as a `TIdAntiFreeze` makes it on Windows; a `TIdAntiFreeze` on a form is kept and
  has nothing to do. Writes are made at once.
- A host's addresses are tried in turn, its IPv4 ones first, as Windows does: a network without IPv6 still reaches a
  host that has both.
- The program asks Android for the network by itself: the units name the permission, and the build adds it.
- Not available: SSL, Indy's protocol components (HTTP, FTP, SMTP ...) and command handlers, intercepts.

An emulator reaches the PC at 10.0.2.2; a phone on USB reaches a server on the PC at 127.0.0.1 after
`adb reverse tcp:<port> tcp:<port>`.

## The device

Delphi 6's own units where it has them, the runtime's `Android*` units for the rest. Each unit asks Android for the
permissions it needs, so a program asks only for what it uses.

| Unit | What it gives |
|---|---|
| `Clipbrd` | `Clipboard.AsText`, `HasFormat(CF_TEXT)`, `Clear`: text only. |
| `ShellAPI` | `ShellExecute(Handle, 'open', 'https://...', nil, nil, SW_SHOWNORMAL)` opens an address with the app that takes it - a web page, `mailto:`, `tel:`, `geo:`; above 32 when one did. |
| `AndroidDevice` | `RequestPermission` / `RequestPermissions`: Android's prompt for the permissions the program lacks, the user's answer waited for (True: granted); `PermissionGranted`; `OpenURL`; `ShareText(Text, Title)` (the share sheet); `Vibrate(Milliseconds)`; `StartActivityAndWait(Intent, Data)`: another app's activity and its answer; `ApiLevel`. |
| `AndroidNotify` | `ShowNotification(Id, Title, Text)`: in the notification shade, a tap brings the program to the front; `CancelNotification`. On Android 13 and later the first one asks the user. |
| `AndroidLocation` | `TLocationSensor` (RAD Studio's name): `Active` asks for the location first, `OnLocationChanged(Sender, OldLocation, NewLocation)`, `Latitude`, `Longitude`, `Accuracy`, `Altitude`, `Speed`, `Bearing`, `Distance`. |
| `AndroidSensors` | `TMotionSensor` (`AccelerationX`, `Y`, `Z` in g), `TOrientationSensor` (`Azimuth`, `Pitch`, `Roll` in degrees), `TLightSensor` (`Lux`): `Active`, `Available`, `OnDataChanged`. |
| `AndroidCamera` | `TakePhoto(Bitmap)` (the camera app; the photo also stays in the device's pictures) and `PickPhoto(Bitmap)` (the photo picker, one photo at a tap): False when the user cancelled; the photo upright, at most `PhotoMaxSize` (2048) pixels on its longer side. |

The sensors and the location are objects you make, as any class: `TLocationSensor.Create(Self)`, then `Active := True`.
While a prompt or another app is in front, the call waits for the answer and the program's screen and timers go on.
A program that names `android.permission.CAMERA` itself must ask for it before `TakePhoto`; without it the camera app
needs no permission. In the emulator its extended controls set the location, the sensors and the camera's scene.

## Debugging

With *Integrated debugging* on (*Tools ▸ Debugger Options*), Run starts the program waiting for the debugger and
D6 Studio attaches through `adb`. Breakpoints with conditions, pass counts and actions, the steps, Pause, the call
stack, Local Variables, the Watch List, value tips and Evaluate/Modify work as for a Windows program (a pointer shows
as `->` and the value it points at, a variant record the fields of its variant part); with *Stop on
Delphi Exceptions* the debugger stops at each `raise` with Delphi's message; the Event Log shows the program's
`Writeln` lines; Program Reset ends it on the device. The CPU and FPU views, the Threads and Modules views, data and
address breakpoints and Edit and Continue are for Windows programs only.

## Building on a build server

```
d6build MyApp.dpr -platform Android
```

builds the package as the IDE does - and the App Bundle when the project asks for it. A release keystore's password
comes from the environment variable `D6BUILD_KEYSTORE_PASSWORD`. See [D6BUILD.md](D6BUILD.md).

## Releasing a program

1. Raise *Version code* (and *Version name*) on *Project ▸ Options ▸ Android*.
2. Turn *Debuggable* off.
3. Choose your *Keystore*: the debug key is for testing; a package you publish is signed by a key of your own, and
   every update must be signed by the same key as the version it replaces.
4. *Project ▸ Build*: `<project>.apk` in the output folder is the package to install or publish yourself.

### On Google Play

Google Play takes an App Bundle, not an `.apk`: check *Also write an App Bundle (.aab) for Google Play* on
*Project ▸ Options ▸ Android*, and *Project ▸ Build* writes `<project>.aab` beside the `.apk`. Sign it with a keystore of
your own - Google Play calls it your *upload key* - and leave *Play App Signing* on in the Play Console: Google signs the
packages it makes of the bundle with the program's own key, which it keeps. The build warns when the bundle is
debuggable or signed by the debug key, which Google Play refuses. Google Play also asks for a *Target SDK* of a recent
Android (35 by default). Google's `bundletool` makes and installs the packages of a bundle on your own device, to try
it before you upload it.

## C++ programs

D6 Studio also builds Android programs from C++Builder 6's C++, through a C++ front end of its own: it reads the C++
source, lowers it onto the same runtime the Pascal side uses, and puts it in the same package (`.apk`). C++ code and
Pascal units can even share one package. This is a first version: it takes a subset of C++Builder 6's C++ (below), and
what it does not take it stops at with the reason, at its place.

*File ▸ New ▸ Other... ▸ C++ Android Application* writes a C++Builder VCL project, as a Win32 one is: the project
source `<project>.cpp` is `int main()` with `Application->Initialize()`,
`Application->CreateForm(__classid(TForm1), &Form1)` and `Application->Run()` (`USEFORM("Unit1.cpp", Form1)` names the
form unit), and the form is the unit `Unit1.h` / `Unit1.cpp` / `Unit1.dfm`, at a phone's design size (360 x 640, no
AutoScroll). The form designer edits `Unit1`: a control dropped is a field in `Unit1.h` and an object in `Unit1.dfm`,
and a double click writes its handler into `Unit1.h` and `Unit1.cpp`. *Run*, *Compile* and *Build* work as for a Pascal
program - the build reads the project's files, the unsaved form and code included -, and *Run* stops at your C++
breakpoints under the debugger. A C++ program can also be a hand-written source whose `main()` builds its UI in code;
`Demos\AndroidDemoCpp` is one.

### The C++ it takes

- classes with single inheritance, access sections, constructors and destructors (`~T()`), `this`;
- `__property` / `__published` members, and properties that read and write through their `read` / `write` methods;
- **pure-virtual interfaces**: a member written `= 0` makes the class abstract and the member virtual - a derived class
  overrides it; a class that is `throw`n is made to extend `java.lang.Throwable`;
- pointers and references to classes - a class pointer **is** the object's reference (as in Java) - `new` / `delete`
  (the garbage collector frees a constructed object; `delete p` runs `~T()`), `*p` and `&x`;
- stack objects: `Foo f;` / `Foo f(args);` builds a real object; with a destructor it is destroyed at the end of its
  scope and on `return` (the return value is taken first);
- **struct and union values**: a `struct`/`union` is copied on a declaration (`P q = p;`), an assignment (`l.b = r;`),
  a parameter passed by value and a `return`; a struct's struct field is an object of its own, made with the class's
  constructor. A **class** by value is still a reference, so it is refused - pass a pointer instead;
- exceptions: `try` / `catch (T *e)` / `throw e`;
- `String` / `AnsiString` (joined with `+`, compared with `==` / `!=`), `char`, `wchar_t` (a `Char`), `bool`;
- **`Set<T>`**: a set of up to 32 values kept in an int - `s << v` inserts, `s >> v` removes, `s.Contains(v)` tests,
  `a + b` is the union, `a - b` the difference and `a * b` the intersection; and **`DynamicArray<T>`**: a Java array -
  `a.Length`, `a.High`, `a.Low`, `a[i]` (read and write), and `a.Length = n` resizes it, the old elements kept;
- enums (their names are constants); `const` member functions; fixed member operator overloads (`+ - * / % == != < > <= >=`
  returning a basic type) and `operator[]`;
- free functions; `if` / `while` / `do` / `for`; `break` / `continue` / `return`;
- forms: a `.dfm` becomes C++ that builds the same controls through the runtime (`_DfmLoad`), events included; a C++
  program can also build controls itself and read and set their properties.

### What it does not take

The compiler stops with the message, at the place (the `cppandroidlint` check reports the same messages):

- `asm is not supported on Android` - inline `__asm`;
- `exports is not supported on Android` - `__declspec(dllexport)` / `dllimport`;
- `The Windows API is not available on Android` - `#include <windows.h>`, `Winapi.*`, `WinMain`;
- `A pointer cannot be turned into an integer on Android` - `reinterpret_cast<int>` and the like;
- `Templates are not supported on Android yet` - `template <...>`, and so STL;
- `Message maps are not available on Android` - `BEGIN_MESSAGE_MAP`;
- multiple inheritance other than from interfaces, and passing a **class** by value (a struct or a union by value is a
  copy, so it is taken);
- `static arrays` (`T a[N]`); bitfields; SEH (`__try` / `__except`);
- the conditional operator (`a ? b : c`) and `switch`, which are not lowered yet.

### Unlike C++Builder 6

- A class pointer is the object's reference: `p->field` and `p.field` reach the same object, and two pointers to one
  object are equal; there is no arithmetic on an object pointer.
- `delete p` runs `p`'s destructor, then the garbage collector frees the memory; leaving a stack object's scope runs its
  destructor too (an exception, or `break` / `continue`, that leaves the scope does not in this first version).
- `String` is Android's (its characters are UTF-16), and `wchar_t` is a `Char`.

### Debugging a C++ program

*Run* starts the program and attaches the debugger: breakpoints, the steps, the call stack, Local Variables, the Watch
List, Evaluate/Modify with **C++ expressions** (`a.b`, `a->b`, `a[i]`, arithmetic, casts, string `==`), and stopping at a
caught `throw` all work; the Event Log shows the program's output. A C++ *Run* starts the program normally and attaches
to it, so a breakpoint stops in code that runs after the start (an event handler, a timer); code that has already run
during startup is past. The CPU and FPU views are for Windows programs only.
