# D6 Studio release notes

What changed in each version of D6 Studio: the IDE and its experts, the modernized RTL/VCL that
Setup patches into Delphi 6, and Setup itself. The newest version comes first. The version is the
one *Help ▸ About* shows and the setup's file name carries.

Each version lists its changes under *Added*, *Changed*, *Fixed* and *Removed*, grouped by the part
and the topic they concern. What D6 Studio's IDE has that Delphi 6's does not is in
[FEATURES.md](source/FEATURES.md), the modernized RTL/VCL in [MODERNIZATION.md](source/MODERNIZATION.md), and
installing in [README.md](source/README.md).

## [Unreleased]

## [2.2.2.3]

> **Quieter hints, cleaner completion.** The parameter hint marks the current parameter on a plain highlighted
> background, completion no longer offers Delphi's CLX names outside CLX projects, and the Object Inspector shows its
> scroll bar only when its rows do not fit.

### Changed

- **Code editor**
  - Parameter hints: the current parameter is on a highlighted background with no frame, and only when the routine has
    more than one parameter.
- **Form designer**
  - Object Inspector: its scroll bar shows only while the properties or events do not fit, and the values get its room
    otherwise.

### Fixed

- **Code editor**
  - Completion no longer offers the names of Delphi 6's CLX units (QForms, QGraphics, Qt ...) outside CLX projects.

## [2.2.2.2]

> **Experts no longer open every unit.** Opening a project or package no longer opens all of its units in the editor
> when an expert asks for their modules, and a project source changed while it is not open gets no tab until it is shown.

### Fixed

- **IDE**
  - Opening a project or package no longer opens all of its units in the editor when an expert asks for their modules
    (Devart's DataSet Manager does it for every project opened).
  - A project source changed while it is not open (a unit added or removed) gets no tab until you show it.

## [2.2.2.1]

> **Text that lines up.** The Form Designer's snap lines now align a control with the text of the Material controls and
> the Windows 11 components, as with Delphi 6's own. The AI Assistant knows the newest models and keeps your own list of
> them current, and a form that starts maximized keeps its controls' anchors.

### Changed

- **IDE**
  - Project ▸ Options: the Android pages can be set for a project of any platform, not only once it targets Android.
- **Form designer**
  - Snap lines: a moved control also snaps onto the text baseline of the Material controls and the Windows 11
    components, and onto where their text begins. A Material control of your own gives the first text its `Paint`
    writes (or its edit, `TextLineControl`); a control of any package can answer the message `D6Studio.TextLine`.
- **Experts**
  - AI Assistant
    - The list of models brought up to date: OpenAI's GPT-6.3 Astra, the default for OpenAI and OpenRouter, in place
      of GPT-6.2 Astra; Qwen 4 and Qwen 3.8 for OpenRouter, Ollama and LM Studio, GLM 5.4, Devstral Small 2 and Kimi
      K3.1 Pro in Ollama's cloud.
    - Your own list of providers and models takes the changes of a newer version's list - new models and providers,
      removed ones, new defaults and prices - and keeps what you changed; a message box says what came in.
- **Components**
  - Windows 11 components: their line of text for D6 Studio's snap lines - the first text a control draws, a header
    above a field left out (`wtAside`); `TW11Control.TextLine` and `TW11PaintEngine.TextBaseline` for controls and
    engines of your own.

### Fixed

- **IDE**
  - Environment Options ▸ Palette: the components' list follows a column of its header resized, and a text too long
    for its column ends with an ellipsis instead of running into the next one.
  - Menus of experts drawn in the XP style (Devart's DataSet Manager's) open at once instead of painting item after
    item.
- **RTL/VCL**
  - A form that starts maximized (`WindowState = wsMaximized`) keeps its controls' anchors, also on panels aligned to
    its edges: a control anchored right or bottom follows the form's edge when maximized and is back in place when
    restored. Such a form restores to the size and place it has when it opens normal, also on a scaled monitor.

## [2.2.2.0]

> **The Android runtime, further.** Android programs keep their data in SQLite through ADO's components and the
> data-aware controls, fetch and post over http:// and https:// with Indy, read and write XML, use interfaces, actions,
> frames, tool bars, tab and header controls, rich and masked edits, the common dialogs, a media player and a web
> browser; they speak, work in the background, talk over Bluetooth and read NFC tags, and take a place in Android's
> share sheet. *Run* goes to the device or emulator you choose, a *Logcat* view shows its log, *Run | Apply Form
> Changes* gives the running program what you change on its forms, and the *Crash Reports* window reads the programs'
> exception reports back. Material 3's controls are Delphi 6's to design with - a palette page of their own, drawn in
> the form designer as on the phone.

### Added

- **IDE**
  - Android programs:
    - databases - Delphi 6's ADO components (TADOConnection, TADOTable, TADOQuery, TADODataSet, TADOCommand) on
      Android's SQLite: fields - persistent, calculated and lookup -, Locate, Lookup, filters, bookmarks, parameters,
      transactions and master-detail;
    - the data-aware controls - TDBEdit, TDBText, TDBMemo, TDBCheckBox, TDBComboBox, TDBListBox, TDBRadioGroup,
      TDBImage, TDBLookupComboBox, TDBNavigator and TDBGrid -, each as its plain control looks, a grid with its
      columns and goRowSelect;
    - HTTP and HTTPS - Indy's TIdHTTP with Get, Post (form fields, streams and multipart forms), Put and Head, its
      request's and response's headers, redirects, cookies, Basic authentication and a proxy; https:// on Android's own
      TLS and certificates; TIdURI and the MIME coders; TIdSSLIOHandlerSocket for Indy's TCP clients, at Connect or
      later (STARTTLS);
    - XML - XMLIntf's and XMLDoc's TXMLDocument, LoadXMLDocument, LoadXMLData and NewXMLDocument: nodes, attributes,
      values, namespaces, auto-created nodes and indents, files written as MSXML writes them;
    - interfaces - IInterface, TInterfacedObject, Supports, `as` and a type for a TGUID -; Val, FreeAndNil, sLineBreak;
    - actions - TActionList and TAction for controls and menu items: caption, enabled, visible, hint and checked from
      the action, OnExecute, OnUpdate while the program is idle, AutoCheck; Application.OnIdle;
    - frames - TFrame inline in a form, the form's properties and events over the frame's, or made in code -;
    - TScrollBar, TStaticText, TLabeledEdit and TColorBox; a label's Alignment and Layout; hints as Android's tooltips;
    - TToolBar and TToolButton, TTabControl, THeaderControl, TMonthCalendar, TRichEdit (the selection's colour, font,
      size and style; FindText), TMaskEdit and FormatMaskText, TValueListEditor; an edit's SelStart, SelLength,
      SelText and clipboard methods;
    - the common dialogs - TOpenDialog and TSaveDialog on Android's document picker, TColorDialog, TFontDialog,
      TFindDialog and TReplaceDialog -; TMediaPlayer with sounds and videos, a video in its Display; TForm.CreateNew;
    - TWebBrowser on Android's WebView: Navigate, Back and Forward, Refresh, Stop, the page's address and title, and its
      navigation, title, progress and command-state events;
    - the device - AndroidShare's place in Android's share sheet, AndroidSpeech's Speak and TTextToSpeech,
      AndroidService's StartBackgroundWork, AndroidBluetooth's paired devices and a serial connection, AndroidNfc's tags
      -; each unit adds the permissions it needs;
    - Android libraries - a library whose target platform is Android builds an `.aar` whose exports an app made with
      Android Studio calls as a class's static methods; *File | New | Other...* has *Android Library*;
    - *Run | Android Device*: the device or emulator a Run goes to, among those attached, else the one
      `ANDROID_SERIAL` names; *View | Debug Windows | Logcat*: the device's log while the view is shown, the program's
      own rows or all, Pause, Clear, Copy;
    - *Run | Apply Form Changes* (Shift+Alt+F10): the program running on the device gets what you changed on its forms,
      its state kept, without a new package - a change that needs a new package offers a new Run.
  - Material controls, on the palette page *Material Controls*: TSwitch, TSlider, TTextField, TSearchBar, TCard,
    TChip, TChipGroup, TSegmentedButton, TFloatingActionButton, TCircularProgress, TMaterialList, TBadge,
    TBottomNavigation, TTabBar, TBottomSheet, TAppBar, TSnackbar, TNavigationDrawer, TMaterialDatePicker and
    TMaterialTimePicker, and actions for the switch, the chips and the floating action button; drawn in Material 3 on
    the device, in the form designer and in Windows programs alike; TAppBar for a form's top app bar, a drawer
    following a drag, the phone's own date and time pickers; controls of your own on TMaterialControl, TMaterialComponent,
    TMaterialEditControl, TMaterialChoice and TSheetMotion.
  - Exception reports: *View | Analysis Windows | Crash Reports* reads a project's reports - the same crash's grouped,
    the report files opened or dropped - and names the frames a report left unnamed from the map each build keeps in a
    build archive.
  - *Project | Options | Android* on two pages, *General* and *Appearance* - its *Theme*, the top app bar's colours,
    shadow and title, and *Controls*: *The device's* shows buttons, edits, check boxes, radio buttons, combo boxes and
    date pickers in the device's own look, *As designed* keeps the form's;
  - *File | New*: *Windows Application*, then *Android Application*, each with an icon of its platform; *File | New |
    Frame* with the form's icon; *File | Reopen | Clear Recent Items*, and an entry whose file is gone is taken off the
    list when it is chosen; *Help | Android Programs*.
- **Debugger**
  - Android programs: the Threads view - every thread with its Java name, what it does and its place - and data
    breakpoints on a global variable or an object's field.
- **Experts**
  - The AI assistant reads the Android guide before it writes an Android program's code, and the device's log after a
    Run - the program's exceptions and output.
- **Demos**
  - Android demos, seven more programs and an Android library, one feature each: DatabaseDemo, ActionsDemo, NotesDemo,
    MediaDemo, WebDemo, LibraryDemo and MaterialDemo - the Material controls' task list -; FormsDemo puts a frame on
    its form twice, DeviceDemo speaks, works in the background, lists Bluetooth's paired devices and reads NFC tags,
    SocketsDemo fetches a page with TIdHTTP.
  - Setup installs every demo under Delphi 6's `Demos\D6Studio` - `ModernDemo`, `OtaDemo`, `AndroidDemo` (the Android
    demos, `Demos\AndroidDemos` before) and `W11Demo` - and removes the folders an earlier version put straight in
    `Demos`.
- **Setup**
  - The Material controls' packages, their palette page and their units on the library path, and Roboto, Android's
    typeface, which a Material control whose font is a raster font draws its text in on Windows.

### Changed

- **IDE**
  - Run goes to the Android device or emulator chosen in *Run | Android Device*.
  - The Android guide is *Help | Android Programs*, and also a book of D6 Studio's help, *Android programs*.
  - An Android form shows no form positioner.
- **Form designer**
  - Zoom: a selection or a step of a drag on a zoomed form paints again only what moved.
- **Demos**
  - DeviceDemo's *Speak the text*, its background work and its *Connect* page; FormsDemo's frame; SocketsDemo's web page
    over http:// and https:// with TIdHTTP; MaterialDemo's tasks in a Material list, with a search bar, a bottom sheet
    and the date and time pickers.

### Fixed

- **IDE**
  - Android programs:
    - text drawn on a canvas is as wide as its font;
    - a record given to an `out` parameter, `(X).Method` given as an argument, a property read alone as a statement,
      `X as T`, a string constant given to an untyped parameter, and a virtual constructor called through a class
      reference now run as in Delphi 6;
    - StrToInt, StrToIntDef, StrToInt64 and StrToInt64Def take `$` and `0x` hexadecimal numbers; BoolToStr gives -1
      and 0; a Writeln of CR LF writes one line break;
    - Java's own errors reach `on E: Exception` as Delphi 6's exceptions, and TCollection.GetItem is protected, as in
      Delphi 6;
    - a dialog form shown with Show no longer keeps the form beneath from being used; a font made regular again is no
      longer bold; Courier New and Times New Roman draw in the device's monospaced and serif faces;
    - a page control whose sheets all hide their tabs shows no tab row; a control whose class name ends in *Field* is no
      longer taken for a dataset's field;
    - a program that uses the location no longer asks for the vibrate permission.
  - Error Insight in Android programs reports undeclared names in every unit, with the quick fix that adds the runtime
    unit declaring them; override markers no longer freeze the IDE on a class that overrides a Java method.
  - Object Inspector: its scroll bar after a component is chosen; a package without project options of its own always
    builds for Windows.
- **Form designer**
  - Snap lines: a quick drag of a control on a page control's page leaves none of them on it.
- **Material controls**
  - Drawn as on the phone: smooth shapes and icons, Android's text sizes, the same picture at every DPI, no frame cut
    at a control's edge, and no grey box of another on a page control's page.


## [2.1.0.0]

> **Android programs grow up.** They draw on a canvas, take touches and keys, run threads, show several forms, dialogs
> and message boxes that wait for their answer, and have ComCtrls' controls, speed and bitmap buttons, tree views, grids,
> check list boxes, date pickers, splitters and scroll boxes - in the designer's places and Material 3's look. They talk
> over the network with Delphi 6's socket components and Indy's TCP and UDP clients and servers, use the device - its
> clipboard, notifications, sensors, location, camera and photos, the share sheet, Android's permission prompts -,
> follow the device's light or dark theme, get the application's events, and build the App Bundle Google Play takes.
>
> **Android demos.** Nine programs, one feature each, in the project group `AndroidDemos.bpg`: Setup installs them into
> Delphi 6's `Demos\AndroidDemos`, a folder each - `Controls`, `ComCtrls`, `Canvas`, `Threads`, `Forms`, `Scrolling`,
> `MoreControls`, `Sockets` and `Device`. Open the group, make a program the active project and run it on a phone or an
> emulator; the folder's `README.md` tells what to try in each.

### Added

