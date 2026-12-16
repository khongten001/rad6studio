# RAD Studio release notes

RAD Studio is the C++Builder 6 port of [D6 Studio](https://github.com/iznoguuud/d6studio). This
file lists the port's own changes. The shared IDE's features and changes are in
[RELEASE-NOTES.md](RELEASE-NOTES.md) and [source/FEATURES.md](source/FEATURES.md).

The newest version comes first. The version is the one *Help | About* shows and the setup's file
name carries.

## [2.2.2.4] - 2026-12-16

The shared IDE is D6 Studio 2.2.2.3's (d7studio 2.2.2.3): the parameter hint marks the current parameter on a highlighted background only when the routine has more than one parameter, completion no longer offers CLX unit names outside CLX projects, and the Object Inspector's scroll bar shows only when its rows do not fit. A C++Builder 6 form's text in a character set outside the system code page (Korean on a Chinese Windows, for example) now shows at run time as it does at design time.

### Changed

- **Code editor**: parameter hints mark the current parameter on a highlighted background with no frame only when the routine has more than one parameter.
- **Form designer**: the Object Inspector's scroll bar shows only while the properties or events do not fit, and the values get its room otherwise.
- **C++Builder 6**: a Win32 C++Builder project whose Target Windows is Windows 10 1903 or later (UTF-8 code page) gets D6 Studio's manifest - the UTF-8 code page, the visual styles, the DPI awareness and the execution level of Project Options - in its `.res`, before a build or when the options are saved. A new RAD Studio C++Builder project defaults to that Target Windows. C++Builder sources are kept in UTF-8 (without a byte order mark), so their string literals match the program's code page; a source in another code page is converted to UTF-8 when it is opened.

### Fixed

- **Code editor**: completion no longer offers the names of Delphi 6's CLX units (QForms, QGraphics, Qt ...) outside CLX projects.
- **C++Builder 6**: a form's text in Korean (or any characters outside the system code page) showed correctly in the designer but as question marks or garbled text at run time. The project's program now runs in UTF-8 mode (the manifest in its `.res`), and its form's Unicode text displays as designed.

## [2.2.2.3] - 2026-12-16

The shared IDE is D6 Studio 2.2.2.2's: an expert that asks for a project's modules no longer opens all of its units, and a project source changed while it is not open gets no tab until shown. C++Builder 6 Professional (Update 4) is supported alongside Enterprise.

### Changed

- **C++Builder 6 Professional**: supported alongside Enterprise with Update 4; the two editions' Update 4 run-time packages are identical, and the patch applies and restores in a Professional tree (checked with its `bcc32`/`ilink32` on the static-link and VCL checks).

### Fixed

- **IDE**: Opening a project or package no longer opens all of its units in the editor when an expert asks for their modules (Devart
  DataSet Manager does it for every project opened).
- **IDE**: A project source changed while it is not open (a unit added or removed) gets no tab until you show it.

## [2.2.2.2] - 2026-12-16

The shared source tree is D6 Studio 2.2.2.1's (d7studio 2.2.2.1): the Form Designer's snap lines align a control with the text of the Material controls and the Windows 11 components; the AI Assistant's model list is brought up to date and a newer list's changes are merged into the user's file; the Android pages of Project Options can be set on any platform; the palette's columns follow a header resize and cut long text with an ellipsis; XP-style expert menus open at once; a form that starts maximized keeps its controls' anchors.

### Changed

- **Form designer**: snap lines also snap onto the text baseline and the start of the text of the Material controls and the Windows 11 components; a Material control of your own gives the first text its `Paint` writes (or its edit, `TextLineControl`), and a control of any package can answer the message `D6Studio.TextLine`.
- **AI Assistant**: the list of models brought up to date (OpenAI's GPT-6.3 Astra, Qwen 4 and Qwen 3.8, GLM 5.4, Devstral Small 2 and Kimi K3.1 Pro); your own list of providers and models takes the changes of a newer version's list and keeps what you changed, with `providers.base.json` beside it.
- **IDE**: the Android pages of Project Options can be set for a project of any platform; Environment Options Palette follows a resized header column and ends long text with an ellipsis; menus of experts drawn in the XP style open at once instead of painting item after item.
- **Components**: the Windows 11 components give the Form Designer their line of text - the first text a control draws, a header above a field left out (`wtAside`); `TW11Control.TextLine` and `TW11PaintEngine.TextBaseline` for controls and engines of your own.

### Fixed

- **Compiling a Delphi project**: compiling a new or just-opened Delphi project with *Show compiler progress* on could raise an access violation at address 00000000 before the compiler ran: the dialog's new `NoLines` flag was not passed, so the compile work method pointer (nil for a Delphi compile) was bound to it and invoked as a Boolean. The call now passes `False` for `NoLines` and the work separately.
- **RTL/VCL**: a form that starts maximized (`WindowState = wsMaximized`) keeps its controls' anchors, also on panels aligned to its edges, and restores to its normal size and place; the fix is in the C++Builder 6 payload (`patch\Update4`) and the Delphi 6 patch (`patch\Update2`) follows D6 Studio 2.2.2.1's. The IDE, `cb6build.exe` and the experts were rebuilt against the new packages.

## [2.2.2.1] - 2026-12-15

A fix release: Devart's UniDAC design package loads again, and *Help | Create Bug Report* works.

### Fixed

- **A design package that is built on another package talking to the IDE** - Devart's `dclunidac60.bpl`, whose
  required `dcldac60.bpl` builds a menu item while the package initialises (`TDAMenu` asks the Open Tools API for the
  main menu) - loaded before the main window and failed with an access violation in `vcl60.bpl`'s
  `Menus.TMenuItem.Insert`: the UniDAC components were gone from the palette (issue #3). The check that defers the
  IDE experts to after the main window now reads the package's import table and follows the packages it requires
  (`designide` itself aside), so such a package is deferred with them. Reproduced and verified with UniDAC 12.2 for
  C++Builder 6.
- **Help | Create Bug Report** said `bugreport.exe` was missing: Setup built and installed no such tool. It is now
  built by `tools\port\Build-BugReport.ps1`, installed into C++Builder 6's `Bin`, and writes a RAD Studio report
  (RAD Studio's and C++Builder 6's names, `RAD6Studio.exe`, RAD Studio's patch manifest).
- The message for a missing document names RAD Studio, not D6 Studio, and the DEP line of the bug report follows the
  product too.

## [2.2.2.0] - 2026-12-15

The shared source tree is D6 Studio 2.2.2.0's (d7studio 2.2.2.0): the Android runtime's second round - databases
through ADO's components on SQLite, Indy's HTTP and HTTPS, XML, interfaces, actions, frames, more controls, the
common dialogs, a media player and a web browser, speech, background work, Bluetooth and NFC, Android libraries -
the device and log windows, Apply Form Changes and Crash Reports, and the Material controls' palette page. The C++
page builds all of it too, and Setup installs the Material packages, their units and the Roboto font.

### Added

- **The C++ page builds the 2.2 Android runtime**: ADO's components on SQLite and the data-aware controls (DB,
  ADODB, DBCtrls, DBGrids), Indy's HTTP and HTTPS (IdHTTP, IdHTTPHeaderInfo, IdHeaderList, IdURI, IdCoderMIME,
  IdMultipartFormData, IdIOHandler, IdSSLOpenSSL), XML (XMLIntf, XMLDoc, msxmldom, xmldom), ActnList, Mask and
  MaskUtils, ValEdit, ToolWin, MPlayer, SHDocVw, OleCtrls, and the device's AndroidShare, AndroidSpeech,
  AndroidService, AndroidBluetooth, AndroidNfc and AndroidSQLite. Their C++ headers are in `Include\Android\`
  (85 `.hpp`: the 84 runtime units' and `Android.hpp`), written by `tools\hppgen` from the runtime's sources;
  `tests\Run-HppGate.ps1` fails when one is stale.
- **A C++ program compiles only the units it includes**: `#include <DBGrids.hpp>` adds `DBGrids` to the units the
  C++ front end seeds the runtime with, so the program's own units come on top of the form's rather than the
  build carrying every unit the runtime has.
- **The Material controls**: TSwitch, TSlider, TTextField, TSearchBar, TCard, TChip, TChipGroup, TSegmentedButton,
  TFloatingActionButton, TCircularProgress, TMaterialList, TBadge, TBottomNavigation, TTabBar, TBottomSheet,
  TAppBar, TSnackbar, TNavigationDrawer, TMaterialDatePicker and TMaterialTimePicker, on a palette page of their
  own, drawn in Material 3 on the phone, in the form designer and in Windows programs; their run-time and
  design-time packages (`MaterialControls60.bpl`, `dclMaterialControls60.bpl`), their units on the library path
  (`Components\Android`), and Roboto, Android's typeface, which a Material control whose font is a raster font
  draws its text in on Windows - Setup's *Material controls of Android forms* task, on by default.
- **Sixteen Android demos**: `demos\android` has seven more programs - DatabaseDemo (ADO on SQLite, the
  data-aware controls), ActionsDemo, NotesDemo, MediaDemo, WebDemo (TIdHTTP and TWebBrowser), MaterialDemo (the
  Material controls' task list) - and an Android library, LibraryDemo (`.aar`); FormsDemo puts a frame on its
  form twice, DeviceDemo speaks, works in the background, lists Bluetooth's paired devices and reads NFC tags,
  SocketsDemo fetches a page with TIdHTTP. Setup installs them, with `ModernDemo`, `OtaDemo` and the C++ demo, in
  `Demos\RAD6Studio`: `AndroidDemo`, `AndroidDemoCpp`, `ModernDemo`, `OtaDemo`.
- **`tests\IdeUnitPath.ps1`**: the gates take a built IDE's units, its extra units and the packages it was built
  with (statically linked from the package build's `.dcu`), so a test builds against the patched RTL/VCL without
  the machine's own `rtl60.bpl` having to be the same.

### Changed

- **The project options are the `.dof`'s `[RAD Studio]` section** (the port wrote `[D6 Studio]` until 2.1, while
  its demos shipped `[RAD Studio]`): the target platform, the DPI awareness and the rest are read from it, and a
  project whose `.dof` still has `[D6 Studio]` is moved over when it is opened - which is why the demos build for
  Android now instead of being compiled as Windows programs.
- **The demos' `.dof` files** name `[RAD Studio]`, their packages `org.rad6studio.demos.*`, and their version 6.0.
- Setup installs the demos under `Demos\RAD6Studio` and removes the folders earlier versions put straight in
  `Demos`; a Material task left out of an update takes its packages, units and library path out again.

### Fixed

- A form's inline frame in a C++ Android project now stops the build with the reason instead of being left out of the
  form without a word (see *Known limitations*).

### Known limitations

- **A frame inline in a C++ Android form** is not taken yet. A frame's class is Pascal - its components are made by
  the frame's own `_DfmLoad`, and the form's `inline` block only overrides properties on them - while a C++ form
  names the frame's class in the C++ it generates, and the C++ front end has no declaration of that class: the
  runtime's units' headers are generated (`Include\Android`), a project's own Pascal units get none, and the build's
  seeds add the runtime units only. Taking frames needs a header per frame unit, the frame created in the form's
  `_DfmLoad` with the overrides through it, and the frame's unit compiled with the project. Until then such a form
  stops the build with that reason; forms in Pascal take frames, inline and twice on one form.

## [2.1.0.0] - 2026-12-14

The shared source tree is D6 Studio 2.1.0.0's (d7studio 2.1.0.0). The Android runtime grew up - a canvas,
touches and keys, threads, several forms and dialogs, ComCtrls and more controls, sockets, the device's own
features, the light or dark theme and the App Bundle - and the C++ page builds all of it too; the
C++Builder packages, libraries and headers are rebuilt from the modernized RTL/VCL that 2.1 ships.

### Added

- **The C++ page builds the 2.1 Android runtime**: ComCtrls, Grids, Buttons, CheckLst, ImgList, AppEvnts,
  ScktComp, SyncObjs, Clipbrd, ShellAPI, Indy's TCP and UDP clients and servers, and the device's
  AndroidDevice, AndroidNotify, AndroidLocation, AndroidSensors, AndroidCamera and AndroidNet - a C++
  program that uses them finds the classes and their units. Their C++ headers are in `Include\Android\`
  (53 `.hpp`), written by `tools\hppgen` from the runtime's sources; `tests\Run-HppGate.ps1` fails when
  one is stale.
- **Nine Android demos**: `demos\android` is now a project group of nine Pascal programs, one feature each,
  in place of `AndroidDemo`; Setup installs them into C++Builder 6's `Demos\AndroidDemos`.
- **A form's sets in C++**: a `.dfm`'s `Font.Style`, `Anchors` and `BorderIcons` are written as the value
  the runtime keeps them in (a bit mask, the elements' bits in Delphi's order), so a C++ form with a bold
  font or anchors builds and shows as designed instead of failing at `[]`.

### Fixed

- **`Show`, `Hide` and `Visible` of a form, in C++**: the runtime's `TCustomForm` declares them again
  (the Pascal compiler mangles them `Show$TCustomForm`, `Hide$TCustomForm`, `SetVisible$TCustomForm`), and
  the C++ front end resolved a call by the plain name to `TControl`'s declaration - which only sets the
  flag -, so a form made in C++ (a `new TForm`, or a VCL project's `Form1`) attached nothing and the
  program showed an empty screen. The most-derived declaration is taken, as the Pascal compiler takes it.
- **The debug key** is `%LOCALAPPDATA%\D6Studio\Android\debug.key`, D6 Studio 2.1's: the Delphi page,
  the C++ page and `d6build`/`cb6build` sign with one key, and the key of 2.0.0.0 (in
  `%LOCALAPPDATA%\D6Studio\android-debug.key`, or in the settings folder) moves there the first time.
- The C++ DFM writer skips the properties the runtime reads from the form itself, as 2.1's form text
  writes them (`Position`, `PixelsPerInch`, `TextHeight`, `AutoScroll`, `State` ...), so a designer's
  form loads in a C++ program as it does in a Pascal one.

## [2.0.0.0] - 2026-12-14

The shared source tree is D6 Studio 1.9.6.0's (d7studio 2.0.0.0). **2.0.0.0 is the family's version number
from here on: both pages build Android programs** - the Delphi page from Pascal, the C++ page from
C++Builder 6's C++ through RAD Studio's own C++ front end.

### Added

- **A new C++ Android project is a C++Builder VCL project** (1.9.8.0): *File | New | C++ Android
  Application* writes `<Proj>.bpr`, `<Proj>.cpp` (`int main()` with `Application->Initialize()`,
  `Application->CreateForm(__classid(TForm1), &Form1)` and `Application->Run()`) and the form unit
  `Unit1.h`/`Unit1.cpp`/`Unit1.dfm` at a phone's design size (360 x 640). The form designer edits
  `Unit1`, and *Run* builds from the project's files - the unsaved form and code included.
- **struct and union values** (`dbc75a0`): copied on a declaration, an assignment, a parameter passed by
  value and a `return`; a struct's struct field is an object of its own, made with the class's constructor
  (a class without one gets `<init>()V`). A member operator may return a struct/union by value; a class
  returned by value is its reference.
- **`String` and `TDateTime` operators** (`dbc75a0`): `+` and `==` on `String`, and `TDateTime`/`TDate`/
  `TTime` are a `Double`, so their arithmetic and comparisons lower.
- **`Set<T>` and `DynamicArray<T>`** (2026-12-14): a set of up to 32 values kept in an int - `<<` inserts,
  `>>` removes, `Contains` tests, `+` union, `-` difference, `*` intersection - and a dynamic array as a
  Java array: `Length`, `High`, `Low`, `a[i]` (read and write) and `a.Length = n` resizing with the old
  elements kept.
- **`cb6build -platform Android`**: a C++Builder 6 project whose target platform is Android is built to its
  `.apk` by the same front end, for a build server (a VCL project or one with a `.dfm` form; signed with
  RAD Studio's debug key).

### Fixed

- `obj.field` resolved the field by its name across every class, so with two classes having an `x` the
  wrong field could be taken (Dalvik refused the class); it resolves in the receiver's class and its bases.
- A global operator definition is reported and skipped as a function, instead of the parser losing what
  follows it.
- One Android debug key per user (`android-debug.key` in `%LOCALAPPDATA%\D6Studio`), as Android's
  `debug.keystore` is one per user: a package built by another copy of RAD Studio installs over the app on
  the device.
- `AndroidRtlDir` also finds the runtime's sources of a development tree and via `D6S_ANDROID_RTL`.

## [1.9.8.0] - 2026-12-14

The shared source tree is D6 Studio 1.9.6.0's (d7studio 2.0.0.0). On the 1.9.7.x line still: the C++
page's Android support is being completed before 2.0.0.0 promises it.

### Changed

- **A new C++ Android project is a C++Builder VCL project**: *File | New | C++ Android Application*
  writes `<Proj>.bpr`, `<Proj>.cpp` (`int main()` with `Application->Initialize()`,
  `Application->CreateForm(__classid(TForm1), &Form1)` and `Application->Run()`) and the form unit
  `Unit1.h`/`Unit1.cpp`/`Unit1.dfm`. The form is a phone's size in the designer - 360 x 640, no
  AutoScroll, as a Delphi Android project's form is (and *File | New | Form* in an Android C++ project
  too) -. The form designer edits `Unit1` - a control dropped is a field in
  `Unit1.h` and an object in `Unit1.dfm`, and a double click writes its handler into `Unit1.h` and
  `Unit1.cpp` -, and *Run* builds the project from its files (the unsaved form and code included),
  installs the package and starts it.
- **The Android C++ front end compiles that VCL source as written**: a quoted `#include` is followed,
  `WINAPI`/`PACKAGE`/`HINSTANCE`/`LPSTR` and `USEFORM`/`USERES` are taken, `extern PACKAGE` globals and
  `__classid(T)` are understood, and `Application->Initialize/CreateForm/Run` become the program's
  bootstrap on Android (the Activity calls `main()`). Out-of-class `TForm1::...` definitions attach to
  their class.

### Fixed

- **One Android debug key per user**, `android-debug.key` in `%LOCALAPPDATA%\D6Studio` (as Android's
  `debug.keystore` is one per user): a package built by a RAD Studio installed in another folder, or by
  an earlier one, installs over the app on the device instead of failing with
  `INSTALL_FAILED_UPDATE_INCOMPATIBLE`; a copy's own key of before is taken over.
- A pure-virtual method (`virtual int area() = 0;`) is kept when the class's other members are
  prototypes, so the C++ demo's `LShape::area` resolves again.

## [1.9.7.0] - 2026-12-14

The shared source tree is D6 Studio 1.9.6.0's (d7studio 2.0.0.0). This is the version where the
**C++ page builds Android too**: a C++Builder 6 project can target Android and be built, run and
debugged from RAD Studio's own C++ front end. It stays on the 1.9.7.x line, below the family's
2.0.0.0, until the C++ page is as complete as the Delphi page's.

### Added

- **Android programs (C++ projects)**: a C++Builder 6 project can target Android and be built, run and
  debugged on a device from RAD Studio's own C++ front end - no .dfm or Delphi required, and C++ code
  and Pascal units can share one package. *File | New | Other...* has *C++ Android Application* (a
  form and the C++ that loads it), and a hand-written `.cpp` whose `main()` builds its UI is built the
  same way. The C++ front end takes single-inheritance classes, `__property`/`__published`,
  pure-virtual methods (`= 0`), pointers with `new`/`delete`, stack objects with destructors,
  `try`/`catch`/`throw`, `String`, enums, `const` members and fixed member operator overloads - and
  refuses, with its reason at the place, what Android does not have (inline `asm`, exports, the Windows
  API, a pointer turned into an integer, templates, message maps, multiple inheritance, a class passed
  by value, `Set<>`/`DynamicArray<>`/static arrays, `?:`, `switch`). The editor's C++ Error Insight
  warns of those for an Android project.
- **C++ debugging**: breakpoints, the steps, the call stack, Local Variables, the Watch List,
  Evaluate/Modify with C++ expressions (`a.b`, `a->b`, `a[i]`, arithmetic, casts, string `==`) and
  stopping at a caught `throw` all work; a C++ *Run* starts the program and attaches the debugger.
- **AndroidDemoCpp**: a C++ demo (*Demos\AndroidDemoCpp*) that tours the supported C++ subset, and the
  Android runtime's C++ headers in C++Builder 6's `Include\Android`. The guide `ANDROID.md` gains a
  *C++ programs* chapter.

### Changed

- The shared IDE changes of D6 Studio 1.9.6.0 come with this release - the Android subsystem, and
  its changes to the form designer, code insight, the debugger and the AI Assistant. See
  [RELEASE-NOTES.md](RELEASE-NOTES.md) and [source/FEATURES.md](source/FEATURES.md).

### Fixed

- A C++ Android form's event handlers survive building and running again: the build keeps a handler
  whether it is written out of the class or inside it, and reads a handler that a double click has
  just made even before the .cpp is saved, so a *Button1Click* whose body calls *ShowMessage* is not
  lost on the next build or reload.

## [1.9.6.0] - 2026-12-13

The shared source tree is D6 Studio 1.9.6.0's (d7studio 2.0.0.0).

This port stays on the 1.9.6.x version, not 2.0.0.0. Android is complete on the **Delphi page** -
RAD Studio opens, builds, runs and debugs Android programs from Delphi 6 Pascal exactly as D6 Studio
does - but the **C++ page does not build Android yet**. 2.0.0.0 will be the family's version only
when both pages do, so that the version does not promise Android for C++ projects before it is there.

### Added

- **Android programs (Delphi projects)**: *File | New | Other...* has *Android Application*, and
  *Project | Options | Application*'s *Target platform* has *Android*. RAD Studio's own compiler
  turns a Delphi 6 program and its units into Android's bytecode (DEX) and writes and signs the
  package (`.apk`); it needs neither RAD Studio, nor Free Pascal, nor Android's SDK. `adb` installs
  and starts the program on the device, and the integrated debugger attaches to it (breakpoints,
  stepping, the Call Stack, watches, Evaluate/Modify). The *Android* tab of Editor Options'
  Inspections page warns of what the compiler refuses. Setup installs the Android runtime's sources
  into C++Builder 6's `Source\Android`, the guide `ANDROID.md` (*Help | Android Programs with RAD
  Studio*) and the Android demo. C++ projects are unaffected: their *Target platform* is still Win32
  or Win64 only.
- **cb6build**: `-platform Android` builds the package as the IDE does; a release keystore's
  password comes from the environment variable `D6BUILD_KEYSTORE_PASSWORD`.

### Changed

- The shared IDE changes of D6 Studio 1.9.6.0 come with this release - the Android subsystem, and
  its changes to the form designer, code insight, the debugger and the AI Assistant. See
  [RELEASE-NOTES.md](RELEASE-NOTES.md) and [source/FEATURES.md](source/FEATURES.md).

## [1.9.5.7] - 2026-12-13

The shared source tree is D6 Studio 1.9.5.5's (d7studio 1.9.5.4).

### Fixed

- **Form designer**: the scroll bars of a list view without a border are no longer black when the
  form is shown. The shared change only; no C++-specific change, and the Toggle Breakpoint work of
  1.9.5.6 stays.

## [1.9.5.6] - 2026-12-12

The shared source tree is D6 Studio 1.9.5.4's (d7studio 1.9.5.3).

### Fixed

- **Toggle Breakpoint**: *Run | Toggle Breakpoint*, F5 and the code editor's menu were enabled for
  Delphi units only, so in a C++Builder project the command stayed grey and F5 did nothing. It now
  works in C++ sources and headers, a page's *Header* tab included - a breakpoint on that tab belongs
  to its .h. The gutter's click, *Run | Add Breakpoint | Source Breakpoint* and the markers follow the
  editor shown, and breakpoints in the source and its header keep their lines when the text is edited.

## [1.9.5.5] - 2026-12-12

The shared source tree is D6 Studio 1.9.5.4's (d7studio 1.9.5.3).

### Fixed

- **C++ console projects**: the new-project template linked a console program as a Windows GUI
  program (`-aa`), so the program had no console: its output was lost and `getchar()` returned at
  once instead of waiting for input. The template now uses `-ap` (console) with the static RTL, as
  C++Builder 6's own console examples do. An existing project needs `-aa` changed to `-ap` in its
  *Linker* options.

## [1.9.5.4] - 2026-12-12

The shared source tree is D6 Studio 1.9.5.4's (d7studio 1.9.5.3).

### Fixed

- **Form designer**: an OpenGL control on a designed form is no longer black until it is moved; a
  form's *BorderWidth* shows as on the running program, a band in the form's colour inside the frame
  under the menu bar.

## [1.9.5.3] - 2026-12-11

The shared source tree is D6 Studio 1.9.5.3's (d7studio 1.9.5.2).

### Changed

- **Start-up screen**: the start-up picture is 450 x 300, as D7 Studio's; the copyright is at its
  bottom right and the package loading at its bottom left.

## [1.9.5.2] - 2026-12-11

The shared source tree is D6 Studio 1.9.5.2's (d7studio 1.9.5.2).

### Added

- **AI Assistant**: *program_input* gives the running program's window keys, typed text, mouse clicks, drags and the
  wheel, then takes its picture; it works with C++ programs too. New tools *list_ide_commands* and *run_ide_command*
  list and run the IDE's commands. Inline completion in the code editor's Pascal units, as in D6 Studio; a C++ source
  still has no inline suggestions.
- **Code editor**: an *Inline completion* check box on Editor Options' Code Insight page turns inline completion on
  or off.

### Changed

- **AI Assistant**: changes are shown where they are made - the code editor at the changed line, the Form Designer
  for a form - and a form's controls are put on the form in the Form Designer rather than created in code.
- **Code editor**: the status bar says *Inline completion on* or *off*, a click turns it on or off, and Alt+\ asks
  for a suggestion at once; typing what a suggestion goes on with keeps it while it is still arriving.

### Fixed

- **AI Assistant**: inline completion no longer shows a model's reasoning before the code, or its answer that nothing
  fits, as the suggestion; *form_screenshot* shows a form's buttons, check boxes, combo boxes and edits as the Form
  Designer does.

## [1.9.5.0] - 2026-12-11

The shared source tree is D6 Studio 1.9.5.0's (d7studio 1.9.5.0).

### Added

- **AI Assistant**: chats named by their model, with *Rename This Chat* and *Regenerate Title*; the window follows the
  active project; *Chats* groups the pinned, the active project's and the others by day, with *Pin This Chat* and
  *Delete Old Chats*; an empty chat offers recent chats and new VCL, console or package projects. New tools
  *list_packages*, *find_component* and *find_unit*, and *search_code* searches the library path. The changes are the
  shared IDE's ([RELEASE-NOTES.md](RELEASE-NOTES.md), 1.9.5.0); no C++-specific change.

### Changed

- **AI Assistant**: its window first opens wider (826 pixels), so the welcome's lines and buttons fit.

## [1.9.4.2] - 2026-12-11

The shared source tree is D6 Studio 1.9.4.2's (d7studio 1.9.4.2).

### Changed

- **IDE**: Target Windows: a project made by C++Builder 6 keeps the system code page (*Windows Vista or later*)
  until you choose otherwise; new projects are still *Windows 10 1903 or later (UTF-8 code page)*, now written into
  their options.
- **RTL/VCL**: the `FastMM4` unit uses FullDebugMode only while the program runs under the debugger of RAD Studio or
  C++Builder 6; run any other way, the program keeps the normal memory manager at full speed. Libraries that list
  `FastMM4` first for speed, such as mORMot, are no longer slowed down.
- **Components**: the Windows 11 components' packages have a file name of their own - `W11Components60.bpl` and
  `dclW11Components60.bpl`; a program built with run-time packages ships `W11Components60.bpl`.

### Fixed

- **Form designer**: collection editors (a status bar's *Panels*, a list view's *Columns* ...) no longer raise an
  access violation at every change to the form while they are open, and their selection follows the form's again.
- **Components**: RAD Studio's IDE no longer stops at start with "Entry Point Not Found" in
  `dclW11Components60.bpl` when another IDE's build of the components comes first on the `PATH`.

## [1.9.4.0] - 2026-12-11

The shared source tree is D6 Studio 1.9.4.0's (d7studio 1.9.4.0).

### Added

- **Inline suggestions in the code editor**, as in VS Code: the AI Assistant's completion shown in grey at the cursor
  (Settings' *Inline completion*); Tab puts it in, Ctrl+Right its next word, Esc dismisses it, Alt+] / Alt+[ step
  through others. *Search ▸ Trigger Inline Suggestion* (Alt+\) and *Search ▸ Inline Suggestions*.
- **AI Assistant**: inline completion with the chat's provider and model, a model of your own, or a code model's
  fill-in-the-middle endpoint (Ollama, LM Studio, Codestral).

A C++Builder page has no inline suggestions: the completion is Delphi's, and it stays out of C++ sources.

### Changed

- **Code editor**: the default font is JetBrains Mono 9, which Setup installs; settings still at the earlier default,
  Courier New 9, take it once.
- **AI Assistant**: the conversation's default font is JetBrains Mono 9.
- **Setup**: installs the JetBrains Mono font for all users; uninstalling leaves it installed.

## [1.9.3.4] - 2026-12-10

The shared source tree is D6 Studio 1.9.3.3's (d7studio 1.9.3.2).

### Added

- **C++ code insight** (issue #2), on the IDE's own index - no extra installation.
  - **Completion** after `.`, `->`, `::` and a plain prefix in `.cpp` and `.h` files, case
    insensitive with case-matching names first; overloads on one row each; `this->`; the members a
    class inherits; a call's return type; a cast's type; the classes of the unit's own header
    (with changes not saved).
  - **Parameter hints** with the parameters as declared - their names, types and default values.
  - **Find Declaration** (and Ctrl+Click) for a member, a type, a variable or a routine, in the VCL
    headers and the file's own declarations.
  - **Tooltip symbol insight**: the declaration under the pointer with its file and line, in the
    code and in the header tab.
  - **Error Insight in C++**: `bcc32 -c` runs in the background for the text on disk, its errors and
    warnings marked where they are; a result that belongs to another text is never shown. The
    status bar counts the errors; the Error List lists the errors and, after them, the warnings.
  - **The navigation bar** for C++: the classes and their methods - also a class the file only
    implements, such as a form's `TForm1`; choosing a class opens the header its declaration is in.
  - **The Diagram tab** for C++: the classes of the file and of its header, with their bases,
    fields, properties and methods; a double click opens the declaration, the header included.
  - **The VCL header index** made once from the umbrella header (`vcl.h` with the extension macros,
    then simpler header sets when that fails), kept in `%LOCALAPPDATA%\RADStudio\CppIndex` and built
    in the background at the first start. When the headers cannot be indexed, the open file's own
    types still answer and the status bar says so once.

### Fixed

- **Tools | Configure Tools's macro functions take a macro variable as their argument**:
  `$PATH($EDNAME)`, `$NAME($EDNAME)`, `$NAMEONLY($EDNAME)` and `$EXT($EDNAME)` give that function's
  value - also when the path holds a blank or parentheses (a folder named `New folder (2)`), and
  nested (`$PATH($DIR($EDNAME))`). A value with a blank is quoted, as C++Builder 6 quotes it.
- **A bcc32 warning is not an error**: the Error List shows it as `[Warning]` after the errors, the
  list's tab does not turn red and the status bar does not count it; its line in the editor and its
  tip come from the warning list.
- **A hover tip in a C++ unit's header tab** shows the declaration, and C++ code has the symbol
  insight tip too; **Cut, Copy and Paste** in a header's tab are enabled and act on the header.

The `.bpr` project model, the C++ form designer, `cb6build` and the Win64 target are unchanged.

## [1.9.3.3] - 2026-12-10

The shared source tree is D6 Studio 1.9.3.3's (d7studio 1.9.3.2).

### Added

- **Project Manager**: *Install* and *Uninstall* on a package's node; *Open*, *Remove From Project*, *Save* and *Save As...* on a unit's node.

### Changed

- **Project Manager**: the context menu shows the chosen node's commands; its separators only where they separate visible items.
- **AI Assistant**: the light colour scheme; the mode, the model and the effort as links in the status line; Ctrl+V and the context menu paste a screenshot.
- **Git**: the Git, Git History and Git Diff views have a status line of their own.
- **Code editor**: the default font is Courier New 9.

### Fixed

- **Tools | Configure Tools**: `$EDNAME` is quoted at both ends, as C++Builder 6's IDE gives it, so a file path with spaces stays one argument; the header's name, when its tab is shown, is quoted too.

The C++ side - `.bpr` projects, the C++ form designer, `cb6build` and the Win64 target - is unchanged.

## [1.9.3.1] - 2026-12-09

### Fixed

- A C++Builder source's header (`.h`) is watched as its `.cpp` is: a change another program makes
  to it asks to reload the module, whether or not the header's tab has been opened yet. Reloading
  reads the header again and leaves the source's text - and its changes not saved - alone; a
  header with changes not saved keeps them as a version of its history.

The C++ side - `.bpr` projects, the C++ form designer, `cb6build` and the Win64 target - is unchanged.

## [1.9.3.0] - 2026-12-09

### Added

- **The AI Assistant at work in the project** (the shared source tree is D6 Studio 1.9.3.0's): command
  lines under rules in `.d7ai\settings.json`, with hooks and the project's own tools; web search and
  web pages; Git staging and commits; skills; notes in `AGENTS.md`; a picture of the running
  program's window; messages sent while it works; history in the message box; tables and find in the
  conversation; each turn's figures; the taskbar signal.
- **Ask About the Exception** in the code editor's AI Assistant submenu and at the end of the Run
  menu, and `/exception`: why the program stopped in the debugger.
- **Floating views** have *Maximize* / *Restore* and *Dock* buttons on the caption; a desktop keeps a
  maximized window maximized.

### Fixed

- Views take a new code editor font at once; a component added from a unit the form did not use yet
  goes into the unit's uses clause at once; RAD Studio's light theme keeps links and the spinner
  readable.

The C++ side - `.bpr` projects, the C++ form designer, `cb6build` and the Win64 target - is unchanged.
## [1.9.2.3] - 2026-12-09

### Fixed

- **Project Options | Version Info reaches the built program again**: the IDE wrote the project's
  `.res` with the version information when a Delphi project was compiled, but a C++Builder project
  was built through another path that did not - so the `.exe` had no version resource, however the
  options said. The C++Builder build now writes the icon and the version information into the
  project's `.res` before `bpr2mak` and `make` link it (and raises the build number first when
  *Auto-increment build number* is on), as Delphi's build does.
- **Tools | Configure Tools passes the header's name** while a C++Builder unit's header is shown
  (`Unit1.h`, its tab): `$EDNAME` was the page's unit file (`Unit1.cpp`), and `$ROW`, `$COL` and
  `$CURTOKEN` were empty because only the unit's code view counted. The macros now come from the
  header - its file, its caret and its word - as C++Builder's IDE gives them.

## [1.9.2.2] - 2026-12-09

### Added

- **Project Options | Forms works for C++Builder projects**: *Auto-create forms* lists the
  `Application->CreateForm` calls of the project's main `.cpp` and *Available forms* the project's
  other forms (frames stay out); `<`, `>`, `<<` and `>>` move them, and OK writes the calls back.
- **Project Options | Application** edits a C++Builder project's `Application->Title` and
  `Application->HelpFile`, and its icon.
- **Project Options | Version Info changes the built `.exe`**: the version options (build number,
  *Include version information*, the keys) are kept in the `.bpr`'s `[IDEOPTIONS]`, as C++Builder
  keeps them, and the project's `.res` gets them before a compile and when the project is saved -
  the linker then writes them into the program. `cb6build` writes them too.
- A `.bpr` that has no `[IDEOPTIONS]` block (RAD Studio's new C++Builder projects have none) gets
  one when an option is saved.

### Fixed

- **A C++Builder source that is not in the system code page**: a `.cpp`, `.c` or header that is
  UTF-8 (with or without a byte order mark) or UTF-16 opens in the system code page when its
  characters fit it, and is written so - `bcc32` has no Unicode encodings, and read a UTF-8 file's
  bytes as the code page (a byte order mark made it fail with *E2206 Illegal character*). Text the
  code page cannot hold stays UTF-8 without a byte order mark. New C++Builder units and form files
  are written in the system code page too, as C++Builder's IDE wrote them.
- **A C++Builder form's text** (`.dfm`) is written with the characters of the system code page, as
  `bcc32` reads it.

## [1.9.2.1] - 2026-12-09

### Changed

- **Autosave before a compile** (*Environment Options | Preferences | Autosave options | Editor
  files*) writes the project options and resources that changed, and a project group that has a
  file - so the files on disk agree with what the compile used, also for a build from the command
  line (`cb6build`). A C++Builder project keeps its options in the `.bpr`, which the Project Options
  dialog writes when it closes.
- **A compile stops when a file cannot be written**: the Messages view says why and nothing is
  compiled.

## [1.9.2.0] - 2026-12-09

### Added

- **The AI Assistant, reworked** (the shared source tree is D6 Studio 1.9.2.0's): a conversation view
  drawn in the code editor's font, changes allowed or denied under their lines, code blocks with Copy
  and Insert at Cursor, a composer for the mode, model and effort, questions answered with a click, a
  task list for longer work, and sub-agents that work on tasks at the same time.
- **The AI Assistant and Git, installed for RAD Studio too**: Setup installs `AiHarness.bpl` and
  `GitExpert.bpl` into C++Builder 6's `Projects\Bpl` and registers them as its design packages, so
  RAD Studio's View menu has *AI Assistant*, *Git* and *Git History*; uninstalling takes them out
  again. (D6 Studio's Setup installs the same experts into Delphi 6.)

### Changed

- **Environment Options | Experts**: after OK with a changed list of experts, RAD Studio offers to
  restart, as their changes apply at the next start.
- **Minimap**: the lines with errors or warnings are marked in their colour.

### Fixed

- **AI Assistant and Git**: the icons' soft edges are no longer drawn too dark; Settings works with no
  provider set up; the commands under `/` show their descriptions in one column; copied diffs, commit
  messages and file names keep characters outside the system code page.

The C++ side - `.bpr` projects, the C++ form designer, `cb6build` and the Win64 target - is unchanged.

## [1.9.1.0] - 2026-12-09

### Fixed

- **The shared source tree follows D6 Studio 1.9.1.0**: a `TW11AdaptiveTrigger` deleted in the form
  designer, or freed in code, no longer reads its states after freeing them (the owner's removal
  notice reaches `Destroy` again inside `inherited Destroy`). RAD Studio's Setup does not install
  the Windows 11 components - `components\W11` is shared with D6 Studio - so nothing else changed.
## [1.9.0.4] - 2026-12-08

### Fixed

- **Chinese, Japanese and Korean folders**: the modernized `SysUtils` keeps `LeadBytes` empty in UTF-8
  mode, so `ExtractFileName`, `ExtractFilePath` and every walker of `ByteType` no longer split a CJK path
  at the wrong byte. Saving a project into such a folder saves it there, and opening a project from one
  works. (The 1.9.0.3 fix covered only the project's name.)
## [1.9.0.3] - 2026-12-08

### Fixed

- **A new project in a folder whose name is Chinese, Japanese or Korean**: the project's name is taken
  from the path byte by byte, so `ExtractFileName` (which splits such a string by `ByteType` in UTF-8
  mode) no longer makes it "The project name must be a valid identifier".
## [1.9.0.2] - 2026-12-08

### Added

- **Win64 target platform** (RAD Studio XE3 or later): *Project | Options | Application | Target
  platform* has *64-bit Windows (Win64)*. A C++Builder project is built with `bcc64` and `ilink64` -
  its objects and the program in the `Win64` subfolder of the project's - and a Delphi project with
  `dcc64`; the Win64 inspections and the tests host follow the platform. A C++Builder project's
  platform is kept in the `.bpr`'s `PLATFORM` macro.
- **C++ Library | Win64 (RAD Studio)** in *Tools | Environment Options*: the *Library path*,
  *Include path* and *Browsing path* of a Win64 build, with RAD Studio's macros (`$(BDS)`,
  `$(BDSINCLUDE)`, `$(BDSLIB)`) expanded. Left empty, RAD Studio's own folders are used.
- **`cb6build -platform Win64`**: a C++Builder project built for Win64 from the command line.

### Fixed

- **RAD Studio's Win64 libraries**: only those the installed RAD Studio has are linked (`dbrtl`
  included; `vclwinx`, `vclimg` and `cp64mt` optional, with older versions' C++ run-time names), the
  packages of *SPARELIBS* are mapped to their `.a` (`tee.lib` -> `Tee.a` ...), and a project's `.dfm`
  files are compiled to `.res` and copied into its `Win64` folder, so a project in a folder with
  spaces links. RAD Studio's unit-scoped headers get aliases (`Chart.hpp` -> `VCLTee.Chart.hpp`).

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
- **A C++Builder project that links its packages statically links again**: *SPARELIBS* gets the
  requirements of the packages it names - `bcbsmp.lib` is built on `vclx.lib`'s `Outline`, and the
  link stopped at `Unresolved external '__fastcall Outline::...'` - and `ImgList.pas` calls
  `msimg32.dll`'s `AlphaBlend` through `GetProcAddress`, so the `-J` object does not import it and
  the link no longer stops at `Unresolved external 'AlphaBlend' ... VCL.LIB|ImgList`.

## [1.9.0.0] - 2026-12-08

### Added

- **The shared IDE is at d6studio 1.9.0.0** (d7studio 1.9.0.0, with 1.8.1.0, 1.8.1.1 and 1.8.1.2):
  the palette bar's categories can be tabs, the title bar has a *Save Current Desktop* button,
  project options are rewritten like the project's files (*Save* / *Save All*, the `.res` rebuilt and
  asked about on close), *Default Project Options* has an Application page, and file associations keep
  the icon Explorer showed for a type.
- **Edit and Continue** for Delphi projects in a group - *Run | Apply Code Changes* (Alt+F10),
  *Run | Restart Routine* and *Project | Options | Linker | Reserve room for Edit and Continue* -
  with the rebuilt `Dialogs.pas` that centers `ShowMessage` and `MessageDlg` on the active form.
- **Windows 11 components at 1.9** (Windows' own notifications, the icons' shapes before Windows 10)
  in the shared sources; the RAD Studio setup still installs neither them nor the AI and Git experts.

### Changed

- **Edit and Continue is not in a C++Builder project's way**: with a `.bpr` active its menu items are
  hidden, the *Reserve room* check box is not shown on the Linker page, and no project of that kind is
  built with room or patched while it runs; `TSdProject.EncRoom` and `TSdEncTools.CanApply` say so too.

### Fixed

- **`ShowMessage` and `MessageDlg` in a C++Builder 6 program** appear centered on the active form, in
  the middle of the monitor when the form is smaller than the message (the patch's `Dialogs.pas`).

## [1.8.0.3] - 2026-12-07

### Fixed

- **The sample components' headers are included by the file they have** - a component from
  C++Builder 6's *Samples* page - `TCCalendar`, `TCColorGrid`, `TCGauge`, `TCDirectoryOutline`,
  `TCSpinEdit` ... - is a C++ unit whose interface is a `.h` (`Ccalendr.h`, `Cgrid.h`,
  `Cgauges.h`, `Cdiroutl.h`, `Cspin.h`), not a Delphi unit's generated `.hpp`: the designer wrote
  `#include <Ccalendr.hpp>`, a file no installation has, and the compile stopped at *Unable to
  open include file*. The designer looks for the unit's header in the include folders - the
  project's own, its `INCLUDEPATH`, the C++ Library page's *Include path*, C++Builder's
  `include` and `include\vcl` - and includes the `.hpp` when it is there, else the `.h`.
- **An existing project's wrong includes are corrected** - a header of a project made with an
  earlier version still says `<Ccalendr.hpp>`; at the next save or build those includes are
  changed to the `.h` the installation has.
- **The sample components' package is linked** - those components live in `bcbsmp.bpi` and
  `bcbsmp60.bpl`, a C++Builder package that has no package info table. The packages a project
  links were read from Delphi packages' info alone, so `PACKAGES` never got `bcbsmp.bpi` and the
  link stopped at `Unresolved external '__fastcall TCColorGrid::TCColorGrid(...)'`. A C++ package's
  units are read from its own exports now, so the package goes into `PACKAGES` (and its `.lib`
  into `SPARELIBS`) as any other component package's does.
- **InterBase components without the InterBase client** - dropping a `TIBClientDataSet`,
  `TIBQuery` ... on a form crashed with an access violation in `dbrtl60.bpl` (`TDataSet.Close`)
  and then in `ibxpress60.bpl` (`TIBCustomDataSet.GetDatabase`) when C++Builder 6 was installed
  without its InterBase Client: the component's constructor loads `gds32.dll`
  (`IBIntf.CheckIBLoaded`) and raises, and its destructor then reads the members it never made.
  An InterBase component whose client is missing (or that cannot be loaded) is now refused with
  a message that names `gds32.dll`, and a component whose constructor fails is taken out of the
  form again instead of being left half made.
- **A package's own packages are linked** - a WebSnap or SOAP component (`TXMLBroker`,
  `TInetXPageProducer` ...) put `webdsnap.bpi` into the project, and the link stopped at
  `Fatal: Unable to open file 'WEBCONST.OBJ'`: WebConst is in `inet.bpl`, which `webdsnap` uses
  through its `inetdb` requirement. The packages a project links now bring the packages they
  require, directly or through another - `inetdb.bpi`, `inet.bpi`, `xmlrtl.bpi`, `dsnap.bpi` ...
  - into `PACKAGES` (and their `.lib` into `SPARELIBS`), as C++Builder's own IDE links them. The
  list also compares whole names, so `dsnap.lib` is no longer taken for present by `webdsnap.lib`.
- **The compiler's *Out of memory* says what it means** - `bcc32` compiles one unit with 64 MB of
  memory, and a unit that includes a large type library's import header - the five Office 2000
  ones, some 15 MB of declarations each - runs out of it; the compiler says only
  `Fatal F1008 ... Out of memory`. The Messages view and `cb6build.exe` now follow that line with
  the reason and the way out: split the components over more units (no more than three Office 2000
  libraries in one) or use COM at run time.
- **A crash is written down** - an access violation no Delphi code catches - one in a package that
  the IDE called, which ended RAD Studio without a word and with nothing in `error.log` - now has
  its faulting address (module, offset and exported symbol) written there, with a minidump
  (`error-<date>-<time>.dmp`) beside the log for a debugger to open; Windows' own reporting still
  follows.

## [1.8.0.2] - 2026-12-07

### Fixed

- **The Components view is at the right again** - 1.8.0.1's default layout made it a tab of the
  Object Inspector's group, behind the Object Inspector at the lower left, so the components seemed
  gone. It has a group of its own at the right again, below the Project Manager's, where
  C++Builder 6 and RAD Studio before 1.7.1.0 had it. A layout that 1.8.0.1 saved is put right at the
  next start, and the Components view keeps the shown or hidden state it had.
- **A theme that kept no colours shows the Light palette** - a theme of the user's whose plain text
  and ground are both `default` - every colour in it Default - painted every character of a `.cpp`,
  `.h` or `.pas` black: no keyword, comment, string or directive colour. Such a theme now gets the
  built-in Light palette, so the syntax colours are back, and the settings are written with it.
- **Chinese, Japanese and Korean text typed into the Object Inspector** - an IME hands an ANSI
  window its characters in the keyboard layout's code page (936 under the Chinese IME), and a
  program whose code page is UTF-8 - RAD Studio's - took them for UTF-8: each became U+FFFD, and
  the form stored `Caption = #65533#65533`. The value edit now reads the IME's result string in
  UTF-16 and puts it in as the process's code page, and decodes a `WM_IME_CHAR` with the keyboard
  layout's code page - what d7studio 1.7.1.1's Utf8Mode does for every ANSI edit; the edit does it
  itself, so the Object Inspector keeps the text even where that RTL build is not in effect.

## [1.8.0.1] - 2026-12-07

### Fixed

- **A C++ project links the packages of its components** - a component whose class comes from a
  run-time package other than `vcl`/`rtl` - `TChart` in `tee.bpi`, `TDBGrid` in `vcldb.bpi`,
  `TQuickRep` in `qrpt.bpi` ... - did not put that package into the project: the form's
  `#include <Chart.hpp>` came from the designer, but `PACKAGES` kept `vcl.bpi rtl.bpi`, and the
  link stopped at `Unresolved external 'Chart::TChart::'`. Saving or building the project now adds
  the package's `.bpi` to `PACKAGES` and its `.lib` to `SPARELIBS`, as C++Builder 6's own IDE does
  when the component is put on a form; an existing project gets them at its next save or build, and
  a project built without run-time packages gets the static `.lib`.
- **An event handler's caret goes into its body** - double-clicking a component in the C++ form
  designer put the caret at the start of the handler's signature in the `.cpp`; it now goes to the
  first line between the handler's braces. A handler with nothing between them gets a blank line
  with a Tab and the caret goes after the Tab - the line a new Delphi handler's empty body has - and
  a second double click finds the line already there. The caret is placed by the line's bytes, so a
  Tab indentation puts it after the Tab.
- **C++ headers from folders shared by every project** - a folder of `.hpp` files added to
  *Environment Options | Library | Browsing path* was not searched by the C++ compiler. The C++
  folders now have a page of their own (below).

### Added

- **C++ Library page** - *Tools | Environment Options* has *C++ Library* beside *Delphi Library*
  (the page that was *Library*), with the Delphi Library page's rows: *Library path*, *Include
  path*, *BPL output directory*, *DCP output directory* and *Browsing path*. The compiler and the
  linker append the two path lists to every C++Builder project's own paths, so a folder of headers
  or libraries that all projects share is set once, without changing each project's options; a C++
  package project's `.bpl` and `.dcp` go to the C++ folders when its options name no folder, and
  the debugger looks for the sources of a C++ program on the C++ browsing path. The defaults are
  C++Builder 6's own (`$(BCB)\include;$(BCB)\include\vcl` and
  `$(BCB)\lib;$(BCB)\lib\obj;$(BCB)\lib\release;$(BCB)\lib\psdk`), and `cb6build` reads the same
  settings from `D6Studio.ini`, so a build server compiles the projects as the IDE does.

The 1.8.0.0 changes are kept.

## [1.8.0.0] - 2026-12-07

### Added

- **The IDE of d7studio 1.8.0.0** - *Project | Options* without an open project opens *Default Project
  Options*, as Delphi 6 does; the Object Inspector's right click selects the row under the pointer and
  its context menu has the *Spelling* fixes and Cut, Copy, Paste, Delete and Select All; the Object
  Inspector keeps its property across selections and Esc puts the value back; *Tools | Editor Options |
  Inspections* has tabs (*General*, *Win64*, *Your Inspections*); the Event Log names the code, Windows'
  text and the module of an exception that is no Delphi exception; the CPU view shows SSE and SSE2
  instructions by name; the local variables of an optimized routine without a stack frame are read
  right; the *Spelling* fixes of the Object Inspector are reachable again.
- **Input methods (Chinese, Japanese, Korean)** - text entered with an IME into an edit arrives as
  typed, also characters outside the system code page such as emoji, instead of replacement
  characters or question marks.

### Changed

- **RTL/VCL patch rebuilt** - `patch\Update4` (C++Builder 6) and `patch\Update2` (Delphi 6) follow
  the new sources: the IME fix in `Utf8Mode` and the Win64 take of `WindowsEx`/`WinSock2`.

### Note

- **Win64 comes in the next version.** The sources carry d7studio 1.8.0.0's Win64 support - the
  target platform, the 64-bit debugger, the Win64 inspections and tests host -, but this version
  builds 32-bit programs only: RAD Studio shows no Win64 target platform, no Win64 library page and
  no 64-bit debugger, and `cb6build` refuses `-platform Win64` with a message. The next version turns
  it on for RAD Studio XE3 or later - the first with `bcc64`, C++Builder's 64-bit compiler (`dcc64`
  came with XE2).

The 1.7.1.1 changes are kept.

## [1.7.1.1] - 2026-12-06

### Changed

- **New C++ projects match C++Builder 6** - the templates now write C++Builder 6's own `WinMain`
  (with its `catch (...)` handler) and its single 32 x 32 application icon; the project's `.res`
  no longer carries the whole icon group of `bcb.exe`. A new project built with the same options is
  now exactly the size of the one C++Builder 6 builds.

The 1.7.1.0 changes are kept.

## [1.7.1.0] - 2026-12-06

### Added

- **Palette bar** - the Design view has a second bar above the form with a category's components: drag one onto
  the form, click it and then the form, or double-click it into the selected container; the arrows and the wheel
  scroll it. It shares the Components view's favourites and usage; its right-click menu adds the component, makes
  it a favourite, switches the category, hides the bar or opens its options. *Tools | Environment Options |
  Designer | Show palette bar* shows or hides it.

### Changed

- **Default Layout** - the Components view is a tab beside the Object Inspector; the Project Manager's group (with
  the Resources view) is hidden at the right edge as tabs and slides out when chosen; the Object Inspector gets
  more of the left area. New installations and *Reset Layout* get it; saved desktops keep theirs.
- **Desktops** - the box on the title bar is always there, the one place of the desktops besides *View |
  Desktops*; it looks and works like the window's caption buttons. The Desktops button at the end of the tool bar
  row and *Show desktops on the title bar* are gone.
- **Docking** - an edge strip leaves a gap between the tabs of two hidden groups.

### Fixed

- **IDE** - the main window reopens on the monitor it was closed on; the desktops box on the title bar has the
  right place and size on a display scaled to 125 % or more.
- **Debugger** - the code editor's *Debug | Inspect...* (Alt+F5) opens *Run | Inspect*'s dialog with the
  expression at the caret, then the Debug Inspector.

The C++Builder 6 support of RAD Studio 1.7.0.1-1.7.0.3 is kept: the full Project Options dialog, the header tab
beside a C++ unit, the import-settings wording, and the static-linking **Linking** group on the Linker page.

## [1.7.0.3] - 2026-12-05

### Added

- **Linking options for C++Builder projects** - the Linker page of *Project | Options* has a
  **Linking** group with **Use dynamic RTL** and **Use debug libraries**, as C++Builder 6's own
  Project Options has them. *Use dynamic RTL* off switches the C++ RTL from `cp32mti.lib` (the
  `cc3260mt.dll` import library) to the static `cp32mt.lib` and drops `_RTLDLL` and `Memmgr.Lib`.
  *Use debug libraries* makes the linker search `$(BCB)\lib\debug` instead of `$(BCB)\lib\release`.

### Fixed

- **Static linking** - with *Use dynamic RTL* and *Build with runtime packages* both off, the
  `.bpr` now links the C++Builder RTL and the VCL statically: `ALLLIB` names `$(SPARELIBS)` (which
  holds `rtl.lib` and `vcl.lib`), so the build no longer stops with
  `Fatal: Unable to open file 'SYSTEM.OBJ'`.

## [1.7.0.2] - 2026-12-05

### Fixed

- **Import settings** - the dialog offered at the first start, the *Tools | Import C++Builder 6
  Settings* command and the dialog's note name C++Builder 6 and RAD Studio, not Delphi 6 and
  D6 Studio.

## [1.7.0.1] - 2026-12-05

### Fixed

- **Project | Options of a C++Builder project** - the window is the same as a Delphi project's
  (Forms, Application, Compiler, Compiler Messages, Linker, Directories/Conditionals, Build Events,
  Version Info, Packages), not the small four-field dialog. The include and library paths, the
  defines and the run-time packages are read from and written to the `.bpr`'s macros; *Use runtime
  packages* off clears `PACKAGES` and the `USEPACKAGES`/`_RTLDLL` defines, so the program links the
  RTL statically.
- **A C++ unit's header tab** - the view tabs name the source (`Unit1.cpp`) and show `Unit1.h`
  between it and *Design*; the header's text is shown, edited and saved in the same window.

## [1.7.0.0] - 2026-12-05

RAD Studio is rebased onto **d6studio 1.7.0.0** (d7studio 1.7.0.0); [RELEASE-NOTES.md](RELEASE-NOTES.md)
lists the shared changes: build events, heap snapshots, the Design tab before Code, and the form
designer taking packages' forms out and back when a package is compiled.

### Changed

- The version resource and *Help | About* now report **1.7.0.0**; the repository and the setup carry
  the same number.
- The IDE and `cb6build` were rebuilt for d6studio 1.7.0.0 with RAD Studio's `{$IFDEF RAD6}` changes
  kept; the two experts are rebuilt from the shared sources.
- The modernized RTL/VCL now carries `System.HeapSnapshotProc`, which the memory manager - and
  `FastMM4` in FullDebugMode - uses to list its allocated blocks for the debugger. The BCB6 run-time
  packages, compiled units, static libraries and C++ headers, the C++Builder 6 payload (`Update4`)
  and the Delphi 6 patch (`Update2`) were rebuilt from the new sources; heap snapshots work for
  programs built with either.

## [1.6.6.3] - 2026-12-05

### Added

- **C++Builder's New Items** - *File | New | Other* has a **C++Builder** page before Delphi's, with
  C++Builder Application, C++ Console Application, C++ Dynamic-link Library, C++ Form, C++ Data
  Module and C++ Unit. They write C++Builder 6's own templates (`.bpr`, `.cpp`, `.h`, `.dfm`); the
  Delphi page keeps the Pascal items.

### Changed

- **Save Project As** defaults to the kind of project chosen: `C++Builder project (*.bpr)` and a
  `Project1.bpr` name for a C++Builder project, `Delphi project (*.dpr)` and `Project1.dpr` for a
  Delphi one (a package stays `*.dpk`), so a C++ project is not saved as a `.dpr` by mistake.
- The IDE's executable is **`RAD6Studio.exe`** (with `RAD6Studio.map`), not `D6Studio.exe`, so it no
  longer shares its name with D6 Studio's.
- The version resource and *Help | About* now report **1.6.6.3**; the repository and the setup carry
  the same number. The IDE and `cb6build.exe` were rebuilt; the modernized RTL/VCL and the BCB6
  packages are the same as 1.6.6.2.

## [1.6.6.2] - 2026-12-05

RAD Studio is rebased onto **d6studio 1.6.6.2** (d7studio 1.6.6.2); [RELEASE-NOTES.md](RELEASE-NOTES.md)
lists the shared changes: a project's desktop file keeps the arrangement of the views, indentation
guides follow Pascal's blocks, names by kind and parameter names colour the whole unit, and a view
docked at the editor's top lies above the file tabs.

### Changed

- The version resource and *Help | About* now report **1.6.6.2**; the repository and the setup carry
  the same number.
- The IDE is rebuilt for d6studio 1.6.6.2 with RAD Studio's `{$IFDEF RAD6}` changes kept; the two
  experts are rebuilt from the shared sources. The modernized RTL/VCL, the BCB6 packages and the
  C++Builder 6 patch are the same as 1.6.6.1.
- The Setup carries RAD Studio's `RAD_Logo.ico` as its own icon, not Inno Setup's default.

## [1.6.6.1] - 2026-12-05

RAD Studio is rebased onto **d6studio 1.6.6.1** (d7studio 1.6.6.1); [RELEASE-NOTES.md](RELEASE-NOTES.md)
lists the shared changes: the Components view's category drop-down, a dialog's Help button and white
body, the shorter *Help | About*, and the AI Assistant's file links.

### Added

- **Command-line build** - `cb6build.exe` in C++Builder 6's `Bin`, beside `RAD6Studio.exe`: it builds
  a Delphi 6 project or project group as the IDE does - build configurations, UTF-8 sources, manifests,
  resource scripts, exception reports, the DUnit tests with their coverage and JUnit/Cobertura reports
  - and a C++Builder 6 project (`.bpr`, `.bpk`) or a project group (`.bpg`) through `bpr2mak` and
  `make`, with the tools' messages in Delphi's, MSBuild's or GitHub Actions' format.
  [CB6BUILD.md](source/CB6BUILD.md) tells how.
- **C++Builder 6 packages in a project group** - `.bpk` package projects open and build like `.bpr`
  projects, and a `.bpg` builds its `.bpk`, `.bpr` and Delphi projects in its own order.

### Changed

- The version resource and *Help | About* now report **1.6.6.1**; the repository and the setup carry
  the same number.
- The modernized RTL/VCL gained the combo boxes' `DropDownCount` fix for visual styles; the five BCB6
  run-time packages, the static libraries, the C++ headers and the patch payload are rebuilt from it.
- The IDE is rebuilt for d6studio 1.6.6.1 with RAD Studio's `{$IFDEF RAD6}` changes kept; the two
  experts are rebuilt from the shared sources.
- The setup's payload and its documentation follow d6studio 1.6.6.1 and install `cb6build.exe` and
  `CB6BUILD.md` into `Bin`.

## [1.6.5.1] - 2026-12-04

RAD Studio is rebased onto **d6studio 1.6.5.1** (d7studio 1.6.5.1); [RELEASE-NOTES.md](RELEASE-NOTES.md)
lists the shared changes: *Search | Find in Forms* and *Replace in Forms*, *Structural Search* and
*Structural Replace* with saved patterns, the Search menu regrouped by reach, and the code of the views
and dialogs in units of their own. Find in Forms and Structural Search read Pascal sources only
(`.pas`, `.dfm`, `.dpr`, `.dpk`) so far; C++ forms and units are not searched yet.

### Changed

- The version resource and *Help | About* now report **1.6.5.1**; the repository and the setup carry
  the same number.
- The IDE is rebuilt for d6studio 1.6.5.1 with RAD Studio's `{$IFDEF RAD6}` changes kept; the
  modernized RTL/VCL, the BCB6 packages and the C++Builder 6 patch are the same as 1.6.4.0.
- The setup's payload and its documentation follow d6studio 1.6.5.1.

### Fixed

- *Tools | Import C++Builder 6 Settings*: the imported editor font and colours were put back to
  D6 Studio's defaults when the IDE closed after the import.

## [1.6.4.1] - 2026-12-04

### Changed

- The start-up picture is the new RAD Studio image: the title over the white and blue panels, the 6 in the
  blue grid.
- The version resource and *Help | About* now report **1.6.4.1**.
- The IDE is rebuilt for the new picture and the fixes below; the modernized RTL/VCL, the BCB6 packages and the C++Builder 6
  patch are the same as 1.6.4.0.

### Fixed

- *File | New | Other*: the icons of the New items page are shown again. The 32 x 32 icon strip
  (`icons32.bmp`) had not grown with the three icons 1.6.4.0 added, so the dialog showed none of
  the items' icons.
- *File | Open*: the dialog lists C++Builder's files - `.bpr`, `.cpp`, `.c`, `.h`, `.hpp` and `.rc` -
  beside Delphi's.
- *File | Open Project*: the dialog lists C++Builder projects (`.bpr`) beside Delphi's projects,
  packages and groups.
- *Project | View Source*: a C++Builder project opens its main C++ source (the `.bpr`'s
  `MAINSOURCE`, such as `Project1.cpp`), as C++Builder 6 does, instead of the `.bpr`'s XML.

## [1.6.4.0] - 2026-12-04

RAD Studio is rebased onto **d6studio 1.6.4.0** (d7studio 1.6.4.0); [RELEASE-NOTES.md](RELEASE-NOTES.md)
lists the shared changes: the Data Explorer over ADO, dbExpress, InterBase Express and the BDE with
its tables, fields, procedures and SQL files, the Query Results view, drag and drop onto a form,
dialogs centred on the main window, the image editor's second tool bar and the designed form's
program title bar.

### Changed

- The version resource and *Help | About* now report **1.6.4.0**.
- The start-up picture is the new RAD Studio one, a single 450 x 300 image.
- The IDE is rebuilt from the 1.6.4 sources. The modernized RTL/VCL and the BCB6 packages did not
  change; the C++ project model, the `bpr2mak` + `make` build, the C++ form designer and the TD32
  debugger are unchanged.

## [1.6.3.0] - 2026-12-04

RAD Studio is rebased onto **d6studio 1.6.3.0** (d7studio 1.6.3.0); [RELEASE-NOTES.md](RELEASE-NOTES.md)
lists the shared changes: the Diagram tab's pointer zoom, floating views centred on their first
float, the OTA key-binding hand-off and unnamed creators named after their unit.

### Changed

- The version resource and *Help | About* now report **1.6.3.0**.
- The IDE is rebuilt from the 1.6.3 sources. The C++ project model, the `bpr2mak` + `make` build,
  the C++ form designer and the TD32 debugger are unchanged.

## [1.6.2.0] - 2026-12-03

RAD Studio is rebased onto **d6studio 1.6.1.1 → d7studio 1.6.2.0**; [RELEASE-NOTES.md](RELEASE-NOTES.md)
lists the shared changes: proxy-aware HTTP with resumable downloads, Markdown update notes, the
designer's flicker fix, dock least sizes, Tahoma/`poScreenCenter` for new forms, and TW11SearchBox.

### Changed

- The version resource and *Help | About* now report **1.6.2.0**.
- An expert's `BuildProject` with `Wait = False` now closes the Compiling dialog after a C++ project
  compiles as well (`FCompileNoWait` reaches `CompileCppProject`).

## [1.6.1.1] - 2026-12-03

### Changed

- The empty workspace's cat background is now a watermark in the bottom right corner, as d7studio's
  backdrop has been since 1.5.0.0: 250 px high at 96 DPI, 30 per cent opaque, 12 px from the edges,
  and scaled with the display's DPI. Before, it was the whole picture, centred and opaque.
- The version resource and *Help | About* now report **1.6.1.1**.

## [1.6.1.0] - 2026-12-03

RAD Studio is rebased onto **d6studio 1.6.1.0**; [RELEASE-NOTES.md](RELEASE-NOTES.md) lists the shared
changes.

### Changed

- The IDE is rebuilt from the 1.6.1 sources: large projects stay quick (Code Lens, Error Insight, the
  inspections, the Project Manager, Find in Files), the form designer handles forms of thousands of
  components faster, and a To-Do item ticks with Space on its row. The C++ form designer adds, removes
  and renames the fields of many components in one edit of the form unit's header.
- The modernized RTL/VCL now includes the Fastcode project's string and memory routines, faster message
  dispatch and record finalization, and the 1.6.1 fixes. The five BCB6 run-time packages, the static
  libraries and the generated C++ headers are rebuilt from it, and the patch payload is new.
- The two experts did not change in 1.6.1; their 1.6 sources still build against the new packages.
- The version resource and *Help | About* now report **1.6.1.0**.

## [1.6.0.0] - 2026-12-02

RAD Studio is rebased onto **d7studio 1.6.0.0**; [RELEASE-NOTES.md](RELEASE-NOTES.md) lists the shared
changes. This release supersedes 1.5.1.0 and includes its rename, update and setup fixes.

### Added

- **Spelling** in the code editor, the Object Inspector and *Project | Check Spelling*, with the
  *Tools | Editor Options | Spelling* page.
- The reorganized **View** menu, floating **Browser**, **Call Hierarchy**, **Type Hierarchy** and
  **Debug Inspector** windows, **file tabs at the right**, the reworked **minimap**, and comment
  paragraphs in code tips.
- The redrawn **AI Assistant** and **Git** views.

### Changed

- The IDE and its two experts (`AiHarness.bpl`, `GitExpert.bpl`) are rebuilt from the 1.6 sources.
  The modernized RTL/VCL and the BCB6 packages did not change in 1.6, so the patch payload is the same
  as 1.5.1.0's.
- Spelling uses `SdSpell.pas` with Windows' `ISpellChecker`; the Delphi 6 RTL shims it needs (`PosEx`,
  `GetUserDefaultLocaleName`, `GetLocaleInfoEx`, `LOCALE_NAME_MAX_LENGTH`) were already in the port.
- The version resource and *Help | About* now report **1.6.0.0**.

## [1.5.1.0] - 2026-12-02

_Withdrawn: its setup still carried the old start-up screen and the backup-cleanup bug. Both fixes
are in 1.6.0.0._

### Changed

- The product name is **RAD Studio** everywhere: title bar, start-up screen, About, Setup, desktop
  shortcut, messages, Help entries and documentation. `RAD6 Studio` remains only in technical
  identifiers such as `RAD6Studio.exe`, the repository name and the installation folder.
- The start-up screen's line now reads **for Delphi 6 and C++Builder 6**, as the About box does.
- **Automatic updates** now check `github.com/tony2u/rad6studio`: the updater reads the GitHub
  releases API, finds `RADStudio-<version>-setup.exe` and its `.sha256`, downloads them to
  `%TEMP%\RADStudio-update` and verifies the hash.

### Fixed

- **Updating** now restores the previous C++Builder 6 patch from its backup first, drops the old
  backup and state, and then applies the new patch to C++Builder 6's own files. It still installs
  over the existing IDE, so settings (`D6Studio.ini`) are kept; it does not run the old uninstaller.
- Profile files saved as `RAD6 Studio Profile 1` still open as `RAD Studio Profile 1`.

## [1.5.0.0] - 2026-12-02

RAD Studio is rebased onto **d6studio 1.5.0.0**, the Delphi 6 port of **d7studio 1.5.0.0**. The
shared IDE now carries the nine d7studio releases between 1.1.0.2 and 1.5.0.0; this section lists
what reached RAD Studio and what is still Delphi-first.

### Added

- **Components view**: the Component Bar expert's tool bar, letter bar, sort orders, favourites,
  `Show Captions`, classic/modern looks and the `All Components` header.
- **Desktops**: ready-made *Default Layout* and *Debug Layout*, *Reset Layout* from the View menu and
  the desktops' menu, and the debug desktop switching with a session.
- **Views and tools**: Profiler, Diagnostic Tools, Memory Leaks, Coverage, Test Explorer and the
  grouped Edit/View menus. The new views dock and float like the existing ones.
- **Build configurations**: named Compiler, Compiler Messages, Linker and Directories/Conditionals
  sets for **Delphi projects**, with the Configuration Manager and *Build All Configurations*.
- **Exception reports**: *Project | Options | Linker | Report unhandled exceptions* links
  `SdDiag` and `D6StudioExceptions` into a **Delphi project** and writes a `.crash.txt` report.
- **Help**: the Delphi 6 help sources, the Help menu entries and F1 mapping shared with d6studio.
- **Release notes on update**: the first start of a newer version opens the release notes at what
  changed.
- **AI project/debug tools**: the shared AI expert can open, create, build, run and debug projects
  through the IDE (not installed by the RAD Studio setup).

### Changed

- The main window class is `TAppBuilder`, as Delphi 6's and Delphi 6's IDE windows are, so OTA
  experts that look for the IDE window by class find RAD Studio.
- The file tab row, the Components view and the views' tool bars follow the 1.5 layout.
- C++ builds still use `bpr2mak` + `make`; the compiler progress dialog, messages and error
  navigation are kept, now inside the 1.5 compile-batch flow.
- The product strings in the new views, dialogs and help sources say **RAD Studio**.

### Fixed

- Delphi 6 RTL gaps in the new code: `TFormatSettings`, `UInt64`, `ComputerName` and the
  `TStrings.ValueFromIndex` property are shimmed or replaced.
- `ParentBackground` is removed from the DFMs (Delphi 6's VCL has no such property).
- OTA code insight now prefers `SdOtaD7`'s Delphi 6 interfaces over the ones in C++Builder 6's
  `ToolsAPI`.
- The new `TAppBuilder` class is used throughout the C++ integration code.

### Known limitations

- **C++ build configurations** are not mapped to `.bpr` yet; the Configuration Manager works on
  Delphi projects (`.dof`). A C++ project keeps its single `.bpr` option set.
- **C++ exception reports** are not linked into `.bpr` projects yet. The option is disabled for C++
  projects; it works for Delphi projects.
- **Test Explorer** runs DUnit tests. C++Builder 6 does not ship DUnit; a test project needs DUnit's
  `TestFramework` on its search path.
- **Remote debugging** and the **Delphi 6 help file** are shared sources. The RAD Studio setup does
  not install them yet, and remote debugging has not been validated against C++Builder 6 programs.
- The optional AI assistant, Git expert and Windows 11 components are in the shared sources but are
  not installed by the RAD Studio setup.

## [1.1.0.2] - 2026-12-02

The first public RAD Studio build, built with C++Builder 6's `dcc32` against the modernized
RTL/VCL.

### Added

- **C++Builder 6 projects**: open `.bpr` projects, the Project Manager, Add/Remove source files,
  resource scripts, *Project | Compile* and *Project | Build* through `bpr2mak` and `make`, Run, and
  the compiler progress dialog with the C++ compiler's messages.
- **C++ forms**: *File | New | C++ Application*, *Form* and *Unit*; the form designer, palette and
  Object Inspector work with C++ forms; event handlers are written to the `.h`/`.cpp` files.
- **C++ debugging**: breakpoints, stepping, Local Variables, Call Stack, Program Reset and TD32
  debug information.
- **Setup**: `RAD6Studio-1.1.0.2-setup.exe` installs the IDE into C++Builder 6's `Bin`, creates a
  desktop shortcut, applies the modernized RTL/VCL patch to the installed C++Builder 6, keeps a
  backup and restores it at uninstall.

### Changed

- The product is **RAD Studio**, with the red RAD logo, a new start-up screen and the RAD6
  workspace background.
- The About box says **RAD Studio for Delphi 6 and C++Builder 6** and links to this repository.
- File | New now names **Delphi Application** and **C++ Application**; the import dialog names
  C++Builder 6 settings.

### Fixed

- New C++ applications use RAD Studio's icon: the form's design-time icon and the generated
  `Project1.res`/`.exe` carry the red RAD icon.
- New C++ forms no longer contain the template `Label1`.
- *Show Compiler Progress* now shows the compiler dialog for C++Builder builds too, and counts
  bcc32's `Error E...`/`Warning W...` messages.
- The desktop shortcut is removed by uninstall; upgrades no longer reuse an old installation
  folder when C++Builder 6 is elsewhere.

### Known limitations

- C++Builder 6 is 32-bit only: no 64-bit target, and no C++11 or later (bcc32 5.6).
- C++ debugging reads C++Builder's TD32 information; it is not a replacement for a modern
  debugger.
- The optional D6 Studio AI assistant, Git expert and Windows 11 components are in the shared
  sources but are not installed by this setup.