- **IDE**
  - Android programs:
    - drawing - TPaintBox and a form's OnPaint on their Canvas, TImage.Canvas, TBitmap with its Canvas; Delphi 6's
      TCanvas with its pen, brush and font (bold, italic, underline, strike-out), lines, shapes, arcs, text, bitmaps and
      pixels, scaled with the form;
    - touch and keys - OnMouseDown, OnMouseMove and OnMouseUp from touches, OnKeyDown, OnKeyPress and OnKeyUp from a
      keyboard with Windows' virtual keys, the form's KeyPreview, TEdit's and TMemo's OnChange; any of them may show a
      message box that waits for its answer;
    - threads - TThread with Synchronize, OnTerminate, FreeOnTerminate and FatalException, threadvar, SyncObjs'
      TCriticalSection, TEvent and TSimpleEvent, atomic Interlocked routines; the debugger stops in a thread's code and
      shows its threadvars;
    - SysUtils' Ansi string routines (AnsiCompareText, AnsiUpperCase, AnsiSameText, AnsiQuotedStr ...) by the device's
      language;
    - several forms - one over the other, dialog forms floating -, ShowModal with ModalResult, OnCloseQuery and
      OnClose, MessageDlg, InputQuery, InputBox and Application.MessageBox that wait for their answer, Back closing the
      top form, Application.OnException;
    - ComCtrls: TPageControl with its tab sheets, TProgressBar, TTrackBar, TStatusBar with its panels and TListView in
      its report view, in Material 3's look; collections and list view items read from the form;
    - a form's own controls aligned to its top or bottom - a tool bar, a status bar - stay at the screen's edges while
      the rest of the form scrolls between them;
    - App Bundle: *Project ▸ Options ▸ Android* writes the `.aab` Google Play takes beside the package, signed by the
      same key;
    - dark theme - the program follows the device's light or dark theme, also while it runs, or keeps the one *Project ▸
      Options ▸ Android ▸ Theme* asks for; Delphi's system colours and Material's are dark in it;
    - the application's events - Application.OnActivate, OnDeactivate, OnMinimize, OnRestore and OnSettingChange when
      the program comes to the front, goes to the background or the theme switches; TApplicationEvents;
    - more controls - TShape, TSplitter, TScrollBox, TSpeedButton and TBitBtn, TUpDown, TDateTimePicker with Android's
      date and time dialogs, TTreeView, TCheckListBox, TStringGrid and TDrawGrid, TImageList - in the designer's places
      and Material 3's look; Delphi 6's colour constants clSkyBlue, clMoneyGreen, clCream, clMedGray and the 3D colours;
    - sockets - ScktComp's TClientSocket and TServerSocket (non-blocking with their events, blocking with
      TWinSocketStream, thread-blocking servers) and Indy's TIdTCPClient, TIdTCPServer, TIdUDPClient and TIdUDPServer; a
      call that waits on the network leaves the screen going; a program that uses them is given the network permission;
    - the device - Clipbrd's Clipboard and ShellAPI's ShellExecute as in Delphi 6; AndroidDevice's permission prompts that
      wait for the user's answer, OpenURL, ShareText and Vibrate; AndroidNotify's notifications; AndroidLocation's
      TLocationSensor; AndroidSensors' TMotionSensor, TOrientationSensor and TLightSensor; AndroidCamera's TakePhoto and
      PickPhoto; each unit asks for the permissions it needs.
- **Demos**
  - Android demos, a project group of nine programs in place of AndroidDemo, one feature each:
    - ControlsDemo: the standard controls, menus, a timer;
    - ComCtrlsDemo: page control, list view, track bar, progress bar, status bar;
    - CanvasDemo: a sketch pad drawn with the finger, the canvas' shapes, the keyboard's keys;
    - ThreadsDemo: worker threads with Synchronize, a critical section and an event;
    - FormsDemo: several forms, a dialog form shown modally, the message and input boxes, the application's events;
    - ScrollingDemo: a tall form scrolling between its tool bar and status bar;
    - MoreControlsDemo: speed and bitmap buttons, a to-do list, a tree with images, date and time pickers, an up-down
      control, an editable grid, a splitter, shapes in a scroll box;
    - SocketsDemo: a chat between devices with the socket components, a web page's headers read with Indy;
    - DeviceDemo: the clipboard, a web page, sharing, vibration, a notification, the sensors, the location, a photo.

### Changed

- **IDE**
  - Android programs:
    - ShowMessage waits for its answer, as in Delphi 6;
    - the debug key is one per Windows user, `%LOCALAPPDATA%\D6Studio\Android\debug.key`, for every copy of D6 Studio
      and d6build, and kept when D6 Studio is installed again - Setup keeps an earlier version's key there -, so a build
      updates the program installed on a device.
  - Manifest: a hand-written manifest in the project's `.res` that declares only what Project | Options | Application
    sets, and nothing the options would drop, is replaced by the options' at the next compile, so Target Windows
    (UTF-8) applies to older projects.
- **Form designer**
  - Zoom: each form keeps its zoom and scroll position when it is closed and opened again, shown as text and back, or
    reloaded; the project desktop keeps them for the next session.
- **RTL/VCL**
  - Packages and programs with run-time packages built on the patched Delphi 6 also load in Delphi 6 without the
    patch, unless they call the modernized RTL/VCL's new routines.

### Fixed

- **IDE**
  - DLL experts that choose what they load by the IDE's version read Delphi 6's: CnWizards 1.8 loads through its
    `CnWizLoader.dll`.
  - Android programs:
    - the form stays on the screen after switching to another app and back, and when Android makes its window again;
    - an exception an event lets out is shown and the program goes on, as in Delphi 6;
    - a form with AutoScroll scrolls to every control, also those below its client area, as on Windows;
    - a form saved scrolled in the designer keeps its controls' places;
    - a check box's or radio button's text is centred on its mark, as in the designer;
    - a tap in an edit after its text puts the cursor at the text's end;
    - an & in a caption marks its shortcut and is not shown, as in Delphi 6;
    - controls aligned in a panel or a group box stay inside its bevel or under its caption, in Delphi 6's order;
    - a unit the program names with its file (`Unit2 in 'folder\Unit2.pas'`) is compiled from that file;
    - a call that leaves out an argument of a routine declared in another unit takes the default value;
    - a method declared overload leaves its ancestors' methods of the name callable;
    - a call of a class's static method no longer runs a descendant's method of the same name, which only hides it;
    - a property redeclared to change its visibility keeps its index;
    - a string's character passed to an untyped parameter (`Stream.Read(S[1], N)`) reads into the string;
    - Format, FloatToStr and FormatFloat show a NaN and the infinities as NAN, INF and -INF, as Delphi 6 does;
    - a procedural variable named alone as a statement is called;
    - a class method calls its class's class methods by their names;
    - a procedure given for a procedural parameter of an overloaded routine is taken;
    - a call's arguments are evaluated in Delphi 6's order;
    - a property named Index compiles;
    - comparing a set with a set of variables (`S = [X]`) runs;
    - SetLength gives a dynamic array's new records and strings their empty values;
    - an on clause of a class derived from a Java exception catches it;
    - a string constant passed to a method of Android's own is no longer nil;
    - UpperCase, LowerCase, CompareText and SameText change and compare ASCII's letters only, and TStringList sorts by
      the language, as in Delphi 6;
    - an error before the program's units start is reported;
    - the debugger reports an exception raised in an event handler at its own line;
    - the debugger shows a program's global variables in its classes' methods, and a global variable whose address is
      taken with its value.
- **Form designer**
  - A form taller or wider than the screen keeps its designed size, the design area scrolling to show it, instead of
    being cut to the screen's size when it opens - an Android form lost its bottom on the device.
  - The scroll bars of a form shorter or narrower than its controls scroll it, as in Delphi 6.

## [2.0.0.0]

A version-only release: the content is exactly 1.9.6.0's (below), with no functional change. The number
moves to 2.0.0.0 because RAD Studio's C++ page now builds Android too, so the family - d7studio, D6 Studio
and RAD Studio - is on one version again, and 2.0.0.0 means "Android for the whole family", as 1.9.6.0 said
it would.

## [1.9.6.0] - 2026-12-13

> **Note on the version number.** This release carries the Android support that d7studio 2.0.0.0
> has, and for Delphi it is complete. It stays on the 1.9.6.x line, below 2.0.0.0, until the C++
> front end (RAD Studio's C++ page) is finished too, so that 2.0.0.0 keeps meaning "Android for
> the whole family" rather than "Android for Delphi only".

> **Experimental: Android programs.** D6 Studio now builds Delphi 6 Pascal and its forms into Android programs with a
> compiler of its own, and runs and debugs them on the device - no RAD Studio, Free Pascal or Android SDK needed. This is
> a first version: the compiler does not take all of Delphi 6's Pascal yet (`asm` and the Windows API
> among it - the code inspections warn of `asm` as you type), and what it builds may change from one version to the next.

### Added

- **IDE**
  - Android programs:
    - *File | New | Other | Android Application*; Run installs the package on the device `adb` reaches and starts it.
    - *Project | Options | Application | Target platform* Android: D6 Studio's own compiler builds Delphi 6 Pascal into
      a signed `.apk` - no RAD Studio, Free Pascal or Android SDK; forms of Delphi 6's components run as Android's views
      (labels, buttons, edits, memos, check and radio buttons, radio groups, list and combo boxes, group boxes, panels,
      bevels, images, timers, main and popup menus; Align and Anchors), each text, mark and frame where the designer
      draws it, in Material 3's look and the phone's own colours.
    - *Project | Options | Android*: package name, label, versions, SDK levels, permissions, a release keystore.
    - The Android runtime: `System`, `SysUtils`, `Types`, `Classes`, `Contnrs`, `Math`, `StrUtils`, `DateUtils`,
      `IniFiles`, `Graphics`, `Controls`, `StdCtrls`, `ExtCtrls`, `Menus`, `Forms`, `Dialogs`.
    - The Components view and the palette offer only the Android runtime's components for an Android project's forms.
    - Code insight on the Android runtime: the Java classes' members complete; unused-unit hints leave the runtime's
      units alone.
    - *Editor Options | Inspections | Android*: warnings, as you type, of what the Android compiler refuses - `asm`,
      `exports` - in its own words.
    - Delphi 6's Pascal on Android: `goto` and labels, a routine's own types and typed constants, `SizeOf`, set subsets,
      `var` parameters of method pointers, classes derived from Java classes, pointers (`New`, `P^`, `@`, `PChar` and
      SysUtils' `Str*` routines, `Inc` of a typed pointer, `absolute`, `Integer(Obj)` and back, `@` of fields, memory read
      as another type - `PByte(@I)^`, `absolute` over another type), `GetMem` /
      `FreeMem` for typed pointers, `FillChar`, `Move` and `CompareMem` through Delphi 6's bytes, untyped `var` / `const`
      parameters and the streams' untyped buffers, `Windows`' routines that need no Windows (`MulDiv`, `RGB`, `Sleep` ...),
      `Variant` with the `Variants` unit (`varDate`, arrays of several dimensions),
      `object` types (`TypeOf`, `New(P, Init)`), text, typed and untyped files (`IOResult`, `EInOutError`), variant
      records - records in Delphi 6's layout.
    - *Help | Android Programs with D6 Studio*: the guide to Android programs - the first program, forms, the language, debugging,
      releasing; Setup installs it with a Start menu entry.
    - d6build: `-platform Android`.
- **Debugger**
  - Android programs debugged on the device: breakpoints with conditions, pass counts and actions, steps, Pause, the call
    stack, local variables, watches, Evaluate/Modify and changed values, a pointer with the value it points at, a variant
    record's variant fields, stops at exceptions; the program's `Writeln` lines in the Event Log.
- **Experts**
  - AI Assistant: Android programs - compiled by D6 Studio's Android compiler, built into their package, run on the
    device (under the debugger too); its units looked up in the Android runtime.
- **Setup**
  - The Android runtime's units into Delphi 6's `Source\Android`.
- **Demos**
  - AndroidDemo: an Android program showing every control of the Android runtime - buttons, text, choices, lists, a
    radio group, a panel, a timer, menus; Setup installs it into Delphi 6's `Demos\AndroidDemo`.

### Fixed

- **Code editor**
  - Error Insight: `New(P, Init)` and `Dispose(P, Done)` no longer report the constructor or destructor as undeclared.

## [1.9.5.5] - 2026-12-13

### Fixed

- **Form designer**
  - The scroll bars of a list view without a border are no longer black when the form is shown.

## [1.9.5.4] - 2026-12-12

### Fixed

- **Form designer**
  - An OpenGL control on a designed form is no longer black until it is moved.
  - A form's *BorderWidth* shows as on the running program: a band in the form's colour inside the frame, under the
    menu bar, instead of a taller title bar.

## [1.9.5.3] - 2026-12-11

### Changed

- **Start-up screen**
  - The start-up picture is 450 x 300, as D6 Studio's; the copyright is at its bottom right and the
    package loading at its bottom left.

## [1.9.5.2] - 2026-12-11

### Added

- **Code editor**
  - Inline completion: an *Inline completion* check box on Editor Options' Code Insight page turns it on or off.
- **Experts**
  - AI Assistant:
    - Inline completion in Delphi 6's and RAD Studio's code editors too (Settings, *Inline completion*): the suggestion in grey at the
      end of the line or on the new line after Enter, Tab puts it in, Ctrl+Right its next word, Alt+] / Alt+[ other suggestions, Alt+\ asks at once;
      the most similar code of the other open files goes with each request, as in D6 Studio.
    - New tools *list_ide_commands* and *run_ide_command* - every command of the IDE's menus and windows,
      the IDE's own and those of installed packages and experts, listed with the module it comes from, and run when you
      allow it (a new kind of approval, *IDE commands*).

### Changed

- **Code editor**
  - Inline completion: the status bar says *Inline completion on* or *off* (a click turns it on or off) and Alt+\ asks at once;
    the Search menu's two items for it are gone; typing what a suggestion goes on with keeps it while it is still arriving;
    a suggestion's lines are kept within the editor's right margin.

### Fixed

- **Experts**
  - AI Assistant: inline completion no longer shows a model's reasoning before the code, or its answer that nothing fits,
    as the suggestion.

## [1.9.5.1] - 2026-12-11

### Added

- **Experts**
  - AI Assistant: new tool *program_input* - it plays the running program as a user would: keys, typed text, clicks,
    drags and the mouse wheel, then takes the window's picture. Without touching your mouse and keyboard, or with them
    for a program that reads them directly.

### Changed

- **Experts**
  - AI Assistant:
    - Shows each change where it makes it: the code editor at the changed line, the Form Designer for a form.
    - Puts a form's controls on the form in the Form Designer rather than creating them in code, unless you ask for
      code.

### Fixed

- **Experts**
  - AI Assistant: *form_screenshot* in Delphi 6 and D6 Studio shows the form's buttons, check boxes, combo boxes and
    edits as the Form Designer does; they were missing from the picture.

## [1.9.5.0] - 2026-12-11

### Added

- **Experts**
  - AI Assistant:
    - After a chat's first answer its model writes a short title for it, which *Chats* lists; *Chats ▸ Rename This
      Chat...* gives it your own, *Chats ▸ Regenerate Title* asks the model again.
    - Opening a project, or making another one active, shows its last chat, or a new chat when it has none.
    - With no project open, a new chat offers your recent chats (opening one opens its project too) and the creation
      of a VCL application, a console application or a package; with a project open, the project's chats above the
      suggestions.
    - *Chats* lists the pinned chats, the active project's, then the others by day (Today, Yesterday, This week,
      Older); *Pin This Chat*, *Follow the Active Project* (on by default) and *Delete Old Chats...*.
    - The window's caption shows the chat's title; following a project, the transcript says which chat it opened.
    - New tools: *list_packages* (the installed design packages and their components), *find_component* (a
      component's unit, source, package and ancestors) and *find_unit* (a unit's source on the search, library and
      browsing paths); *search_code* searches the library path.

### Changed

- **Experts**
  - AI Assistant: its window first opens wider (826 pixels), so the welcome's lines and buttons fit.

## [1.9.4.2] - 2026-12-11

### Changed

- **IDE**
  - Target Windows: a project made by Delphi 6 keeps the system code page (*Windows Vista or later*) until you choose
    otherwise; new projects are still *Windows 10 1903 or later (UTF-8 code page)*, now written into their options.
- **Components**
  - Windows 11 components: the packages have a file name of their own - `W11Components60.bpl` and
    `dclW11Components60.bpl`; a program built with run-time packages ships `W11Components60.bpl`; Setup replaces the
    old files on an update.
- **RTL/VCL**
  - The `FastMM4` unit uses FullDebugMode only while the program runs under the debugger of D6 Studio or Delphi 6;
    run any other way, the program keeps the normal memory manager at full speed. Libraries that list `FastMM4` first
    for speed, such as mORMot, are no longer slowed down.

### Fixed

- **Form designer**
  - Collection editors (a status bar's *Panels*, a list view's *Columns* ...) no longer raise an access violation at
    every change to the form while they are open, and their selection follows the form's again.
- **Components**
  - D6 Studio's IDE no longer stops at start with "Entry Point Not Found" in `dclW11Components.bpl` when another
    IDE's build of the components comes first on the `PATH`.
  - `TW11Window`: a 64-bit program built with range checking (RAD Studio's Debug configuration) no longer raises
    "Range check error" while it composes the standard VCL controls on a backdrop, which then stay opaque.
  - `TW11TeachingTip`: the tip no longer shows in a grey-framed rectangle; Windows' rounded corners and border are off
    for its window.
- **Setup**
  - An update from 1.9.4.0 installs: the patch takes the earlier patch back once, when it applies the new one, and no
    longer a second time, which stopped the update and left Delphi 6 without the modernized RTL/VCL.

## [1.9.4.0] - 2026-12-11

### Added

- **Code editor**
  - Inline suggestions, as in VS Code: code an expert suggests shown in grey at the cursor as you type; Tab puts it in,
    Ctrl+Right its next word, Esc dismisses it, Alt+] / Alt+[ step through others; typing through it needs no new
    request. *Search ▸ Trigger Inline Suggestion* (Alt+\) and *Search ▸ Inline Suggestions*; the status bar shows their
    state.
- **Experts**
  - AI Assistant: inline suggestions in the code editor (Settings, *Inline completion*, off by default) - the chat's
    provider and its model or one you choose, or a code model's fill-in-the-middle endpoint (Ollama, LM Studio,
    Codestral); the unit's declarations and similar code of your open files sent with the code.

### Changed

- **Code editor**
  - The default font is JetBrains Mono 9, which Setup installs; settings still at the earlier default, Courier New 9,
    take it once.
- **Experts**
  - AI Assistant: the conversation's default font is JetBrains Mono 9, as the code editor's.
- **Setup**
  - Installs the JetBrains Mono font for all users; uninstalling leaves it installed.

## [1.9.3.3] - 2026-12-10

### Added

- **IDE**
  - Project Manager: *Install* and *Uninstall* on a package's node, for any package of the group or beside it.
  - Project Manager: *Open*, *Remove From Project*, *Save* and *Save As...* on a unit's node.

### Changed

- **IDE**
  - Project Manager: the context menu shows only the commands of the node you right-click; its separators only where they separate visible items.
  - The code editor's default font is Courier New 9 (Editor Options' *Size* (Default), 10 before).
- **Experts**
  - AI Assistant: the light colour scheme is Windows' light colours again; the mode, the model and the effort are links in the window's own status line, *Attach*, *Stop* and *Send* at the message box's bottom right; Ctrl+V and the message box's context menu paste a screenshot.
  - Git: the Git, Git History and Git Diff views have a status line of their own.

### Fixed

- **Tools**
  - *Configure Tools*: `$EDNAME` comes with a double quote at either end, so a file path with spaces stays one argument to the tool.

## [1.9.3.0] - 2026-12-09

**Highlight: the AI Assistant at work in your project.** It runs your build scripts and tools under rules you set,
searches the web, commits to Git, runs your hooks and tools, learns your skills, and explains why your program stopped;
its window finds text in the conversation, keeps your earlier messages and shows tables and each turn's figures.

### Added

- **IDE**
  - Floating views: *Maximize* / *Restore* and *Dock* buttons on the caption; a desktop keeps a maximized window.
- **Experts**
  - AI Assistant:
    - Command lines: the assistant runs build scripts, generators and console tools; each command is allowed first,
      or by your rules in `.d7ai\settings.json` - allowed commands run without asking, denied ones never; *Always Allow
      in This Project* adds one.
    - The web: searches with the provider's own search (Claude, OpenAI) and reads web pages as text, never this
      computer or a private network; Settings turns either off, limits them to sites, or asks before each page.
    - Git: stages, commits (the message editable first), creates and switches branches, pushes and pops stashes,
      each allowed first, never a push; `/commit` commits the work in groups of related changes.
    - Hooks in `.d7ai\settings.json`: commands after a file is saved (a formatter), before a commit (a failure stops
      it) and at a turn's end (a failure goes back to the assistant).
    - Project tools in `.d7ai\settings.json`: command lines with parameters the assistant calls as tools of its own.
    - A project's settings file applies its allowed commands, hooks and tools only once you trust it; the conversation
      asks, and asks again when the file changes.
    - Skills: instructions for a kind of work in `.d7ai\skills\*.md`, read by the assistant when a task needs one.
    - Memory: `/init` writes the project's `AGENTS.md`; "remember that ..." adds a note to its Notes or to your own
      `AGENTS.md` for every project.
    - A picture of the running program's window, to check a change of the user interface at run time.
    - Messages while it works: *Send* stays beside *Stop*; the assistant reads the message at its next step.
    - *Ask About the Exception* (the editor's AI Assistant submenu, the Run menu) and `/exception`: why the program
      stopped in the debugger, and a fix.
    - Settings: a model of their own for sub-agents, a cheaper one; their cost counts at its prices.
    - `/help`: the assistant's guide in the conversation; `/help` and a question: the assistant answers from it.
    - Tables in answers drawn as tables: columns, a shaded header, wrapped cells.
    - Find in the conversation (Ctrl+F): the matches marked, folded rows opened, F3 / Shift+F3.
    - Up and Down in the message box bring back the messages you sent.
    - The next message's pictures and `@` files as chips above the box, each with an x to take it away.
    - Under each answer its time and tokens.
    - The taskbar button flashes when the assistant needs you while the IDE is in the background; a sound if you
      like (Settings).
    - Forms: menu items into a menu or a menu item, actions into an action list, fields into a dataset.

### Changed

- **Experts**
  - AI Assistant:
    - Settings: two columns, no longer taller than the screen; a *Tools* group for the web and Git's executable.
    - The Git tools find `git.exe` by the assistant's own setting, no longer the Git expert's.
    - A program's long output, waited for: its start and its end.

### Fixed

- **Experts**
  - Delphi 6 and RAD Studio: the views take a new code editor font at once, as in D6 Studio.
  - AI Assistant:
    - A component added from a unit the form did not use yet: the unit goes into the uses clause at once, so the
      project compiles before a save.
    - RAD Studio's light theme: links and the working spinner no longer pale; the composer's row white from the
      start.

## [1.9.2.2] - 2026-12-09

### Added

- **Help | Check for Updates works**: D6 Studio's releases are now its update feed
  (`tony2u/d6studio` on GitHub). *Help | Check for Updates* looks for a newer release, shows its
  notes, downloads `D6Studio-<version>-setup.exe` and checks it against the release's SHA-256, and
  starts the setup once D6 Studio has closed - it updates an installed D6 Studio in place. The
  check at start-up uses the same feed (turned on or off in *Environment Options*); a build with no
  feed said so instead, which was every D6 Studio build.
- **Help | About's repository link** and the bug report's *Report it at* name this repository
  (`tony2u/d6studio`), not the one D6 Studio was ported from.

## [1.9.2.1] - 2026-12-09

### Changed

- **Autosave before a compile saves the project's options too** (*Environment Options | Preferences |
  Autosave options | Editor files*): besides the modified files it writes the `.dof` and the `.res`
  of every project whose options, version information or icon changed, and a project group that has
  a file - so the files on disk agree with what the compile used, also for a build from the command
  line (`d6build`).
- **A compile stops when a file cannot be written**: the build would use what is on disk while the
  editor shows something else. The Messages view says why and nothing is compiled.

*Editor files* is off in a new installation (the settings imported from Delphi 6 keep their own
value); the page is *Environment Options | Preferences*.

## [1.9.2.0] - 2026-12-09

**Highlight: the AI Assistant, reworked.** A new conversation view, changes allowed right under their
lines, questions answered with a click, a task list for longer work, a composer for the mode, model and
effort, and sub-agents that work on tasks at the same time.

### Added

- **Experts**
  - AI Assistant:
    - Code blocks show their language, with Copy and Insert at Cursor (the code into the code editor).
    - Every change the assistant makes shows its lines in the conversation, removed and added, with their counts;
      a reopened chat shows them too.
    - Copy, Edit and Retry on your messages, Copy on answers, shown under the pointer.
    - While the assistant works, a line at the conversation's foot shows what it does, for how long, and that Esc
      stops it; Continue or Go Ahead follow a turn that needs them.
    - A new chat suggests commands to begin with and links D6 Studio's repository.
    - Under the message box: the mode (Agent or Ask), the model and the effort, each a menu, Attach for pictures and
      files, and Send, which is Stop while the assistant works.
    - The status line shows the cost last.
    - Changes are allowed or denied in the conversation, under their lines; text typed before Deny tells the
      assistant why.
    - A task list above the message box shows how many steps of longer work are done, and the steps when opened.
    - Questions: when it needs your choice, the assistant asks in the conversation with answers to click, or Other for
      an answer of your own.
    - Sub-agents: the assistant hands up to four independent tasks to assistants that work at the same time, each
      shown under its call with its steps; their changes are allowed in the conversation as the assistant's. `/agents`
      and a new chat's *Review the project with sub-agents* ask for them.

### Changed

- **IDE**
  - Environment Options | Experts: after OK with a changed list of experts, D6 Studio offers to restart, as their
    changes apply at the next start.
  - Help | About: the credits thank Synopse's Enhanced Run-Time Library for Delphi 6 (Arnaud Bouchez) and
    VCLFixPack (Andreas Hausladen).
- **Code editor**
  - Minimap: the lines with errors or warnings are marked in their colour, also in Show Entire Code.
- **Experts**
  - AI Assistant: the conversation is drawn anew, all in the code editor's font: your messages in boxes, no headings,
    the reasoning folded into one line, the tools that read folded into one line that opens on each call and its
    result. The tool bar keeps New Chat, Chats, Changes and Settings, with their captions; Continue and the modes are on the
    conversation's menu, Fix Compile Errors is a new chat's suggestion and `/fix-errors`. The window first opens
    larger, so a new chat's welcome shows whole.
- **RTL/VCL**
  - [MODERNIZATION.md](source/MODERNIZATION.md) has a Credits section: FastMM4, the Fastcode project, and thanks to
    Synopse's Enhanced Run-Time Library for Delphi 6 and VCLFixPack, which showed which Delphi 6 bugs to fix.

### Fixed

- **Experts**
  - AI Assistant and Git: the icons' soft edges are no longer drawn too dark; in RAD Studio's dark theme the icons are
    IntelliJ's own dark ones, and disabled icons stay readable.
  - AI Assistant: Settings no longer fails when no provider is set up.
  - AI Assistant: the list of commands under `/` shows their descriptions in one column, the list of files under `@`
    their folders.
  - Git: copied diffs, commit messages and file names keep characters outside the system code page.

## [1.9.1.0] - 2026-12-09

### Fixed

- **Windows 11 components: a `TW11AdaptiveTrigger` deleted in the form designer, or freed in code, read
  freed memory**: the owner's removal notice reaches `Destroy` again inside `inherited Destroy`, after
  the states were freed, and the notice read them - an access violation. `Destroy` clears them first.
  (From d7studio 1.9.1.0.)

## [1.9.0.4] - 2026-12-08

### Fixed

- **Importing Delphi 6's editor colours made a colourless theme**: when Delphi 6's *Editor | Highlight*
  colours are its own defaults - nothing was set there - importing them made a theme of those defaults,
  and choosing it left the editor without syntax colours. They are compared with the defaults first:
  when they are the same, nothing is imported.

## [1.9.0.3] - 2026-12-08

### Fixed

- **Chinese, Japanese and Korean folders**: the modernized `SysUtils` keeps `LeadBytes` empty in UTF-8
  mode, so `ExtractFileName`, `ExtractFilePath` and every walker of `ByteType` no longer split a CJK path
  at the wrong byte. Saving a project into such a folder saves it there, and opening one from it works.
  (1.9.0.2's change covered only the project's name.)
## [1.9.0.2] - 2026-12-08

### Fixed

- **A new project in a folder whose name is Chinese, Japanese or Korean**: the project's name is taken
  from the path byte by byte, so `ExtractFileName` (which splits such a string by `ByteType` in UTF-8
  mode) no longer makes it "The project name must be a valid identifier".
## [1.9.0.1] - 2026-12-08

### Fixed

- **A newer release is offered at every start until it is installed**: the automatic update check
  recorded its once-a-day check even when it found one, so a start later the same day did not ask
  again. The check is left undone while there is something newer to install.
- **The Samples page's components have their palette icons again**: a design-time package
  registers a component whose image is in the run-time package it requires (`TCCalendar` and the
  gauges in `bcbsmp60.bpl`, FastNet's in `nmfast60.bpl`, the ActiveX host's in
  `bcb2kaxserver60.bpl`). The palette looked for the image in the design package's module alone;
  it looks in the class's module too.

## [1.9.0.0] - 2026-12-08

### Added

- **Debugger**
  - Edit and Continue:
    - *Run ▸ Apply Code Changes* (Alt+F10): the routines changed while the program stands written into the running
      program, which goes on with them; what cannot be applied refused with its reason, *Program Reset* and *Run*
      offered;
    - *Project ▸ Options ▸ Linker ▸ Reserve room for Edit and Continue*, on by default, off in a Release configuration;
    - *Run* and the steps apply the changes first (*Debugger Options ▸ General ▸ Apply code changes before run or
      step*, on by default);
    - the new code debugged as any: breakpoints on its lines, the call stack, values, Step Over and Trace Into, a mark
      in the gutter on each routine applied;
    - *Run ▸ Restart Routine*: the routine the program stands in begins again in its newest code;
    - the packages and DLLs of the project group the program has loaded changed too.

### Fixed

- **Form designer**
  - Zoom: controls that take their ground from their parent (Toolbar2000 / TBX docks and dockable panels) are no longer
    drawn black at another zoom than 100 %, and the form comes back to 100 % without a flicker.
  - A component without a palette image of its own shows its nearest ancestor's (a `TPopupMenu` descendant
    `TPopupMenu`'s) in the Components view, the palette bar and on the form, as in Delphi 6, not the default image;
    one derived from a `TCustomX` base shows `TX`'s (a `TCustomImageList` descendant `TImageList`'s).
  - Palette bar: a category chosen from the bar's menu shows the tab before it, as a click on its tab does.
  - Paste: components pasted into a container where their old place lies outside it are moved in, together, instead
    of disappearing.

- **Experts**
  - The AI Assistant's and the Git expert's dialogs open in the middle of the monitor in Delphi 6's IDE, not at the
    top of the screen.
  - AI Assistant: adding and restoring components on a form works in Delphi 6's IDE also while the form's designer
    is not the active window.

- **RTL/VCL**
  - `ShowMessage` and `MessageDlg`: when the active form is smaller than the message, as Delphi 6's main window bar,
    the message appears in the middle of its monitor, not at the top of the screen.

## [1.8.1.2]

### Fixed

- **IDE**
  - Closing the IDE after an expert had hooked its windows or left windows, forms or components behind no longer
    fills the error log: an unloaded expert's or package's hooks are taken off the IDE's windows.
  - Experts' windows: CnPack's Explorer, and any expert window whose form replaces its creation handler, docks as
    a view like every other expert window, instead of staying a window of its own that cannot be docked.

- **RTL/VCL**
  - `ShowMessage` and `MessageDlg` appear centered on the active form and stay inside its monitor's work area,
    instead of only near it; a position given to `ShowMessagePos` or `MessageDlgPos` is kept.

## [1.8.1.1]

### Changed

- **IDE**
  - Project options: *Project ▸ Options*, *Run ▸ Parameters* and the build configurations modify the project, as in
    Delphi 6 - written by *Save* / *Save All* (the `.res` too), asked about on close; a compile uses them unsaved.
  - *Default Project Options* (*Project ▸ Options* without an open project) has the Application page: target extension,
    platform, runtime themes, Target Windows, DPI awareness and execution level for new projects.
- **Form designer**
  - Palette bar: *Hide Palette Bar* also displays the Components view in its place.
- **Setup**
  - File associations: each file type keeps the icon Explorer showed for it; D6 Studio's icon only for a type without
    one.

### Fixed

- **Setup**
  - File associations: they take effect when another IDE registered the type for the user, and uninstalling puts back
    the program each type opened with before.

## [1.8.1.0]

### Added

- **IDE**
  - Desktops: *Save Current Desktop*, a button on the title bar beside the desktops box and an item of its menu - the
    layout on screen saved into the desktop shown, after a question.
- **Form designer**
  - Palette bar: the categories as tabs above the components instead of the list, in one row that scrolls;
    *Tools ▸ Environment Options ▸ Designer ▸ Categories shown as* and the bar's menu choose.
- **Components**
  - Windows 11 components:
    - for Win64 programs: the run-time package and its units built with RAD Studio's dcc64, the W11Demo gallery too;
    - on Windows XP, Vista, 7 and 8: the icons drawn as shapes of the same design where Windows has no icon font, and
      Windows' own title bar where it cannot extend the frame (no Aero), in place of a black band without caption buttons;
    - `TW11Path.BezierTo`: cubic Bezier curves in the painter's paths;
    - `TW11SystemNotification` (W11 Status): Windows' own notifications - texts, pictures, buttons, a text box or a
      choice, a progress bar updated in place, sounds and scenarios; a balloon before Windows 10;
    - `TW11TrayIcon.OnBalloonClosed`: the balloon closed or timed out;
    - W11Demo: *System* and *With progress* on the Flyouts and notifications page show Windows' own notifications.
- **Setup**
  - Installs the Windows 11 components' Win64 package into `Projects\Bpl\Win64` and their units into
    `Components\W11\Win64`, which D6 Studio's Win64 builds find.

### Changed

- **Form designer**
  - Palette bar: on Windows' menu colour.

### Fixed

- **IDE**
  - Opening a project whose resource file is missing no longer ends in an access violation; the file is written again,
    as Delphi 6 does.
  - D6 Studio's own sources: `D6Studio.dpr` opens in Delphi 6's IDE without the error that `AppEvents.OnMessage`'s
    method has an incompatible parameter list.
  - Structural Search: the *Pattern:* label is shown again; Edit Pattern's *Name:* and *Message:* labels sit beside
    their boxes.
  - Dialogs: Esc closes a dialog that has a Cancel or Close button also while a multi-line box or a code box has the
    keyboard (Structural Search, Code Templates, Add To-Do Item ...).
  - `error.log` also records, with their stack, the errors the IDE catches and shows or passes over: forms that cannot
    be read or opened, design packages' and components' code (property editors, unloading a package), files and
    projects that cannot be opened or saved, resources, refactorings, formatting, Import Delphi 6 Settings, and the
    debugger's and code insight's own faults.
- **Form designer**
  - Custom modules whose class creates its objects in its constructor (php4Delphi's `TPHPExtension`) open without an
    access violation while their form is read (`Error reading ...Functions`).
  - Removing a design package that registers a custom module while its units initialise (php4Delphi) no longer
    stops every form from opening with an access violation.
- **Experts**
  - AI Assistant: Esc closes the approval dialog while its edit box has the keyboard.
  - AI Assistant and Git in Delphi 6's IDE: a tool button's icon no longer covers the box of the button under the
    pointer with a grey square.
- **Components**
  - Windows 11 components: a list box or tree view on the backdrop keeps its border when it is shown after the form,
    on a card or page shown later.

## [1.8.0.0] - 2026-12-07

**Highlight: Win64 programs, end to end.** With *Project ▸ Options ▸ Application ▸ Target platform* set to Win64,
D6 Studio builds, runs, debugs, profiles and tests 64-bit programs, using an installed RAD Studio's 64-bit compiler.

### Added

- **IDE**
  - Win64: *Tools ▸ Environment Options ▸ Library* has a *Win64 (RAD Studio)* group - library path, unit scope names,
    BPL and DCP output directories -, which follow RAD Studio's own settings until changed; *Project ▸ Options ▸
    Directories/Conditionals ▸ Unit scope names* sets a project's own. Win64 builds use them, and *Use Debug DCUs*
    takes RAD Studio's debug units.
  - Win64: the modernized RTL/VCL's own units (`Utf8Mode`, `WindowsEx`, `BCrypt`, `PowrProf`, `Nsapi`, `ModernMan`,
    `ModernManUtf8`, `FastMM4`) are compiled for 64-bit programs too.
  - Win64: for a Win64 project code insight and Error Insight read the code a 64-bit build compiles (`WIN64`,
    `CPUX64`, `UNICODE` defined, `WIN32` not).
  - Win64: *Run ▸ Run Tests* runs a Win64 test project's DUnit tests in a 64-bit test host, with RAD Studio's DUnit
    (`$(BDS)\source\DUnit\src` in the project's search path - a Win64 project's folders take RAD Studio's macros);
    *Debug Tests* and *Run Tests with Coverage* run it through `D6RemoteDebugger64.exe`.
  - Win64: *Project ▸ Options ▸ Linker ▸ Report unhandled exceptions* works in a Win64 program too - its stacks, every
    thread's, with routines and source lines.
- **Command-line build**
  - d6build: `-platform Win32|Win64` builds for that target platform; a Win64 test project's tests run with `-tests`,
    with `-coverage` too.
- **Code editor**
  - Win64 inspections: *Tools ▸ Editor Options ▸ Inspections ▸ Win64* - warnings, in a Win64 project, of pointers cast to
    32-bit integers and back, `SetWindowLong` with a pointer's index, assembler dcc64 refuses or that is x86 code, a
    string's `Length` used as a byte count, `Extended` in records and `Set8087CW`, and the modernized VCL's names RAD
    Studio lacks; quick fixes to `INT_PTR`, `SetWindowLongPtr` and `* SizeOf(Char)`.
- **Debugger**
  - Win64: Run, Step Over, Trace Into and the other Run commands debug a Win64 program through `D6RemoteDebugger64.exe`,
    the 64-bit debugger, which D6 Studio starts and ends itself - breakpoints, stepping, the call stack, exceptions, debug
    strings, Pause, Program Reset, the CPU view with x64's registers, instructions and addresses, and watches, local
    variables, Evaluate/Modify, the Debug Inspector, function calls in expressions and memory leak reports in the Memory
    Leaks view. On another computer through `D6RemoteDebugger64.exe` there, RAD Studio's 64-bit run-time packages sent
    with the program.
  - Win64: Heap Snapshots of a Win64 program that uses the `FastMM4` unit, with the lines that allocated the blocks.
  - Function calls in expressions take floating-point arguments, and class methods such as `ClassName` are called with
    the object's class.
- **Profiler**
  - Win64: *Run ▸ Profile* profiles a Win64 program too, sampled by `D6RemoteDebugger64.exe`.
- **RTL/VCL**
  - `Utf8Mode`, `WindowsEx` and the `FastMM4` unit compile with RAD Studio's 64-bit compiler as well; `WindowsEx`
    adds, for such a build, the Windows API declarations of `CommCtrl`, `CommDlg`, `Messages`, `ShellAPI`, `ShlObj`,
    `UxTheme` and `WinSvc` that RAD Studio's units lack (`PrintDlgEx`, `IImageList`, `TServiceDescription` ...).
  - `DwmApi`, `ShellScaling`, `ShLwApi`, `UserEnv`, `WinSock2` and `WtsApi32` compile with RAD Studio's 64-bit compiler
    too, and a Win64 build takes them before RAD Studio's units of the same names: `uses WinSock2` gets the same unit on
    both platforms.
  - The `FastMM4` unit lists a Win64 program's heap for D6 Studio's Heap Snapshots; `FastMM_FullDebugMode64.dll`, its
    FullDebugMode in a Win64 program, in Delphi 6's `Bin`.
- **Setup**
  - Installs `D6RemoteDebugger.exe` and `D6RemoteDebugger64.exe` - the remote debugger and the debugger of Win64 programs - into Delphi 6's `Bin`.

### Changed

- **IDE**
  - *Project ▸ Options* without an open project opens *Default Project Options*, as in Delphi 6: the Compiler,
    Compiler Messages, Linker, Directories/Conditionals and Packages pages, *Default* checked.
- **Code editor**
  - *Tools ▸ Editor Options ▸ Inspections* has tabs: *General*, *Win64* and *Your Inspections*, which was a page of its
    own.
- **Form designer**
  - Object Inspector
    - A right click selects the row under the pointer, its value ready to edit, and the context menu is about that row.
    - Its context menu on a value being edited has Cut, Copy, Paste, Delete and Select All, in place of Windows' menu
      of an edit; the docking commands are on the view's caption and tab only.
- **Debugger**
  - Remote debugging: the remote machine needs `D6RemoteDebugger.exe` of this version; an agent of an earlier version
    is refused when it connects.
  - CPU view: SSE and SSE2 instructions (`movsd`, `addsd`, `cvtsi2sd` ...) are shown by name.
  - Event Log: an exception that is no Delphi exception shows its code, Windows' text for it and its module
    (`0x0000071A, The remote procedure call was cancelled`); those Windows raises and handles in its own DLLs are left
    out unless *Tools ▸ Debugger Options ▸ Event Log ▸ Exceptions in Windows' own code* is checked.

### Fixed

- **IDE**
  - Win64: with Delphi Community Edition or a RAD Studio trial, whose compilers do not compile from the command line, a Win64 build - in
    the IDE and by d6build - stops with a message that says so (it passed and made no program); a RAD Studio of
    another edition installed beside it is used.
- **Form designer**
  - Object Inspector
    - The *Spelling* fixes of a misspelled value were not reachable - a right click on the value showed
      Windows' menu of an edit, or no menu at all.
    - A component without the property chosen last selects *Caption*, *Text* or *Name*, as Delphi 6 does, and the
      chosen property comes back with the next component that has it.
    - Esc while editing *Caption* or *Text* puts the value back; the component no longer keeps what was typed.
- **Debugger**
  - Local variables of an optimized routine without a stack frame are read right (they read as unreadable memory).
- **RTL/VCL**
  - Input methods (Chinese, Japanese, Korean): text entered with an IME into an edit - the Object Inspector's, D6
    Studio's dialogs', and the edits of programs in the UTF-8 code page - arrives as typed, also characters outside
    the system code page such as emoji, instead of replacement characters or question marks.

## [1.7.1.0] - 2026-12-06

### Added

- **Form designer**
  - Palette bar: a second bar above the form in the Design view - the category's name, which drops the list of
    the categories (your favourites, then the palette's pages) as the Components view's header does, then the
    category's components: drag one onto the form, click it and then the form, or double-click it into the
    selected container; arrows and the wheel scroll it. It shares the favourites and the usage of the Components
    view: what it adds counts in the view's *Last Used First* and *Most Used First*. Its right-click menu adds the
    component or makes it a favourite, switches the category, hides the bar, configures the palette and opens its
    options; *Tools | Environment Options | Designer | Show palette bar* shows or hides it.

### Changed

- **IDE**
  - Default Layout: the Components view is a tab beside the Object Inspector; the Project Manager's group (with
    the Resources view) is hidden at the right edge as tabs, like the bottom views, and slides out when chosen; the
    Object Inspector gets more of the left area. New installations and *Reset Layout* get it; saved desktops keep
    theirs.
  - Docking: an edge strip leaves a gap between the tabs of two hidden groups.
  - Desktops: the box on the title bar is always there, the one place of the desktops besides *View | Desktops*.
    It looks and works like the window's minimize and maximize buttons - no border, as tall as they are, the title
    bar showing through, their hover and pressed shades fading in and out, its menu opening when the click is
    released, no tooltip, its text drawn like the window's title.

### Fixed

- **IDE**
  - The main window reopens on the monitor it was closed on; it came back on the primary monitor.
  - Desktops: the box on the title bar has the right place and size on a display scaled to 125 % or more; it was
    too low, too tall or hidden there.
- **Debugger**
  - The code editor's *Debug | Inspect...* (Alt+F5) did nothing; it opens *Run | Inspect*'s dialog with the
    expression at the caret, then the Debug Inspector.

### Removed

- **IDE**
  - Desktops: the Desktops button at the right end of the tool bar row, and *Tools | Environment Options |
    Preferences | Show desktops on the title bar*.

## [1.7.0.0] - 2026-12-05

### Added

- **IDE**
  - Build events: *Project | Options | Build Events* runs pre-build and post-build commands with macros
    (`$(OUTPUTPATH)`, `$(PROJECTDIR)`, `$(CONFIG)` ...), their output in Messages; a command that fails fails the
    compile. Each build configuration has its own; `d6build` runs them too.
- **Debugger**
  - Heap snapshots: *View | Analysis Windows | Heap Snapshots* takes a snapshot of what the program has allocated -
    by class, strings and other memory, and in FullDebugMode by the line that allocated it -, while it runs or stands;
    each one compared with the one before, saved, opened and compared again.
- **RTL/VCL**
  - The memory manager, and the `FastMM4` unit in FullDebugMode, can list their allocated blocks for a debugger
    (`System.HeapSnapshotProc`).

### Changed

- **IDE**
  - File pages: the Design tab comes first, before Code.
- **Form designer**
  - Packages and open forms: compiling an installed package takes the forms that use it out of the designer and
    brings them back with the new build, unsaved changes kept; uninstalling or switching off such a package offers to
    close those forms instead of refusing.

### Fixed

- **Command-line build**
  - `d6build` applies the environment variables of *Environment Options* as the IDE does, so a path or command that
    names one finds it.
- **Components**
  - Animations jump to their end when Windows' animation effects are off.

## [1.6.6.2] - 2026-12-05

### Changed

- **IDE**
  - Desktops: a project's desktop file (*Autosave options | Project desktop*) also keeps the arrangement of the views,
    which opening the project or project group brings back, as in Delphi 6.
- **Code editor**
  - Indentation guides in Pascal code follow the blocks: one line from each `begin`, `try`, `case`, `repeat`, class
    or record to its `end`, at the indentation of the line it opens on; a line of blanks no longer fills with guides.
  - Names coloured by kind and parameter names cover the whole unit when it opens: the lines in view first, the rest
    in small steps in the background, instead of only the lines scrolled to; after an edit, the lines in view and
    those scrolled to.

### Fixed

- **IDE**
  - Docking inside the editor area: a view docked at the top lies above the file tabs, one at the left or right
    beside them, instead of under the tabs.
- **RTL/VCL**
  - The modernized RTL/VCL patch carries the combo boxes' `DropDownCount` fix for visual styles: the five
    run-time packages, the compile-time packages, the release and debug units and the `StdCtrls` source are
    rebuilt from the fixed VCL, so programs built with the patch honour the property.

## [1.6.6.1] - 2026-12-05

### Changed

- **IDE**
  - Components view: the header's list of categories is a drop-down list that scrolls with the mouse wheel; the
    wheel over the header steps through the categories.

### Fixed

- **Debugger**
  - Remote debugging: the remote debugger agent `D6RemoteDebugger.exe` starts again on a machine without the patched
    Delphi 6, Windows XP included - it no longer needs Delphi 6's run-time packages ("The procedure entry point ...
    could not be located in rtl60.bpl").
- **RTL/VCL**
  - The modernized RTL/VCL patch is that of 1.6.5.1 in this build; the `DropDownCount` fix for visual styles follows later.

## [1.6.6.0] - 2026-12-05

### Added

- **Command-line build**
  - `d6build.exe` in Delphi 6's `Bin`: builds a project or project group from the command line as D6 Studio does -
    sources in UTF-8, build configurations (`-config`, `-all-configs`), manifests, resource scripts, exception reports.
  - `-tests` runs the DUnit tests of the test projects, `-coverage` measures their line coverage; `-junit` and
    `-cobertura` write the results for build servers.
  - Messages in Delphi's, MSBuild's or GitHub Actions' format (`-format`); the exit code tells a failed build from a
    failed test; the project's options and resources are left as they were.
  - [D6BUILD.md](source/D6BUILD.md), installed beside it with a Start menu entry: its options, reports and pipeline examples.
- **Experts**
  - AI Assistant: the files the conversation names are links that open the file in the Code editor at their line - a
    tool's file, up to ten places a tool's result lists (search hits, references, errors) and the files the answers
    name.

### Fixed

- **Experts**
  - Typing in the AI Assistant's input box and in the Git view's commit message no longer flickers.

### Removed

- **IDE**
  - *Tools ▸ Environment Options ▸ Preferences ▸ User interface ▸ Dialogs*: dialogs always have a white body.
  - *Help ▸ About*: the lines of Windows' version, Delphi 6's folder and the code page.

## [1.6.5.1]

### Fixed

- **IDE**
  - *Tools ▸ Import Delphi 6 Settings*: the imported editor font and colours were put back to D6 Studio's defaults when
    it closed after the import.

## [1.6.5.0] - 2026-12-04

### Added

- **IDE**
  - Find in Forms (*Search ▸ Find in Forms*)
    - Components of the forms found by their class (with *Descendants*), name and properties: a property's value as
      text, the whole value or a regular expression; in the active project's forms, the project group's, the open
      forms or a folder's. The results in Search Results; a double click opens the form with the component selected.
    - *Search ▸ Replace in Forms*: set a property's value (checked against the component's properties), remove a
      property, replace the components' class - the unit's field and uses clause follow, what the new class lacks
      is left out of the form - or rename the components by a pattern (`Edit*` to `ed*`) with the code and the
      forms that name them. The changes are previewed in the Refactorings view.
  - Structural Search (*Search ▸ Structural Search*)
    - Code found by its structure: Pascal with placeholders - `$X$` an expression, `$X:ident$` a name, `$X:stmt$` a
      statement, `$X:stmts$` statements -, whatever its spacing, line breaks, comments and case; the same placeholder
      twice is the same code. In the active project's units, the project group's, the open files or a folder's.
    - *Search ▸ Structural Replace*: what matches replaced (`$X$.Free; $X$ := nil;` to `FreeAndNil($X$);`), previewed
      in the Refactorings view.
    - Saved patterns: save, delete, import and export as .d6patterns files; a few ready-made ones.
    - *Editor Options ▸ Your Inspections*: a saved pattern as a code inspection - a warning at each match, its
      replacement the quick fix.
### Changed

- **IDE**
  - Search menu: its find and replace commands grouped by reach - this file (Find, Replace, Search Again, Incremental
    Search), files, forms, structural -, each group set off by a line.

## [1.6.4.1] - 2026-12-04

### Changed

- **IDE**
  - The version resource and *Help ? About* now report **1.6.4.1**. The modernized RTL/VCL, the
    packages and Setup are the same as 1.6.4.0.

### Fixed

- **IDE**
  - *File | New | Other*: the icons of the New items page are shown again. The 32 x 32 icon strip
    (`icons32.bmp`) had not grown with the three icons 1.6.4.0 added, so the dialog showed none of
    the items' icons.

## [1.6.4.0] - 2026-12-04


### Added

- **IDE**
  - Data Explorer (*View ▸ Project Windows ▸ Data Explorer*, a tab beside the File Explorer)
    - Database connections as a tree: saved connections, and the connection components of the active project's forms;
      a connection's tables with their fields and types, and its procedures.
    - ADO, dbExpress, InterBase Express and BDE connections, through Delphi 6's own components.
    - *New Connection*, *Edit Connection*, *Delete Connection*, *Connect* (also Enter, a double click), *Disconnect*,
      *Refresh*, *Copy Name*.
    - New Connection: a connection string with Windows' Data Link Properties, dbExpress's named connections and
      drivers, a database, an alias, parameters, *Test Connection*; a password kept only when asked, protected for
      your user account.
    - SQL files: an SQL bar with the file's connection, *Run Statement* (Ctrl+Enter) and *Run Script*
      (Shift+Ctrl+Enter); a question before statements that change data; errors in the Message view's SQL tab.
    - Completion of the connection's tables and a table's fields in SQL files.
    - *New SQL File* and *Select Rows* in the Data Explorer's menu.
    - Drag a table onto a form: its dataset, a data source and a grid; a field: a label and its data-aware control; a
      procedure or a connection: its component. The form's connection is reused; no password goes into the form.
  - Query Results view (*View ▸ Project Windows ▸ Query Results*): a query's rows a page of 1000 at a time - *First*,
    *Previous*, *Next*, *Last Page* -, sorted by a column, *Copy*, *Export CSV*.

### Changed

- **IDE**
  - Every dialog opens centred on the main window, also one opened from a floating view or from another dialog.
  - Image editor
    - The drawing tools are a second tool bar under the editor's commands; *Tool Options*, a drop-down at its end,
      holds the tool's width, a shape's style and an opaque or transparent selection, each with an icon.
    - The list of an icon's or cursor's images is at the left edge, with no line above or below it; one line across
      the editor above the colour bar.
    - The primary and secondary colours are as high as the palette, with equal space above and below the colour bar.
- **Form designer**
  - A form without an icon of its own shows the program's icon in its title bar (*Project ▸ Options ▸ Application ▸
    Icon*, else a new project's default icon), not D6 Studio's.

### Fixed

- **IDE**
  - Enter in a view's tree or list no longer beeps.
  - Project Manager: Enter on the selected node does what a double click does - activates a project, opens a unit; it
    did nothing.
  - A dialog opened from a docked view - the File Explorer's New File and New Folder - is centred on the main window; it
    opened at the view's corner.
  - File Explorer: a file or folder can be dragged out again, to Windows Explorer or another program; no drag started.
  - Messages: an expert that removes its message group no longer takes the Tests tab's list with it, nor writes into it.
  - Image editor
    - The list's pictures of an icon's images are drawn transparently on the list and scaled down smoothly; edges looked
      dotted and images larger than 32 x 32 jagged.
    - The list's picture of the image shown follows a pasted or imported picture and moved pixels at once; it changed
      only when the selection was put down.
- **Form designer**
  - The title of a designed form is smoothed as Windows' own title bars are; it looked bold and larger.
  - Title bar: a designed form's title bar is the one the running program shows - a dialog's narrower close button, a
    tool window's small one, the ? button of *biHelp*, and the thinner frame and lower title bar of a form with a fixed
    border in a program built without *Modern program header* or for Windows XP.
  - Visual form inheritance
    - A double click on a component, or on its event in the Object Inspector, whose handler is the ancestor form's
      makes the form's own handler beginning with `inherited;`, as Delphi 6 does; it did nothing.
    - A form inherited from an inherited form no longer writes `OldCreateOrder` into its form file unchanged.
    - An inherited frame writes its `Width` and `Height` only where they differ from its ancestor's, so it follows a
      change of the ancestor's size.

## [1.6.3.0] - 2026-12-04

### Added

- **Experts**
  - Tool bar: *AI Assistant*, *Git* and *Git History* at its end in D6 Studio, after a separator for each expert.
  - AI Assistant
    - Chats: every chat is saved; *Chats* reopens one where it was, deletes it or shows the folder.
    - Changes: reviews the files, forms and project options the assistant changed, from any of your
      messages on, and puts them back.
    - *Allow this change?*: *Edit Text* changes the proposed text before you allow it.
    - `search_code` searches with regular expressions.
    - A tool's result too large for the model's context window is cut, and the model is told how to ask
      for less.
    - Slash commands: `/explain`, `/fix`, `/review`, `/document`, `/tests`, `/fix-errors`, and commands of
      your own from Markdown files (the project's `.d7ai\commands`, yours in `%LOCALAPPDATA%\D7AiHarness\Commands`);
      `/` lists them.
    - `@Unit1.pas` sends the file with the message; `@` lists the project's and the open files.
    - Ask mode: the assistant only reads, explains and plans; *Go Ahead* lets it carry the plan out.
    - The code editor's menu: *AI Assistant* - Explain, Fix, Review, Document, Write Tests, Ask About the
      Selection.
    - *Fix with AI Assistant* in the Messages view's menu, *Fix Compile Errors* on the tool bar.
    - After a turn that changed code, the project is compiled and the assistant gets the errors (a setting,
      on by default).
    - Settings: *Cost limit per chat*; Continue lets the chat cost as much again.
    - Event handlers: `form_set_property` assigns an event's handler; the method is made in the unit.
    - Pictures: `form_screenshot` shows the model the designed form; a picture pasted into the message box
      or dropped on it goes with the message.
    - `git_status`, `git_diff` and `git_log` read the project's Git repository.
    - *Edit and Resend* and *Fork Chat* in the conversation's menu go on in a new chat.
    - In D6 Studio: `find_declaration`, `find_references` and `get_diagnostics` through code insight and Error
      Insight; `rename_symbol` shows D6 Studio's Rename in the Refactorings view for you to apply; `run_tests` runs
      the DUnit tests in the Test Explorer.

### Changed

- **IDE**
  - Diagram tab: the mouse pointer zooms with the diagram, in and out, as in the form designer.
  - Floating views: a view that floats for the first time - one shown floating, a package editor, an expert's
    window, *Floating* on a docked view - opens centred on the main window.
- **Experts**
  - AI Assistant
    - *Allow all* allows the change's kind for the chat - edits, file changes, builds and runs, or
      debugger steps -, not every change.
    - The window opens wider.
    - Its image is a sparkle.

### Fixed

- **IDE**
  - Open Tools API, as in Delphi 6
    - After an expert's key binding hands a key on (`krNextProc`, `krUnhandled`), the IDE's own command
      runs; `GetNextBindingRec` gives it after the expert's binding.
    - A data module, frame or form a creator makes without a name is named after its unit
      (`MyUnitDataModule`).
- **Experts**
  - AI Assistant
    - `compile_project` compiles the unsaved changes of a project whose folder has characters beyond
      ASCII.
    - `search_code` and `list_folder` take wildcards in their masks (`Sd*.pas`, `Unit?.pas`).
    - `delete_file` and `rename_file` refuse a unit's form file alone; `insert_text` refuses form and
      binary files.
    - `run_program` tells a program you stopped, or one that exits with -1, from one that ran out of
      time; `compile_project` says when dcc32 ran out of time.
    - Stop no longer loses an answer that has just come (Ollama, LM Studio, OpenRouter).
    - Base URLs with an IPv6 address work (`http://[::1]:11434/v1`); a server that does not stream
      gets a clear message instead of four more tries.
    - Continue goes on after the server paused a turn too often, and says when the provider has no
      key; a new *Tool rounds per message* applies from the next message.
    - `AGENTS.md` and `CLAUDE.md` of a project on a network share are looked for up to the share.
  - AI Assistant in Delphi 6's IDE
    - `debug_breakpoint` sets and removes breakpoints.
    - `compile_project` compiles a project with run-time packages after the IDE has built one.
  - In Delphi 6's IDE the tool buttons of AI Assistant and Git show the highlight under the mouse, not a
    black frame.
- **Demos**
  - The OTA demo: its self-test checks key bindings and new data modules as Delphi 6 has them.

## [1.6.2.0] - 2026-12-03

### Added

- **Form designer**
  - New controls get *ParentBackground* off, so a themed panel or group box shows its own *Color*
    (*Environment Options ▸ Designer*, on by default).
- **Experts**
  - AI Assistant
    - The status line shows the effort the next message goes with.
    - Follows the project's `AGENTS.md` and `CLAUDE.md` (its folder and those above), with every
      provider and model.
- **Components**
  - TW11SearchBox (W11 Input): a search field with a shortcut (Ctrl+E), Esc to clear and Enter for the
    best match; W11Demo's title bar has one, and its Settings page chooses the drawing engine.
  - TW11SampleChip (W11 Input): the commented example of the guide to writing your own controls, shown
    in W11Demo.

### Changed

- **IDE**
  - New forms open centred on the screen, in Tahoma 8.
  - Updates: the dialog shows the release notes as the Markdown preview does, their links opening in the browser.
- **Form designer**
  - *Snap to captions and text* also lines up with a panel's caption.
- **Experts**
  - AI Assistant: the message box has no Send button and takes the whole width (Enter sends,
    Ctrl+Enter or Shift+Enter starts a new line), in the code editor's font.
- **Components**
  - TW11GlyphImageList no longer stores its images in the form file; older forms drop them at their
    next save.

### Fixed

- **IDE**
  - Desktops: switching them, also to and from the debug desktop, no longer hides and shows again the
    views that keep their place.
  - Updates: the check and the download find the proxy as git and curl do - `HTTPS_PROXY`,
    `HTTP_PROXY`, `ALL_PROXY`, `NO_PROXY` (with `user:password@`), then Windows' settings, then
    `netsh winhttp`; a proxy login is reported, a broken download resumes and failed connections are
    retried.
- **Form designer**
  - Panels, group boxes and radio groups with *ParentBackground* off no longer flicker.
- **Experts**
  - A build an expert starts without waiting, such as the AI Assistant's, closes the Compiling dialog
    when it succeeds, as in Delphi 6.
  - AI Assistant: finds its proxy as the updates do (the environment variables with a user name and
    password, then Windows' settings, then netsh's); a server on this computer, such as Ollama or LM
    Studio, is always reached directly.

## [1.6.1.1] - 2026-12-03

### Changed

- The version resource and *Help | About* now report **1.6.1.1**. The version information in
  `D6Studio.res` and the project's version settings carry the same number, so the About box no longer
  shows a version older than the installed build.

### Fixed

- **Start-up screen**: the picture now reads **D6 Studio**; it still said *D6 Studio*.

## [1.6.1.0]

### Changed

- **IDE**
  - Performance
    - Much faster with large projects and units: Code Lens, Error Insight, unused code, inspections,
      spelling and the parameter hint do far less work after typing, and finding a project's file no
      longer slows down as the project grows.
    - A compile reads only the units that changed and no longer compiles converted units again each
      time.
    - Faster long lists (Metrics, To-Do List, the Window menu), desktops of many files, switches
      between a group's projects and completion; less work while idle.
- **Form designer**
  - Faster with forms of thousands of components: paste, delete, move, align, undo and zoom.
  - Zoom: sharp and faster between whole multiples (110 %, 125 %, 150 % ...); the mouse pointer zooms
    with the form.
- **RTL/VCL**
  - Performance
    - `Move`, `FillChar`, `Pos`, `CompareStr`, `CompareText`, `SameText`, `UpperCase`, `LowerCase`,
      `StrLen`, `StrCopy`, `StrComp` and `StrIComp` are the Fastcode project's, chosen for the
      processor at start-up: several times faster on short strings and blocks, with the RTL's results.
    - Message handlers and dynamic methods are found about four times faster; records with strings
      and interfaces are finalized faster.
- **Demos**
  - The OTA demo's self-test ticks a To-Do item with Space, as a user does.

### Fixed

- **IDE**
  - Lists
    - A right click on a row (Error List, Messages, Call Stack, Message Hints, Event Log, an expert's
      messages) chooses it, so the menu acts on it.
    - The To-Do List, Breakpoints, Watches and the like no longer draw a focus rectangle or a hover
      highlight.
  - The Components view chooses its first component at start-up.
- **RTL/VCL**
  - Controls
    - Edits, memos and combo boxes without a `PopupMenu` show their own context menu, not a parent's
      (`Controls.NativeContextMenus := False` restores Delphi 6's way).
    - String, draw and DB grids no longer flicker.
    - An MDI child's active control gets the focus back when the child is activated again.
    - `TDateTimePicker.Checked` turns False when the check box is cleared.
    - A themed tab sheet draws its labels in `WM_PRINTCLIENT` too, so transparent controls show them.
    - Destroying a `TActionList` with free-notified actions no longer reads freed memory.
  - Programs and DLLs
    - `Abort` raises `EAbort` also from code that uses `EBP`, with the right address.
    - A DLL with the VCL no longer leaves executable memory behind at each unload.
    - A program no longer registers a new window message at each start, which a long session could
      run out of.
    - A program without `Application.Run`, such as a DLL, no longer freezes when a hint is cancelled.

## [1.6.0.0]

### Added

- **IDE**
  - Spelling: *Project ▸ Check Spelling* lists the misspelled words of the project's sources and
    forms; the Object Inspector underlines them and fixes them from its menu.
  - Page tabs: *Tabs at the Right* / *Tabs at the Left* for a page's Code, Design, Diagram, Preview and
    History tabs.
  - The *View* menu shows Search Results, Call Hierarchy and Type Hierarchy again with their last
    results.
- **Code editor**
  - Spelling with Windows' spell checker: comments, strings, Markdown and text files; a blue wavy
    underline, scroll bar markers and *[Spelling]* rows in the Error List; Alt+Enter for suggestions,
    *Add to dictionary* and *Ignore*; several languages at once (*Editor Options ▸ Spelling*).

### Changed

- **IDE**
  - Views
    - Type Hierarchy, Call Hierarchy, Browser, Type Library, *Additional Message Info*, CPU, FPU and
      Debug Inspector open floating, as in Delphi 6; they dock anywhere and desktops keep their places.
    - Browser, Call Hierarchy, Type Hierarchy and Type Library have one flat frame round the view.
    - The dock guides cast a lighter shadow.
  - File tabs
    - Their menu has *Multi-line Tabs* (moved from Editor Options) and *Open Tabs* (was *Pages*).
    - *Back* and *Forward* have their drop-down lists of places again.
  - A shorter *View* menu: D6 Studio's own views in *Project Windows*, *Code Windows*, *Output
    Windows* and *Analysis Windows*; the experts' views after *Window List*.
  - *Import Type Library* and *Import ActiveX Control* have a filter box; a double click creates the
    unit.
- **Code editor**
  - Minimap: its box moves like a scroll bar's thumb over the whole file; a click beside it centres
    that line.
- **Experts**
  - AI Assistant
    - One flat frame round the view, as the Git views have now too.
    - The provider and model are a text at the tool bar's right; a click opens the providers and
      *Settings...*. The tool bar is as high as D6 Studio's.

### Fixed

- **Code editor**
  - Comments in code tips keep their paragraphs, lists, tables and code.

### Removed

- **IDE**
  - File tabs: the open files' drop-down at their end; *Open Tabs* and the *Tabs* menu list them.

## [1.5.0.0]

### Added

- **IDE**
  - Diagnostic Tools (*View ▸ Debug Windows ▸ Diagnostic Tools*) for every program the IDE runs:
    memory and CPU graphs, a lane of events and counters (threads, handles, GDI and USER objects,
    I/O ...); pause, clear, copy and CSV export.
  - Desktops: two ready-made ones, as in RAD Studio - *Default Layout* and *Debug Layout*, the debug
    desktop by default; *Reset Layout* writes both again.
- **Projects**
  - Exception reports (*Project ▸ Options ▸ Linker ▸ Report unhandled exceptions*): a dialog or a
    console message and `<program>.crash.txt` with the exception, every thread's stack by routine and
    source line, earlier exceptions, the modules and the system. The program carries its own symbol
    table, so no map file is needed; the sources do not change.

### Changed

- **IDE**
  - Views
    - Every view's tool bar lies inside the view's frame; the File Explorer's filter box sits on its
      tree.
    - The File Explorer's tool bar shows icons only by default (*Show Captions* in its menu).
    - The default layout has a taller Project Manager group, with the Components view below it.
- **Experts**
  - The Git views' and the AI Assistant's tool bars lie inside the view's frame.

### Fixed

- **IDE**
  - Tool bar buttons are an icon's size again after *Show Captions* is turned off.
  - Desktops: *Reset Layout* also lasts after a restart with *Autosave Desktop* off.

## [1.4.0.0]

### Added

- **IDE**
  - Build configurations: named sets of a project's Compiler, Messages, Linker and Directories
    options, chosen in the Project Manager, the *Project* menu or the status bar; *Configuration
    Manager* and *Build All Configurations*. A new one gets its own output folders; Delphi 6 builds
    the active one as it is. New projects can get Debug and Release (*Preferences*).

### Changed

- **IDE**
  - Compiling
    - *Compile / Build All Projects* close the Compiling dialog after each project that succeeds and
      report at the end.
    - The Compiling dialog stays open until the program header and debug information are done; that
      step is faster.
- **Experts**
  - AI Assistant: makes project and form files through the IDE's wizards, so programs get their
    resource file and options.

### Fixed

- **IDE**
  - Project Manager
    - A right click on an item, or on one in a package editor, enables the menu for that item.
    - Opening a group without a desktop file shows the active project's main form.
- **Refactoring**
  - Encapsulate Field, Extract Constant and Introduce Variable: the check box no longer touches the
    band of the buttons.

## [1.3.0.0]

### Added

- **Debugger**
  - Remote debugging with D6 Studio Remote Debugger (`D6RemoteDebugger.exe`, Windows XP or later):
    *Run ▸ Parameters ▸ Remote*, the program and its packages sent when they differ; *Attach to
    Process* on that computer, and *Find* for the computers that run it. For trusted networks.
- **Experts**
  - AI Assistant: works with whole projects - opens and closes projects and groups, makes
    applications, packages, forms and units through the IDE's wizards, removes, deletes and renames
    files, builds, runs and debugs (breakpoints, stepping, call stack, evaluation) - each step shown
    to you first.
- **Setup**
  - Installs `D6RemoteDebugger.exe` into `Bin`; uninstalling removes it and its settings.

### Changed

- **IDE**
  - A project an expert makes through the Tools API gets its `.res`.
  - Markdown preview: larger text (11 pt); its font is in *Editor Options ▸ Display ▸ Fonts*, every
    font box beginning with *(Default)*.
  - Components view: the letter bar is at the right by default.
- **Debugger**
  - *Attach to Process*: a *Computer* box with its history, a *Filter* box, each process's icon and
    main window's title, a *Help* button.
- **Experts**
  - AI Assistant: compiles projects that are not open and saves the files it changed, with your
    approval.
- **RTL/VCL**
  - `crHandPoint` is Windows' own link pointer, following the pointer scheme and size.
- **Demos**
  - The OTA demo's self-test checks an expert's data module and each IDE's way with a new project's
    `.res`.

### Fixed

- **IDE**
  - A data module or frame an expert makes is a real data module or frame.

## [1.2.1.0]

### Added

- **IDE**
  - *Help ▸ Release Notes* opens these notes at your version.
- **Debugger**
  - Visualizers: components and controls, menu items, exceptions, events, lists and collections,
    `TBits`, tree nodes and list items, streams, interfaces, fonts, pens and brushes with a swatch,
    bitmaps, icons, pictures, threads, `HWND`, messages by name, registry and ini objects, byte
    arrays, variant arrays, `TRect` / `TPoint` / `TSize`, `TGUID`, `HRESULT`, file and system times,
    aliases of `TDateTime`, datasets and fields - each on *Debugger Options ▸ Visualizers*.
  - Expressions take `as` and index variant arrays (`V[1, 2]`).
  - The call stack and the crash report name C++ routines and operators (MidasLib's).

### Changed

- **IDE**
  - The main window's class is Delphi 6's `TAppBuilder`, so experts find it; with CnWizards it keeps
    its title bar and the desktops box.

### Fixed

- **Code editor**
  - Inline values keep the letters a file's code page lacks.
- **Experts**
  - CnPack's Form Design Wizard no longer stalls the IDE twice a second while a form is open.
  - F1 on an expert's message shows the expert's help, as in Delphi 6.

## [1.2.0.0]

### Added

- **Debugger**
  - Memory Leaks: *Record Stacks* adds FastMM4's FullDebugMode under the define `FULLDEBUG` and runs
    the program again, after asking.
- **Test Explorer**
  - DUnit's tests in the IDE: run all, the failed or the chosen ones, debug them or run them with
    coverage (per file, routine and line); results in the gutter; *Run tests after a save*; *Test
    Project* and *Test Case* in New Items. Uses the DUnit on Delphi 6's library path.
- **Help**
  - D6 Studio's own WinHelp file: *Help ▸ D6 Studio Help*, and F1 in dialogs, Options pages and views.

### Changed

- **Help**
  - The Help menu opens Delphi 6's language help files one by one, and F1 in the code editor looks
    the word up in them; *Delphi Help* and *Delphi Tools* are gone.

### Fixed

- **IDE**
  - The menu bar no longer flickers when the mouse sweeps over it.
- **Code editor**
  - Adding a unit to a program's or library's uses clause no longer adds a second `uses`.

## [1.1.1.0]

### Added

- **IDE**
  - Desktops: *Reset Layout* in *View ▸ Desktops* and in the desktops' menu.
- **Debugger**
  - Memory Leaks view: FastMM4's leak report by module, with allocation stacks in FullDebugMode and
    *Go to Code*; *Project ▸ Options ▸ Compiler ▸ Report memory leaks on exit* (on).
- **Profiler**
  - *Run ▸ Profile*: a sampling profiler without the debugger; the Profiler view with routines, call
    tree, callers and a flame graph; each line's share in the editor; profiles kept, opened and
    compared.
- **Experts**
  - AI Assistant: the providers and models are a list you can edit (*Settings ▸ Edit the list...*),
    applied at each save; OpenAI-compatible services can be added.

### Changed

- **IDE**
  - Menus: Edit and View are grouped (*Edit ▸ Form Designer*, *Line*, *Selection*; *View ▸ Code
    Tools*), and the editor's menu has *Go To*. Commands and shortcuts are unchanged.

### Fixed

- **Experts**
  - AI Assistant: Settings shows its errors over the dialog.
- **RTL/VCL**
  - FastMM4's FullDebugMode leak report no longer ends in runtime error 203 for classes with type
    information.

### Removed

- **IDE**
  - Menus: *View ▸ Zoom*, *View ▸ Sticky Scroll* and *View ▸ Toolbars*; the zoom bar, its shortcuts
    and *Editor Options* remain, *Customize...* is on the tool bar's menu.

## [1.1.0.5]

### Added

- **IDE**
  - Components view
    - Favourites: its star or *Add to Favourites*, in a *Favourites* category.
    - *Classic Look* in its menu.
    - Shift+Enter or a Shift+double click adds a component beside the last.
  - *Show Captions* in a view tool bar's menu.

### Changed

- **IDE**
  - Components view: the modern look has the classic layout; *Reset Usage Statistics* is in its menu
    only.
  - The views' tool bars show captions beside their icons (not the Components view).

### Fixed

- **IDE**
  - Components view: no grey ground in its header and status line, no marks when resized.
  - The package editor and the Resources view keep their selection marked when unfocused.
  - File Explorer: the filter box no longer flickers on resize.

## [1.1.0.4]

### Added

- **IDE**
  - The release notes open in a tab at a new version's first start (*Preferences ▸ Show release notes
    after an update*).

### Changed

- **IDE**
  - Components view: an "Ab" *Letter Bar* button and a clear button back to *All Components*; the list
    starts at its first component again.
- **Components**
  - New smooth, coloured palette icons.

## [1.1.0.3]

### Added

- **IDE**
  - Components view
    - A tool bar: the sort orders, *Match Anywhere*, *Letter Bar*, *Properties* and *Reset Usage
      Statistics*.
    - A letter bar beside the list.
    - Ctrl+Enter jumps to the component's category.

### Changed

- **IDE**
  - Components view: works as the Component Bar expert - a header for the categories with previous and
    next, a filter across all categories, the count and order in the status line.

### Fixed

- **IDE**
  - Components view
    - *Properties* opens its own Options page, as does the Metrics view's *Options*.
    - Long names end in an ellipsis; an added component turns bold at once.

## [1.1.0.2]

### Added

- **IDE**
  - Desktops: a box on the title bar (*Preferences ▸ Show desktops on the title bar*, off by default).
- **Components**
  - Drawing with Direct2D and DirectWrite (Windows 7 and later), GDI+ elsewhere;
    `TW11Theme.RenderEngine` switches it at run time. `FillPath` / `StrokePath`, `TW11Path`,
    `CreateFor` and `TW11PaintEngine` for controls of your own.

### Changed

- **IDE**
  - Desktops
    - A redesigned Desktops dialog: one list with *Apply*, *Save As...*, *Update*, *Rename...*,
      *Delete...*, *Reset Layout* and *Use while debugging*.
    - The Desktops button is fixed at the tool row's right end, its arrow listing the desktops; it is
      no longer in *Customize*.
- **Code editor**
  - *Clean Uses* leaves Delphi 6's own units alone.
- **Components**
  - With Direct2D, text is laid out as Windows 11 lays it out (Segoe UI Variable, colour emoji) and
    rounded clips are smooth; arcs are true arcs with both engines.

### Fixed

- **Components**
  - Painting
    - Resizing no longer leaves stripes of old edges behind (`RedrawOnResize`).
    - Standard VCL controls on a backdrop paint up to ten times faster.
  - W11Demo's `build.ps1` passes the components' folder as the unit path again.

## [1.1.0.1]

### Fixed

- **IDE**
  - Packages
    - With CLX installed, component editors get the VCL's classes (UniDAC's connection editor no
      longer fails), and CLX's components are not offered for VCL forms.
    - *Install Packages* refuses run-time only packages; a package that failed to load no longer
      breaks every later *Add...*.

## [1.1.0.0]

### Added

- **Components**
  - Windows 11 components for Delphi 6: VCL controls drawn as WinUI 3 draws them (buttons, pickers,
    lists, trees, grids, navigation, menus, dialogs, cards, charts ...), the Mica backdrop and title
    bar, light and dark themes, the task bar's features, Windows 11's icons as an image list, a layout
    that follows the window; four palette pages and the W11Demo gallery. Setup installs them; their
    sources are in `components\W11`.

### Changed

- **IDE**
  - D6 Studio turns DEP off for itself where Windows lets it; *Create Bug Report* names the DEP policy.
  - `error.log` notes the version with each error, and bug reports show which versions logged it.
- **Setup**
  - A Components page (AI assistant, Git, Windows 11 components), each on by default; an update
    removes what is left out.

### Fixed

- **IDE**
  - A file opened in the background while no page was shown now shows.
- **Form designer**
  - Zooming a form whose panels or pages lie on each other is fast again.
- **Setup**
  - Updates and uninstallation wait for programs that hold Delphi 6's run-time packages to close.

## [1.0.9.3]

### Added

- **IDE**
  - Unit dependency graph: the Diagram tab's *Units* mode and *Project ▸ Unit Dependencies*, circular
    references in red, *Why Does A Use B?*.
  - Bookmarks view (*View ▸ Bookmarks*): every open file's bookmarks, named with F2, with navigation
    across files.
- **Debugger**
  - Visualizers: `TDateTime` / `TDate` / `TTime`, `TColor` with a swatch, `TStringList`, Variants and
    sets (*Debugger Options ▸ Visualizers*).

### Fixed

- **IDE**
  - Packages
    - *Install Component* and the package editor's *Add* name a folder they cannot write to before
      they change anything.
    - With the Integrated Translation Environment (`dclite70`) installed, later packages (UniDAC ...)
      and D6 Studio's experts load again.
- **Setup**
  - Users can write to Delphi 6's `Lib` and `Projects`, so components install without administrator
    rights; uninstalling puts the permissions back.

## [1.0.9.2]

### Added

- **Code editor**
  - Code inspections: warnings for likely mistakes (a free outside try ... finally, `Format` arguments
    that do not match, an empty except, an unset Result, a missing `inherited`, `with` ...), an amber
    wavy line, *[Warning]* rows and quick fixes (*Editor Options ▸ Inspections*).
  - Type Hierarchy (*Search ▸ Type Hierarchy*, Ctrl+H): ancestors, descendants and members; override
    markers in the gutter.
- **Debugger**
  - Inline values: the variables' values at the lines' ends while stopped, changed ones in another
    colour (*Debugger Options ▸ General ▸ Show values inline*).

### Fixed

- **IDE**
  - Packages: design packages in Delphi 6's `Bin` that add menus load after the main window, as in
    Delphi 6.
- **Code editor**
  - The execution point's, a breakpoint's and the error line's text take their configured colour.
  - The tip over an error or faded code shows that item's message.
- **Experts**
  - Menu icons whose transparent colour is given palette-style draw correctly (UniDAC's).
- **RTL/VCL**
  - A page control with button tabs draws its pages' background under the visual styles again.

## [1.0.9.1]

### Added

- **Code editor**
  - Navigation
    - Call Hierarchy (*Search ▸ Call Hierarchy*, Shift+Ctrl+Alt+H): callers and callees, through
      virtual overrides too.
    - Peek Definition (*Search ▸ Peek Definition*, Alt+F12): the declaration in an editable window
      under the line.
    - Go to Symbol (*Search ▸ Go to Symbol*, Ctrl+T): any symbol of the group by a part or the
      capitals of its name.
  - Completion offers the names of units not used yet and adds the unit (*Complete names from all
    units*).

### Changed

- **IDE**
  - IDE Insight: also finds the editor's and designer's commands and every Options setting; one
    *Recently Used* list whose entries can be removed.
  - Diagram tab: wraps its rows again at each zoom; *Zoom to Fit* finds the largest fit.
- **Code editor**
  - Ctrl+T is *Go to Symbol* in the *Default* key mapping.
- **Demos**
  - The OTA demo's self-test checks its key bindings on Ctrl+N and Ctrl+Backspace.

## [1.0.9.0]

### Added

- **IDE**
  - Search and replace
    - *Search ▸ Replace in Files* (Shift+Ctrl+H), with regular expressions, previewed in the
      Refactorings view.
    - *Find in Files* takes regular expressions.
  - Refactorings view: a check box on each file and change, *Side by Side*.
- **Code editor**
  - Comments as documentation in code tips: the comment above or after a declaration, or a `///` XML
    doc comment.
  - Unused code faded (units, locals, private members, routines nothing calls), with hints and quick
    fixes.
  - Code Lens: how many places name each declaration; a click lists them.
  - Parameter names before a call's arguments (off by default).

### Changed

- **IDE**
  - *Editor Options ▸ Display*: the editor font in a group of its own, with a sample.
  - Search path boxes and other name boxes complete folders and take drops.
  - The views' submenu of places is named *Docking*.

### Fixed

- **IDE**
  - Refactorings view: its preview has the flat frame.
- **Code editor**
  - The pointer over a Ctrl link stays the hand while the mouse moves.

## [1.0.8.0]

### Added

- **IDE**
  - IDE Insight (*View ▸ IDE Insight*, Ctrl+.): finds and runs commands, files, Options pages,
    components and desktops.
  - *Undo* and *Redo* on the code editor's and the designer's bar.
- **Code editor**
  - Quick fixes for Error Insight's errors (Alt+Enter, a light bulb): a misspelled name, a missing
    unit, a declaration, a missing token and more.
  - Sticky scroll of the enclosing sections, classes, routines and blocks (*Editor Options ▸ Display*).

### Changed

- **IDE**
  - *View ▸ Component List* uses the common list dialog, with a filter and full-size icons.

### Fixed

- **IDE**
  - *Project ▸ Options ▸ Packages ▸ Components* shows the palette icons and only *Close*.

## [1.0.7.0]

### Added

- **IDE**
  - *Tools ▸ Import Delphi 6 Settings...*: a one-way import of what D6 Studio keeps apart (options,
    colours, key mapping, tools, history ...), offered at the first start.
  - Experts: *Environment Options ▸ Experts* enables, disables, adds, removes and orders the DLL
    experts.
  - Project Manager: *Package Editor* on a package.

### Changed

- **IDE**
  - Shares with Delphi 6 the installed packages, the DLL experts and their settings, the library
    paths, the environment variables, the palette, the Object Repository and the templates: a change
    in either IDE is in both.
  - The views' places are in a *Dock* submenu.
- **Setup**
  - The AI assistant and Git experts are registered in Delphi 6 too.
- **Demos**
  - The OTA demo expects Delphi 6's key for the experts.

### Removed

- **Setup**
  - `migrate.exe` and its entries in the Tools menu and Setup: *Import Delphi 6 Settings* replaces
    them.

## [1.0.6.4]

### Fixed

- **IDE**
  - Packages: a design package that fails to load or register is logged in `error.log`; packages
    listed as *(Untitled)* show their own description.

## [1.0.6.3]

### Changed

- **IDE**
  - Object Inspector: its status line lies inside its list's frame.

### Fixed

- **Sources**
  - `D6Studio.dpr` builds in Delphi 6's IDE: its `D6Studio.dof` is included.

## [1.0.6.2]

### Changed

- **IDE**
  - Views
    - Their tool bars have small icon-only buttons with hints.
    - The Browser's references and the Refactorings view's changes show the *Go to Line* icon.

### Fixed

- **IDE**
  - *View ▸ Browser* opens at once on large projects.

## [1.0.6.1]

### Added

- **IDE**
  - File Explorer view: the project's folder and pinned ones, a filter, live updates, file
    operations, sync with the editor, files dragged out.
  - Project Manager: files dropped on it go into the active project.
  - Markdown: a *Preview* tab, rendered live, links followed, text copied, zoom, F12.
- **Code editor**
  - Markdown highlighting.

### Changed

- **IDE**
  - *Check for Updates* shows a release's links, lists and tables as plain text.

### Removed

- **IDE**
  - *View ▸ Diagram* and *View ▸ History*: the page's tabs show them.

## [1.0.6.0]

### Added

- **IDE**
  - A filter box in *View ▸ Units*, *View ▸ Forms*, *Remove From Project* and the other lists of names.
  - Code metrics, as in RAD Studio (*Project ▸ Metrics*): size, complexity, coupling, Halstead,
    maintainability; the Metrics view, HTML and CSV export.

### Changed

- **IDE**
  - Docking: dock guides, as in Visual Studio; a view docks only on a guide, anywhere else it floats.
  - Components view: filters as you type in its list, with a status line; used components are bold
    in both looks.
- **Code editor**
  - Line numbers on every 5th line.

## [1.0.5.1]

### Added

- **Code editor**
  - Macros
    - A recorder (*Edit ▸ Macros*, Shift+Ctrl+R, Shift+Ctrl+P), with repeated play.
    - The Macro Library view, with `.d7macros` export and import.

### Changed

- **Code editor**
  - Line numbers: every 10th line by default, every line, or hidden.

## [1.0.5.0]

### Added

- **IDE**
  - Docking: an auto-hidden view that has slid out can be resized.
  - *Help ▸ Create Bug Report...*: `bugreport.txt`, ready for a GitHub issue.
- **Code editor**
  - Refactorings (*Edit ▸ Refactor*): Rename (F2, forms too), Declare Variable / Field, Find Unit,
    Extract Method, Introduce / Inline Variable, Change Parameters, Extract Resource String, Extract
    Constant, Convert to Format, Implement Methods, Encapsulate Field, Complete Case, Remove With,
    Clean Uses, Safe Delete, Const Parameters, Rename Unit, Move to Unit, Pull Members Up / Push
    Members Down - previewed in the Refactorings view, applied in one undo step.
  - *Sync Edit* of the names repeated in a selection.
  - Minimap: can show the whole file or be large; a drop-down on the page bar has its switches.
- **Setup**
  - Installs `bugreport.exe`, the bug report from the command line (`bugreport -?`).

### Changed

- **IDE**
  - Tabs and captions
    - File tabs: the close box on hover, a green dot for a modified file, no `*` in the title.
    - A 1 px line under the chosen tab; smaller, centred buttons on the views' captions.
  - *Check for Updates* says whether you have the latest release or a newer build.
- **Code editor**
  - A 1 px line between the scroll bars, the minimap and the code.
  - A file undone back to its saved text is no longer modified.

### Fixed

- **IDE**
  - Trees with check boxes draw the chosen item's frame whole.
- **Code editor**
  - Minimap: its box stays right with *Cursor beyond EOF*.
  - Folding: the folded code's tip has the theme's background.
- **Form designer**
  - Closing a form while one of its editor windows is open no longer can crash.

## [1.0.4.1]

### Added

- **IDE**
  - Docking: views dock inside the editor area, beside the code or the designer.
- **Form designer**
  - Snap lines by text: baselines and the starts of text (*Snap to captions and text*).

### Changed

- **IDE**
  - Docking: a view dropped over the editor docks there instead of floating.
  - The *Window* menu is now *Tabs*, with *Next Tab* / *Previous Tab* and the floating windows.

## [1.0.4.0]

### Added

- **IDE**
  - File tabs: can go into several rows.
  - Paths
    - Boxes of file and folder names complete them and take drops.
    - The search path editor has *Edit as text*, drops, *Make Relative* and *Make Absolute*.
  - *Install Packages ▸ Show in Folder*.
  - *Configure Tools ▸ Export...* and *Import...*.
- **Code editor**
  - Flow-control words and identifiers of your own in colours of their own.
  - Lines and selections
    - *Edit ▸ Line*: case changes, *Sort Lines*, *Surround With*.
    - A selection button with a menu of what applies to the selection.
- **Form designer**
  - *Hide Non-Visual Components*.
- **Debugger**
  - CPU view: a menu to copy lines, *Open in Editor* and *Go to Address...* (Ctrl+G).

### Fixed

- **IDE**
  - File tabs
    - The *Back* and *Forward* drop-downs open their lists again.
    - A tab no longer shows round the tabs' scroll arrows.
  - *Configure Tools* no longer crashes with GExperts' dialog enhancements.
- **Code editor**
  - No empty *Git* submenu at the end of its menu.

## [1.0.3.4]

### Added

- **Code editor**
  - Minimap: the lines in view, the caret, the selection, matches and errors, and a tip of the code.
  - Folding: Pascal code folds as in RAD Studio (sections, routines, uses clauses), with a tip of the
    folded code and the Shift+Ctrl+K keys.

### Changed

- **Code editor**
  - Folding: *Fold Methods* folds from the heading; *Fold All* folds every level.

### Fixed

- **Code editor**
  - Folding: turning it off shows the folded lines.

## [1.0.3.3]

### Changed

- **IDE**
  - Lighter tool bar separators.
- **Code editor**
  - Folding and change bars on by default.
- **Form designer**
  - Designer tool bar: Scale, Tab and Creation Order, Flip Children, Lock, Bring to Front, Send to
    Back, Align, Size, Align to Grid and the ten alignments; new icons.

### Fixed

- **Form designer**
  - Designer tool bar: the alignment commands are disabled when there is nothing to act on.

### Removed

- **IDE**
  - The floating Alignment Palette: its buttons are on the designer's bar, *Edit ▸ Align...* stays.

## [1.0.3.2]

### Added

- **RTL/VCL**
  - Image lists with images at several sizes for the display scale (`AddImageListResolution`,
    `LoadImageListResolutions`, `ClearImageListResolutions`).
  - `ShellAPI`: `SHGetStockIconInfo` with the `SIID_` numbers, `SHDefExtractIcon`.
- **Setup**
  - Installs ModernDemo and the OTA demo into Delphi 6's `Demos`.
- **Demos**
  - ModernDemo, a tour of the modernized RTL/VCL in the style of Windows 11's Settings; the OTA demo
    joins the demos.

### Fixed

- **IDE**
  - The tab order of a package's *Directories/Conditionals*.
- **RTL/VCL**
  - A scaled image list keeps its images sharp, with their alpha, when one is inserted or moved.

## [1.0.3.1]

### Changed

- **IDE**
  - *Preferences ▸ User interface* is wider; its font boxes show long names.

## [1.0.3.0]

### Added

- **IDE**
  - *Project ▸ Options ▸ Application*: *DPI awareness* and *Execution level*.

### Changed

- **IDE**
  - A new console application links `{$R *.res}`.

### Fixed

- **IDE**
  - Manifests
    - Programs are per-monitor V2 DPI aware by default: no more blurring.
    - The manifest declares Windows Vista to 11, `asInvoker` and long paths.
    - The warnings name only what is missing; a program without `{$R *.res}` gets a warning.
    - A program with a manifest of its own no longer also gets D6 Studio's.
  - Sources compile in the code page the program's manifest decides.
- **Code editor**
  - Pascal code no longer turns all into the reserved words' colour to the end of the file.
- **RTL/VCL**
  - The manifests of `ModernMan` and `ModernManUtf8` are language-neutral, so a duplicate is reported.

## [1.0.2.2]

### Fixed

- **RTL/VCL**
  - Pressing Alt no longer erases buttons, check boxes and radio buttons under the visual styles.

## [1.0.2.1]

### Changed

- **IDE**
  - Updates: the dialog shows the notes of every version since yours.
  - The debugger views' font is *Preferences ▸ Fixed-size font*.

## [1.0.2.0]

### Added

- **IDE**
  - Updates: *Help ▸ Check for Updates...* and a daily check at start-up - the release notes, a
    checked download and an update in place that keeps the settings.

## [1.0.1.1]

### Fixed

- **IDE**
  - Docking: a group's title bar no longer flashes at a click on its tab.

## [1.0.1.0]

### Changed

- **Code editor**
  - Names by kind and the completion list's kinds can be bold, italic or underlined.

## [1.0.0.0]

The first release.

### Added

- **IDE**
  - An IDE for Delphi 6 projects in one main window: the code editor and the form designer as pages,
    the views in tabbed dock groups with auto hide, floating groups and desktops. Delphi 6's menus,
    keys, option pages and dialogs; Delphi 6's compiler, design packages and experts, Delphi 1-3's
    experts and version control managers too.
  - The running Windows' look (visual styles, flat menus and tool bars, modern icons, light and dark
    themes) and UTF-8 as its code page.
- **Code editor**
  - Any encoding, colour themes, names coloured by kind, folding, a navigation bar, multiple carets,
    highlights, scroll bar markers, typing aids and zoom; a class diagram for every unit and a history
    of every file.
- **Code insight**
  - Error Insight in the compiler's words, completion as you type, tips coloured as code, value tips
    as trees.
- **Formatter**
  - *Format Source* and *Format Project Sources* with RAD Studio's options and presets.
- **Form designer**
  - Forms in the main window in their run-time frame: live moves and sizes, zoom, snap lines, undo and
    redo, the form positioner; any character in captions and strings.
- **Object Inspector**
  - Check boxes for Booleans, pictures of *Align* and *Alignment*, Unicode strings.
- **Projects**
  - UTF-8 and UTF-16 sources compile; resource scripts compile when they change; *View ▸ Resources*
    edits the `.res`. Programs get a visual styles manifest, a modern header and UTF-8 as their code
    page by default; a Win64 target builds with RAD Studio's compiler.
- **Debugger**
  - Local Variables and the Watch List as trees that keep what you opened.
- **Experts**
  - Experts' windows dock like D6 Studio's views, and expert packages unload safely.
  - AI Assistant (*View ▸ AI Assistant*): a chat that reads, edits and compiles the code and changes
    forms, asking before every change.
  - Git (*View ▸ Git*, *View ▸ Git History*): the changes, history, diffs and blame of the project's
    repository.
- **migrate**
  - Carries an existing Delphi 6 configuration into D6 Studio's settings.
- **RTL/VCL**
  - Delphi 6 Update 1's RTL and VCL, modernized and binary compatible: UTF-8 code page
    (`ModernManUtf8`), per-monitor DPI V2 (`ModernMan`), the Common Item Dialog, task dialogs, modern
    pickers and views, placement on every monitor, the Windows API up to Windows 11, FastMM4, fixes of
    Delphi 6's bugs.
- **Setup**
  - Installs into Delphi 6 with Update 1 and patches its RTL/VCL from differences, after checking each
    file, with a backup; uninstalling gives Delphi 6 its files back.
  - Updates in place, keeping the settings.
  - Installs Microsoft's WinHelp viewer for Delphi 7's help.

[Unreleased]: https://github.com/tony2u/d6studio/compare/v2.2.2.3...HEAD
[2.2.2.3]: https://github.com/tony2u/d6studio/compare/v2.2.2.2...v2.2.2.3
[2.2.2.2]: https://github.com/tony2u/d6studio/compare/v2.2.2.1...v2.2.2.2
[2.2.2.1]: https://github.com/iznoguuud/d6studio/compare/v2.2.2.0...v2.2.2.1
[2.2.2.0]: https://github.com/iznoguuud/d6studio/compare/v2.2.1.0...v2.2.2.0
[2.2.1.0]: https://github.com/iznoguuud/d6studio/compare/v2.2.0.0...v2.2.1.0
[2.2.0.0]: https://github.com/iznoguuud/d6studio/compare/v2.1.0.0...v2.2.0.0
[2.1.0.0]: https://github.com/iznoguuud/d6studio/compare/v2.0.0.0...v2.1.0.0
[2.0.0.0]: https://github.com/iznoguuud/d6studio/compare/v1.9.5.4...v2.0.0.0
[1.9.5.4]: https://github.com/iznoguuud/d6studio/compare/v1.9.5.3...v1.9.5.4
[1.9.5.3]: https://github.com/iznoguuud/d6studio/compare/v1.9.5.2...v1.9.5.3
[1.9.5.2]: https://github.com/iznoguuud/d6studio/compare/v1.9.5.1...v1.9.5.2
[1.9.5.1]: https://github.com/iznoguuud/d6studio/compare/v1.9.5.0...v1.9.5.1
[1.9.5.0]: https://github.com/iznoguuud/d6studio/compare/v1.9.4.2...v1.9.5.0
[1.9.4.2]: https://github.com/iznoguuud/d6studio/compare/v1.9.4.1...v1.9.4.2
[1.9.4.1]: https://github.com/iznoguuud/d6studio/compare/v1.9.4.0...v1.9.4.1
[1.9.4.0]: https://github.com/iznoguuud/d6studio/compare/v1.9.3.2...v1.9.4.0
[1.9.3.2]: https://github.com/iznoguuud/d6studio/compare/v1.9.3.1...v1.9.3.2
[1.9.3.1]: https://github.com/iznoguuud/d6studio/compare/v1.9.3.0...v1.9.3.1
[1.9.3.0]: https://github.com/iznoguuud/d6studio/compare/v1.9.2.0...v1.9.3.0
[1.9.2.0]: https://github.com/iznoguuud/d6studio/compare/v1.9.1.0...v1.9.2.0
[1.9.1.0]: https://github.com/iznoguuud/d6studio/compare/v1.9.0.1...v1.9.1.0
[1.9.0.1]: https://github.com/iznoguuud/d6studio/compare/v1.9.0.0...v1.9.0.1
[1.9.0.0]: https://github.com/iznoguuud/d6studio/compare/v1.8.1.2...v1.9.0.0
[1.8.1.2]: https://github.com/iznoguuud/d6studio/compare/v1.8.1.1...v1.8.1.2
[1.8.1.1]: https://github.com/iznoguuud/d6studio/compare/v1.8.1.0...v1.8.1.1
[1.8.1.0]: https://github.com/iznoguuud/d6studio/compare/v1.8.0.0...v1.8.1.0
[1.8.0.0]: https://github.com/iznoguuud/d6studio/compare/v1.7.1.1...v1.8.0.0
[1.7.1.1]: https://github.com/iznoguuud/d6studio/compare/v1.7.1.0...v1.7.1.1
[1.7.1.0]: https://github.com/iznoguuud/d6studio/compare/v1.7.0.0...v1.7.1.0
[1.7.0.0]: https://github.com/iznoguuud/d6studio/compare/v1.6.6.2...v1.7.0.0
[1.6.6.2]: https://github.com/iznoguuud/d6studio/compare/v1.6.6.1...v1.6.6.2
[1.6.6.1]: https://github.com/iznoguuud/d6studio/compare/v1.6.6.0...v1.6.6.1
[1.6.6.0]: https://github.com/iznoguuud/d6studio/compare/v1.6.5.1...v1.6.6.0
[1.6.5.1]: https://github.com/iznoguuud/d6studio/compare/v1.6.5.0...v1.6.5.1
[1.6.5.0]: https://github.com/iznoguuud/d6studio/compare/v1.6.4.0...v1.6.5.0
[1.6.4.0]: https://github.com/iznoguuud/d6studio/compare/v1.6.3.0...v1.6.4.0
[1.6.3.0]: https://github.com/iznoguuud/d6studio/compare/v1.6.2.0...v1.6.3.0
[1.6.2.0]: https://github.com/iznoguuud/d6studio/compare/v1.6.1.0...v1.6.2.0
[1.6.1.0]: https://github.com/iznoguuud/d6studio/compare/v1.6.0.0...v1.6.1.0
[1.6.0.0]: https://github.com/iznoguuud/d6studio/compare/v1.5.0.0...v1.6.0.0
[1.5.0.0]: https://github.com/iznoguuud/d6studio/compare/v1.4.0.0...v1.5.0.0
[1.4.0.0]: https://github.com/iznoguuud/d6studio/compare/v1.3.0.0...v1.4.0.0
[1.3.0.0]: https://github.com/iznoguuud/d6studio/compare/v1.2.1.0...v1.3.0.0
[1.2.1.0]: https://github.com/iznoguuud/d6studio/compare/v1.2.0.0...v1.2.1.0
[1.2.0.0]: https://github.com/iznoguuud/d6studio/compare/v1.1.1.0...v1.2.0.0
[1.1.1.0]: https://github.com/iznoguuud/d6studio/compare/v1.1.0.5...v1.1.1.0
[1.1.0.5]: https://github.com/iznoguuud/d6studio/compare/v1.1.0.4...v1.1.0.5
[1.1.0.4]: https://github.com/iznoguuud/d6studio/compare/v1.1.0.3...v1.1.0.4
[1.1.0.3]: https://github.com/iznoguuud/d6studio/compare/v1.1.0.2...v1.1.0.3
[1.1.0.2]: https://github.com/iznoguuud/d6studio/compare/v1.1.0.1...v1.1.0.2
[1.1.0.1]: https://github.com/iznoguuud/d6studio/compare/v1.1.0.0...v1.1.0.1
[1.1.0.0]: https://github.com/iznoguuud/d6studio/compare/v1.0.9.3...v1.1.0.0
[1.0.9.3]: https://github.com/iznoguuud/d6studio/compare/v1.0.9.2...v1.0.9.3
[1.0.9.2]: https://github.com/iznoguuud/d6studio/compare/v1.0.9.1...v1.0.9.2
[1.0.9.1]: https://github.com/iznoguuud/d6studio/compare/v1.0.9.0...v1.0.9.1
[1.0.9.0]: https://github.com/iznoguuud/d6studio/compare/v1.0.8.0...v1.0.9.0
[1.0.8.0]: https://github.com/iznoguuud/d6studio/compare/v1.0.7.0...v1.0.8.0
[1.0.7.0]: https://github.com/iznoguuud/d6studio/compare/v1.0.6.4...v1.0.7.0
[1.0.6.4]: https://github.com/iznoguuud/d6studio/compare/v1.0.6.3...v1.0.6.4
[1.0.6.3]: https://github.com/iznoguuud/d6studio/compare/v1.0.6.2...v1.0.6.3
[1.0.6.2]: https://github.com/iznoguuud/d6studio/compare/v1.0.6.1...v1.0.6.2
[1.0.6.1]: https://github.com/iznoguuud/d6studio/compare/v1.0.6.0...v1.0.6.1
[1.0.6.0]: https://github.com/iznoguuud/d6studio/compare/v1.0.5.1...v1.0.6.0
[1.0.5.1]: https://github.com/iznoguuud/d6studio/compare/v1.0.5.0...v1.0.5.1
[1.0.5.0]: https://github.com/iznoguuud/d6studio/compare/v1.0.4.1...v1.0.5.0
[1.0.4.1]: https://github.com/iznoguuud/d6studio/compare/v1.0.4.0...v1.0.4.1
[1.0.4.0]: https://github.com/iznoguuud/d6studio/compare/v1.0.3.4...v1.0.4.0
[1.0.3.4]: https://github.com/iznoguuud/d6studio/compare/v1.0.3.3...v1.0.3.4
[1.0.3.3]: https://github.com/iznoguuud/d6studio/compare/v1.0.3.2...v1.0.3.3
[1.0.3.2]: https://github.com/iznoguuud/d6studio/compare/v1.0.3.1...v1.0.3.2
[1.0.3.1]: https://github.com/iznoguuud/d6studio/compare/v1.0.3.0...v1.0.3.1
[1.0.3.0]: https://github.com/iznoguuud/d6studio/compare/v1.0.2.2...v1.0.3.0
[1.0.2.2]: https://github.com/iznoguuud/d6studio/compare/v1.0.2.1...v1.0.2.2
[1.0.2.1]: https://github.com/iznoguuud/d6studio/compare/v1.0.2.0...v1.0.2.1
[1.0.2.0]: https://github.com/iznoguuud/d6studio/compare/v1.0.1.1...v1.0.2.0
[1.0.1.1]: https://github.com/iznoguuud/d6studio/compare/v1.0.1.0...v1.0.1.1
[1.0.1.0]: https://github.com/iznoguuud/d6studio/compare/v1.0.0.0...v1.0.1.0
[1.0.0.0]: https://github.com/iznoguuud/d6studio/releases/tag/v1.0.0.0
