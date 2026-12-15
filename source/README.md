# D6 Studio

> **RAD Studio:** this document describes the shared D6 Studio code base on Delphi 6. The
> C++Builder 6 port's installation and build are in [../README.md](../README.md) and
> [../installer/README.md](../installer/README.md).

An IDE for Borland Delphi 6 projects, written in Delphi 6. It keeps the layout and the muscle
memory of the Delphi 6 IDE, with the look of the running Windows. Its setup modernizes the
installed Delphi 6's RTL and VCL in place: native Unicode, per-monitor DPI awareness and the
current Windows API.

> [!IMPORTANT]
> **To build D6 Studio, patch your Delphi 6 first.** D6 Studio's sources use the modernized
> RTL/VCL (`ModernMan`, `Utf8Mode`, `WindowsEx` ...), which a stock Delphi 6 does not have, so they
> do not compile against it. Patch the Delphi 6 you build with by installing D6 Studio's setup, or
> with `patch.ps1`, which comes with the patch, from an elevated PowerShell (see
> [MODERNIZATION.md](MODERNIZATION.md)). Then open `D6Studio.dpr` in Delphi 6's IDE and build it: its
> `D6Studio.dof` builds it with runtime packages, `designide` among them - `DesignIntf` and the other
> design-time units exist only in `designide.dcp`, so without them the compiler stops at "File not
> found: 'DesignIntf.dcu'". **Then copy `Scintilla.dll` and `Lexilla.dll` from the repository's
> `scintilla\` folder into the folder of the `D6Studio.exe` you built**: the build does not copy them, and
> without them D6 Studio says at its start that `Scintilla.dll` could not be loaded and has no code
> editor. Use these, not a stock `Scintilla.dll` from scintilla.org: it lacks D6 Studio's changes, and
> *Show parameter names* then stays greyed.

## Installing

Requirements:
- An installed Delphi 6 with Update 2 (the English build: Help | About shows "Version 6.0
  (Build 6.240)"). Setup finds it through its registry key
  (`RootDir`) and stops, with Delphi 6 unchanged, when there is none, when its runtime packages
  are not Update 2's, or when a file it patches (packages, DCUs, DCPs, sources) is not byte for
  byte the file of that Delphi 6 build, as shipped.
- No other D6 Studio installed. Setup finds an installed one in Windows' list of programs:
  - A D6 Studio that Setup installed into the same Delphi 6 is updated in place: its settings
    stay (`D6Studio.ini` and the other files it keeps in `Bin`,
    `HKEY_CURRENT_USER\Software\D6Studio`), and so does the backup of Delphi 6's files. For fresh
    settings, uninstall it first (Windows' Settings, Apps). D6 Studio offers such updates itself:
    *Help | Check for Updates...*, and once a day at start-up (*Tools | Environment Options |
    Preferences | Check for updates at start-up*), look for a newer release on GitHub; *Update*
    downloads its setup, checks it against the release's SHA-256, closes D6 Studio and starts it.
    The first start of the new version opens the release notes in a tab.
  - Any other one Setup offers to remove first with its own uninstaller; if you say no, or it is
    still there afterwards, Setup stops. It stops too while an earlier installation's
    `<Delphi 6>\D6Studio` folder is left.
- Administrator rights.
- Windows 10 1903 or later with the visual styles on. D6 Studio runs with UTF-8 as its code page.
  On an older Windows Setup says so and installs nothing. Windows XP cannot start Setup at all
  ("not a valid Win32 application"): Inno Setup 6 makes setups for Windows 7 and later.

Setup changes Delphi 6's own folder:
- **The RTL/VCL is patched in place.** Setup carries none of these files, neither Borland's nor
  modernized ones: only the differences. It makes each modernized file from Delphi 6's own and
  its difference (with Windows' `msdelta.dll`), checks both by SHA-256 and puts the result in the
  original's place. It patches:
  - `Bin`: `borlndmm.dll` and `FastMM_FullDebugMode.dll`;
  - `Lib`: the DCUs of the changed units and the packages' `.dcp` files; `Lib\Debug`: those DCUs
    with debug information;
  - `Source`: the sources of the changed units (`Rtl\Sys`, `Rtl\Common`, `Rtl\Win`, `Vcl`), the
    ones the DCUs were compiled from;
  - the 32-bit system folder (`SysWOW64`): the five runtime packages (`rtl60.bpl`, `vcl60.bpl`,
    `vclx60.bpl`, `dbrtl60.bpl`, `vcldb60.bpl`), where Delphi 6's installer
    put them there. Windows looks for a program's packages in that folder before the `PATH`, so a
    program outside Delphi 6's `Bin` that uses runtime packages - one you build with them, a demo -
    would otherwise load the unpatched ones. Uninstalling puts them back too.

  Only what Delphi 6 does not have comes whole: the new units (`Utf8Mode`, `ModernMan`,
  `ShellScaling`, `WindowsEx`, `FastMM4` ...) with their DCUs and sources, `ModernMan.res` /
  `ModernManUtf8.res` and `FastMM_FullDebugMode.dll`. The patched packages keep every export of
  Borland's, so Delphi 6's other packages load with them.
- **D6 Studio** goes into `Bin`: `D6Studio.exe` with its map, Scintilla (`Scintilla.dll` - built from
  Scintilla's source with D6 Studio's changes, the texts shown inside a line for the parameter names -,
  `Lexilla.dll`, and Scintilla's license as `Scintilla-License.txt`), `bugreport.exe` (*Help | Create
  Bug Report*), `d6build.exe` (the command-line build, below), `D6RemoteDebugger.exe` (D6 Studio Remote Debugger, to copy to a computer a program is debugged
  on), `D6RemoteDebugger64.exe` (the debugger of Win64 programs, which D6 Studio starts itself), this file,
  [FEATURES.md](FEATURES.md), [ANDROID.md](ANDROID.md) (Android programs, *Help | Android Programs*),
  [RELEASE-NOTES.md](../RELEASE-NOTES.md) (what changed in each version),
  [MODERNIZATION.md](MODERNIZATION.md), [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) (the
  third-party notices: the IntelliJ Platform icons that D6 Studio's icons are made of, Scintilla,
  FastMM4 and the Delphi/C++Builder terms) and `LICENSE.txt`, D6 Studio's license (MIT), which
  Setup also shows before it installs anything.
- **D6 Studio's two experts**, the AI assistant and Git, go into `Projects\Bpl`: `AiHarness.bpl`
  and `GitExpert.bpl`, design packages that Setup adds to Delphi 6's installed packages, so that
  D6 Studio and Delphi 6's own IDE both load them (see "The IDE" below). Uninstalling takes them
  out of that list again.
- **The Windows 11 components**: controls for programs with the look of Windows 11 - drawn as
  WinUI 3 draws them, with the Mica backdrop, the title bar and light and dark themes -, on four
  palette pages (W11 Input, W11 Collections, W11 Status, W11 Layout). Their packages go into
  `Projects\Bpl` (`W11Components60.bpl` with its `.dcp`, and `dclW11Components60.bpl`, added to
  Delphi 6's installed packages like the experts; RAD Studio's builds of them carry its own
  suffix, so the two never mix), their units into `Components\W11`, which Setup adds to
  Delphi 6's library path, and their gallery, `W11Demo`, into Delphi 6's `Demos`. For Win64 programs
  their run-time package goes into `Projects\Bpl\Win64` and its units into `Components\W11\Win64`,
  which D6 Studio's Win64 builds find (built with RAD Studio's dcc64, they suit that RAD Studio
  version). Uninstalling takes all of it out again.
- **The Material controls** of Android forms - switch, slider, text field, search bar, card, chips, segmented button,
  floating action button, progress circle, list, badges, bottom navigation, tab bar, app bar, snackbar, navigation drawer,
  bottom sheet, and date and time pickers, units of the Android runtime -
  on the palette page Material Controls, so that the Form Designer draws them as the device does: the packages Material
  Controls for D6 Studio, `MaterialControls60.bpl` with its `.dcp` and `dclMaterialControls60.bpl`, into `Projects\Bpl`, added to Delphi 6's installed packages, their
  units into `Components\Android`, which Setup adds to Delphi 6's library path - Windows programs can use them too.
  Uninstalling takes them out again.
  Setup's **Components** page lists the two experts, the Windows 11 components and the Material controls, each on by
  default: leave out what you do not want. One left out of an update is taken out of the
  installation that had it.
- **The demos** go into Delphi 6's `Demos\D6Studio` folder, as sources to open and build: `ModernDemo`, a
  tour of the modernized RTL/VCL, `OtaDemo`, the Open Tools API demo, and `AndroidDemo`, a project group of fifteen
  Android programs and an Android library, one feature of the Android runtime each - the controls, the common controls, canvas, touch and
  keys, threads, forms and dialogs, a form that scrolls between its bars, more controls (buttons, trees, grids,
  pickers), sockets (a chat, a web page fetched over http:// or https://), the device (sensors, location, camera, notifications, speech, work in the background, Bluetooth, NFC), a database (a contact list on SQLite, exported as XML), actions (an action list, a scroll bar, a colour box), notes (a tool bar over a rich edit, tabs, a masked edit, a month calendar, a value list, the dialogs), media (sounds and videos played), the web (a browser that other apps share links with), and the Material controls (a task list). Uninstalling removes them with what was
  built in them.
- **The UTF-8 compiler** goes into `Bin` too: `dcc32u8.exe`, Delphi 6's own `dcc32.exe` under
  another name (a hard link to it, else a copy), with `dcc32u8.exe.manifest`, which starts it with
  UTF-8 as its code page. D6 Studio compiles your programs that run in UTF-8 with it (see Target
  Windows below). Uninstalling removes both.
- **A backup.** Before it changes anything, Setup copies every file it will patch to
  `<Delphi 6>\D6Studio\Backup`; if one cannot be copied, it stops and Delphi 6 stays unchanged.
  An installation that does not finish puts back what it backed up. An update keeps the backup
  of the first installation; one that does not finish leaves D6 Studio installed, with the new
  RTL/VCL and the files it had replaced already: run Setup again to finish it, or uninstall D6
  Studio.

**Help.** Setup installs D6 Studio's own help, `D6Studio.hlp` with its contents file, into Delphi 6's
`Help` folder: it describes the IDE, Help | D6 Studio Help opens it, and F1 in a dialog, an Options
page or a view opens its topic, as a dialog's Help button does. For the language D6 Studio opens Delphi 6's own WinHelp files, from
the installed Delphi 6: the Help menu has the Delphi Language Reference, the compiler's messages and
its options and directives, the VCL and object references and the developer's guides, and F1 in the
code editor looks the word at the cursor up in them. Help | Windows SDK opens `win32.hlp` of
`Borland Shared\MSHelp` when Delphi 6 has it. Windows 10 and later have only a stub of the WinHelp viewer, which says that
the feature is missing, so Setup puts **Microsoft's WinHelp viewer** in its place, system-wide: it
works for Delphi 6 and every other program too. The viewer is Microsoft's, from its package
KB917607 for Windows 8.1: `winhlp32.exe` in the Windows folder with its texts (English, and the
languages Windows has), and its full-text search in the 32-bit system folder. Windows' stub files
are kept in `<Delphi 6>\D6Studio\WinHelp`, and the new files get their owner and permissions. A
Windows update or `sfc /scannow` may put the stub back; installing D6 Studio again brings the
viewer back.

**Font.** Setup installs **JetBrains Mono** (SIL Open Font License 1.1) for all users, into Windows' `Fonts`
folder: it is the default font of the code editor and of the AI Assistant's conversation. With the Material controls it
installs **Roboto** (the same license), Android's typeface, in which they draw their texts in the form designer and in
Win32 programs when their font is MS Sans Serif or another raster font; other fonts are drawn as they are. Uninstalling D6 Studio leaves both installed, as other programs may use them.

Uninstalling D6 Studio puts Delphi 6's `Bin`, `Lib` and `Source` back as they were:
- The patched files get Borland's back from the backup; the files Setup added go.
- Windows' stub of the WinHelp viewer comes back, with its owner and permissions; the viewer's
  other files go.
- The files D6 Studio wrote go: in `Bin` its settings (`D6Studio.ini`,
  `D6Studio.dof` ...), `error.log`, `import.log`, `bugreport.txt`, `Debug\` and `Imports\` (type
  libraries imported without a project), and D6 Studio Remote Debugger's `D6RemoteDebugger.ini` and its *Start with
  Windows* entry when it ran from `Bin`. Such files that were there before the installation
  stay, and so do files of other programs. A `Help2` folder that an earlier version of D6 Studio
  installed Delphi 6's help into is cleaned up the same way.
- `Bin` gets its permissions back.
- `HKEY_CURRENT_USER\Software\D6Studio`, where earlier versions kept the settings of the experts
  and design windows, is deleted, for the user who uninstalls. What D6 Studio shares with Delphi 6
(below) stays Delphi 6's.

Packages you built while D6 Studio was installed - your own, or a third party's such as ReportBuilder built from its
sources - and programs you built with run-time packages were compiled against the modernized RTL/VCL. Those that call
only Delphi 6's own routines keep loading in Delphi 6 after uninstalling. Those built with D6 Studio 2.0.0.0 or
earlier, and those that call the modernized RTL/VCL's new routines (the Windows 11 components, for example), import
from its run-time packages what Borland's do not have: after uninstalling, Delphi 6 cannot load them and names the
entry point it misses (`@Utf8mode@initialization$qqrv`, for example). Build them again in Delphi 6 (*Project | Build*;
a third-party package by its own installer or build script). Programs built without run-time packages keep working.
The uninstaller names the packages of 2.0.0.0 or earlier it finds - among Delphi 6's installed and disabled design
packages and in `Projects\Bpl` - and asks before it goes on.

Close D6 Studio, Delphi 6 and any WinHelp window first, and every program built with run-time
packages: Setup and the uninstaller change nothing while a program runs from `Bin`, uses Delphi 6's
run-time packages - wherever it runs from - or the WinHelp viewer runs. They name the programs and
wait until you close them (Retry) or cancel.

Options in Setup:
- A Start menu group, *D6 Studio*: D6 Studio, this file, the comparison with Delphi 6's IDE, the
  modernized RTL/VCL's document, the license and *Uninstall D6 Studio*. A desktop shortcut.
- File associations, each off by default: `.dpr`, `.dpk`, `.bpg`, `.pas`, `.dfm`, `.inc`, `.res`,
  `.rc`, `.tlb`. They are set for the user who installs, and each type keeps the icon Explorer
  showed for it (D6 Studio's if it had none). A program you chose in Explorer's *Open with* for a
  type stays in force. Uninstalling, or leaving a type out of an update, puts back what the type
  opened with before.

**Shared with Delphi 6.** D6 Studio reads and writes these where Delphi 6's IDE keeps them, so a
change made in one IDE shows in the other:
- the installed design packages, enabled or not, and the DLL experts (Delphi 6's registry key,
  `HKEY_CURRENT_USER\Software\Borland\Delphi\6.0`): a component package installed in either IDE
  is on the other's palette too;
- the library: the search path, the browsing path, the package output folders;
- the environment variables;
- the component palette's arrangement;
- the code templates (`delphi32.dci`), the Object Repository (`Delphi32.dro`), the menu templates
  (`delphi32.dmt`) and the component templates (`delphi.dct`) in Delphi 6's `Bin`;
- the settings of the experts and of the design windows, under Delphi 6's key.

**Importing Delphi 6's settings.** The rest stays D6 Studio's own: Environment, Editor and
Debugger Options, the editor's colours and key mapping, the file types, the To-Do List's filters,
the default project options, the Tools menu, the history lists and the recent files.
**Tools | Import Delphi 6 Settings...** copies Delphi 6's into D6 Studio, one way: Delphi 6 does
not change. The dialog shows what to take as a tree - the groups, their parts (the editor's
colours apart from its key mapping, recent projects apart from history lists) and each of
Delphi 6's tools. *Import* closes it when the import succeeds; when it fails, the report shows in
the dialog. Either way the report goes to `import.log` next to `D6Studio.ini`. D6 Studio takes the
imported settings when it starts again, and offers to restart at once. It offers the import once,
at the first start of a new installation.

D6 Studio keeps its own settings next to its EXE (`Bin\D6Studio.ini`); Setup lets the users write
there. A new installation starts from default settings: editor, debugger, designer and formatter
options. An existing `D6Studio.ini` is kept.

## The modernized RTL/VCL in your programs

Programs that you compile with D6 Studio, or with Delphi 6's own IDE and dcc32, use the modernized
units from Delphi 6's `Lib`. [MODERNIZATION.md](MODERNIZATION.md), beside this
file, describes them in full: every feature, its switches and what to know. In short:

- **Compatible.** Existing code, DCUs and component packages compile and link as before. Most new
  behaviour has a global switch back to Delphi 6's (`UseLatestCommonDialogs`,
  `PerMonitorDpiScaling`, `DoubleBufferedViews`, `MainFormOnTaskbar`, `NativeContextMenus` ...).
- **`ModernMan` / `ModernManUtf8`.** Add one of them to the `.dpr`'s uses clause instead of
  `XPMan`. They give the program a current manifest: Common Controls 6, Windows Vista to 11,
  per-monitor V2 DPI awareness, long paths, `asInvoker`. `ModernManUtf8` adds the UTF-8 code page.
  D6 Studio gives a program this manifest itself (the project options below), so there they are
  needed only by a program built elsewhere too.
- **In Delphi 6's IDE**, which writes no manifest, a program gets the current one only from
  `ModernMan` or `ModernManUtf8`; without one it has the classic look, is stretched by Windows on a
  monitor above 100 %, and runs in the system code page. Delphi 6's IDE keeps sources in the system
  code page, so in a `ModernManUtf8` program a string literal with characters beyond ASCII comes out
  wrong - forms and text read at run time are fine. A project built in both IDEs: compile it once in
  D6 Studio after adding a manifest unit, or the compiler reports a duplicate manifest ("Duplicate
  resource(s): Type 24") - D6 Studio's in the project's `.res` - and keeps one. Details:
  [MODERNIZATION.md](MODERNIZATION.md), "Building in Delphi 6's IDE".
- **Unicode through UTF-8.** In UTF-8 mode `string` holds UTF-8, so any character works in the
  VCL, file names, the clipboard, sorting and formatting.
- **Per-monitor DPI.** Forms, fonts, controls, image lists, glyphs and theme parts scale to the
  monitor and rescale when moved. An image list can also be given its images drawn at larger
  sizes, which it shows at the scales they fit.
- **Current dialogs and look.** The Common Item Dialog for `TOpenDialog` / `TSaveDialog`, task
  dialogs for `MessageDlg`, the modern folder picker, Explorer-style list and tree views, and the
  Windows 7 taskbar model.
- **Several monitors.** Hints, drop-down lists and `poDesktopCenter` respect each monitor's work
  area.
- **Windows API.** Fixed Borland bindings, the Vista to 11 additions in the existing API units,
  and new units: `ShellScaling`, `DwmApi`, `WindowsEx`, `WinSock2`, `ShLwApi`, `BCrypt`,
  `WtsApi32`, `PowrProf`, `UserEnv`.
- **FastMM4** is the memory manager, with leak reports (`ReportMemoryLeaksOnShutdown`) and the heap snapshots of
  D6 Studio's debugger.
- **Faster routines.** `Move`, `FillChar`, `Pos` and `SysUtils`' string routines are the Fastcode
  project's, chosen for the processor; message dispatch and record finalization are faster; and
  long-known Delphi 6 bugs are fixed (`Abort`, context menus, grids that flicker, `TDateTimePicker`
  ...).

Project options that D6 Studio applies when it builds a program (each per project):
- **Enable runtime themes** (on by default): a Common Controls 6 manifest when the program brings
  none. D6 Studio's manifest also declares what `ModernMan`'s does: Windows Vista to 11
  compatibility (so Windows does not answer the program as Windows 8), `asInvoker` (no
  VirtualStore redirection of writes into Program Files and HKLM, and no elevation prompt for a
  program named like `setup` or `update`) and long paths.
- **Target Windows** (*Application*, *Output settings*): the Windows the program is for.
  - *Windows 10 1903 or later (UTF-8 code page)*, the default of a project D6 Studio makes. A
    project made by Delphi 6, whose options do not say it, keeps the system code page (*Windows
    Vista or later*) until you choose this entry. The program's manifest asks for
    UTF-8, and the sources go to the compiler in UTF-8. On older Windows, which ignore that code
    page, the program does not start: it says "This program requires Windows 10 version 1903 or
    later." (the modernized RTL; exit code 1150). Choose Vista or XP for a program that must run
    there. A program that uses `XPMan` or `ModernMan` gets
    no UTF-8 (its manifest has none). A program in UTF-8 - this entry, or any that uses
    `ModernManUtf8` - is compiled by the UTF-8 compiler `dcc32u8.exe` (Installing, above): Delphi 6's `dcc32.exe` turns
    text into UTF-16 with the system code page, so a `resourcestring`, a `WideString` constant or
    variable given a literal, or a literal passed as a `PWideChar` would come out garbled when it
    has characters beyond ASCII (`'Caf鑼?` as `Caf鑴欐紡`). Without `dcc32u8.exe` in Delphi 6's `Bin`,
    D6 Studio compiles with `dcc32.exe` and warns about it when the code has such text.
  - *Windows Vista or later (system code page)*: the sources go to the compiler in the system code
    page, as Delphi 6 compiles them.
  - *Windows XP or later (system code page, program header 5.1)*: as Vista, and the modern program
    header (below) gets version 5.1, which Windows XP loads - it refuses 6.0 as "not a valid Win32
    application". What the modernized RTL/VCL imports exists on Windows XP, the modernized runtime
    packages included; what is newer it binds at run time, with Delphi 6's behaviour as the fallback.
- **DPI awareness** (*Application*, *Output settings*, under Target Windows): what the program's
  manifest says about the DPI. *Per monitor V2*, the default, makes the modernized VCL scale its
  forms to the monitor they are on, and again when they move to a monitor of another scale.
  *Unaware* is Delphi 6's: Windows stretches the program's windows on a monitor above 100 %, and
  their text is blurred - the choice for a program whose own drawing does not follow the display
  scale. *System aware* and *Per monitor* are the older modes.
- **Execution level** (*Application*, *Output settings*, under DPI awareness): the rights the program
  asks for when it starts. *As invoker*, the default, runs it with the rights of the user who starts
  it; *Highest available* with an administrator's when that user is one; *Require administrator*
  asks for elevation every time, for an installer or an updater.
- A program that uses `ModernMan`, `ModernManUtf8` or `XPMan` gets that unit's manifest instead of
  D6 Studio's (a program has one manifest), and so does a project whose `.res` holds a manifest of
  its own. `ModernMan` and `ModernManUtf8` declare per monitor V2 and as invoker, `ModernManUtf8`
  also the UTF-8 code page, `XPMan` no DPI awareness. *Messages* warns at every build about an
  option that manifest does not give - the UTF-8 code page with `ModernMan`, for example.
- D6 Studio puts its manifest into the resource file that `{$R *.res}` links. A project source
  without that line - Delphi 6's console applications have none - gets no manifest, and *Messages*
  warns at every build; add the line, or `ModernManUtf8` to the uses clause. *File 閳?New 閳?Console
  Application* writes it.
- **Modern program header (DEP, ASLR)** (on by default): after linking, the program is marked as a
  Windows 6.0 program (Delphi 6's linker writes 4.0; 5.1 for Windows XP), DEP compatible,
  terminal-server aware, and ASLR when it has relocations. With DEP, code that runs from data memory
  ends with an access violation: SOAP's `THTTPRIO` does (its interface stubs lie in heap memory), so
  turn the option off for a program that uses it. `Languages` works under DEP with the modernized
  RTL only.

A program built with runtime packages needs the modernized `.bpl` files of this version at run
time: ship them next to its EXE.

## Win64 programs

*Project ▸ Options ▸ Application ▸ Target platform* Win64 builds the project with the `dcc64` of an
installed RAD Studio, against RAD Studio's RTL and VCL: none of Delphi 6's compiled units, nor the
modernized RTL/VCL's, can be used there. The same project builds for both platforms within these limits:

- **Delphi 6's packages.** dcc64 cannot use a package compiled by Delphi 6, Borland's or a third
  party's. With *Build with runtime packages* on (*Project ▸ Options ▸ Packages*), every package of the
  list must exist for Win64 under that name. Delphi 6's default list names several that RAD Studio does
  not have - `indy`, `bdertl`, `vcldbx`, `visualclx`, `visualdbclx`, `dss`, `websnap`, `webdsnap`,
  IntraWeb's and Rave Reports' -, and the compile stops with `Fatal: E2202 Required package 'indy' not
  found`. For Win64, turn the option off or keep only packages RAD Studio has (`rtl`, `vcl`, `vclx`,
  `dbrtl`, `vcldb`, `adortl`, `xmlrtl` ...); the list belongs to the build configuration, so a Win64
  configuration can have its own.
- **Components.** A component on a Win64 form needs its units compiled by dcc64: its sources on the
  Win64 library path, or a Win64 build of its run-time package. A component that comes only as Delphi 6
  DCUs cannot be used. CLX (`QForms` ...), the BDE, QuickReport, Rave Reports and IntraWeb 5 have no
  Win64 version; Indy, TeeChart, IBX and dbExpress are RAD Studio's own versions, with its unit names
  and interfaces.
- **Design-time stays 32-bit.** D6 Studio designs forms with Delphi 6's design packages. A package
  built for Win64 is for Win64 programs only; install a design package from its Win32 build.
- **The source.** `string` is a Unicode string, pointers are 8 bytes, `Extended` is a `Double`, and
  assembler compiles only as whole x64 routines. The *Win64* tab of *Editor Options ▸ Inspections*
  warns of code that compiles but runs wrong.
- **Strings.** `AnsiString`, `PAnsiChar`, `AnsiChar`, `ShortString` and `WideString` keep their meaning
  on both compilers; `string`, `Char` and `PChar` become UTF-16 for Win64. The VCL's properties and most
  RTL routines take `string`, so an `AnsiString` passed to them is converted (warnings W1057 / W1058),
  and characters its code page lacks are lost. A Win32 program in the UTF-8 code page keeps UTF-8 in its
  `AnsiString`s, which RAD Studio would read in the system code page: declare such text `UTF8String`, an
  `AnsiString` in Delphi 6 and UTF-8 in RAD Studio, right on both.
- **The modernized RTL/VCL.** Its own units (`Utf8Mode`, `WindowsEx`, `ModernMan` ...) are compiled for
  Win64 from Delphi 6's `Source`. The routines it adds to Borland's units (`ScaleForDpi` ...) are not
  there - RAD Studio's VCL does that work in its own way -, and the inspections name the replacement.
  *Target Windows* does not apply: a Win64 program is Unicode already.

## Android programs

*Project ▸ Options ▸ Application ▸ Target platform* Android builds the program with D6 Studio's own
compiler into Android's bytecode and a signed package, `<project>.apk` - no RAD Studio, Free Pascal or
Android SDK; *File ▸ New ▸ Android Application* makes such a project. Run installs the package on
the device Android's `adb` reaches and starts it (`adb` from Android's platform tools, on the PATH or in the
Android SDK) - with several attached, the one chosen in *Run ▸ Android Device* -; *View ▸ Debug Windows ▸ Logcat*
shows the device's log, and *Run ▸ Apply Form Changes* gives the running program what you changed on its forms, its
state kept. *Project ▸ Options ▸ Android* has the package's name, label, versions, SDK levels (Android 7.0
and later by default), permissions and a release keystore on its *General* page, the theme (the device's light or dark one by default), the controls' look (as designed, or the device's own widgets grown to their heights) and the top app bar on *Appearance*;
without one, D6 Studio's debug key signs it. A check box there
writes the App Bundle (`.aab`) Google Play takes beside the package. A `library` builds an Android library (`.aar`)
whose exports an app made with Android Studio calls (*File ▸ New ▸ Other... ▸ Android Library*). The whole
guide - your first program, forms, the language, debugging, releasing - is the book *Android programs* of D6 Studio's help
(*Help ▸ Help Topics*), and [ANDROID.md](ANDROID.md) beside this file, which *Help ▸ Android Programs* opens.

- **The language.** Delphi 6 Pascal without `asm` or the Windows API; `string` is Android's, in UTF-16. Nested
  routines, array properties, structured constants, open arrays, `array of const`, `set of Char`, `goto`, pointers (`New`,
  `P^`, `@` - of fields too -, `PChar` and SysUtils' `Str*` routines, `Inc` of a pointer, `absolute`, memory read as
  another type - `PByte(@I)^`, `absolute` over another type), `GetMem` / `FreeMem` for typed pointers, `FillChar`, `Move`
  and `CompareMem` through Delphi 6's bytes, untyped `var` / `const` parameters, `Variant` with the `Variants` unit,
  old-style `object` types, text and typed files and variant records work as in Delphi - records in Delphi 6's
  layout, so a data file written on Windows reads on the device and a variant part's fields overlay one another as there.
  `TThread` with `Synchronize`, `threadvar` and `SyncObjs`' critical sections and events work as in Delphi 6 too.
- **The units.** The program uses D6 Studio's Android runtime - `System`, `SysUtils`, `Types`, `Classes`, `Contnrs`,
  `Math`, `StrUtils`, `DateUtils`, `IniFiles`, `Graphics`, `Controls`, `StdCtrls`, `ExtCtrls`, `Menus`, `Forms`,
  `Dialogs`, `AndroidApi`, `Variants`, `SyncObjs` and `Windows`' routines that need no Windows (`MulDiv`, `RGB`, `Sleep` ...) -, which Setup
  installs as sources into
  Delphi 6's `Source\Android`; code insight reads them for an Android project. Android's own classes are
  declared in Pascal with `{$JAVA 'package/Class'}` before their type.
- **Forms.** Designed with Delphi 6's components - the palette offers only those the runtime has while an Android
  project's form is shown: labels, buttons, edits, memos, check boxes, radio buttons and groups, list and combo
  boxes, group boxes, panels, bevels, images, page controls, progress and track bars, status bars and report list
  views become Android's own views at their places and designed sizes - the
  designed form scaled to the screen's width, a taller one scrolling -, laid out again by Align and Anchors when the device turns; a main menu is the title bar's menu, a popup menu
  opens on a long press, timers tick; their events work as in Delphi. Further forms show over the main one - a dialog
  form floating -, `ShowModal`, `MessageDlg` and `InputQuery` wait for their answer, and Back closes the top form.
- **Debugging.** Run starts the program under the integrated debugger: source breakpoints, steps (over the
  runtime's units), Pause, the call stack, local variables, watches and value tips of variables, fields and globals,
  Evaluate/Modify and changed values, breakpoint conditions, pass counts and actions, stops at every `raise` with
  Delphi's message, the program's `Writeln` lines in the Event Log. Not for Android: the CPU and the other views of the
  machine, Edit and Continue.

## Building on a build server

`d6build.exe`, which Setup installs into Delphi 6's `Bin` beside `dcc32.exe`, builds a project or a
project group from the command line exactly as D6 Studio's IDE builds it - sources in UTF-8, the
manifest, the build configurations, resource scripts, build events, exception reports -, runs its DUnit tests with
their code coverage, and writes JUnit and Cobertura reports and messages in the formats of MSBuild and
GitHub Actions. Its options, exit codes, reports and examples for GitHub Actions, Azure Pipelines and
Jenkins: [D6BUILD.md](D6BUILD.md), beside this file.
## The IDE

[FEATURES.md](FEATURES.md), beside this file, compares it with Delphi 6's
IDE, area by area: what is new and what works better.

- **One main window**: the Object Inspector, Code Explorer, Object TreeView, Project Manager,
  Components, Messages, To-Do List and the debugger views dock in tabbed groups; a group can float.
- **Delphi 6's Code Explorer**: the unit's classes, routines, types, variables and uses as Delphi 6
  shows them - its categories, icons, order and bold incomplete items (Environment Options 閳?  Explorer), typing to search, Enter to jump, New and Rename that write the source; optionally
  synchronized with the editor both ways (*Synchronize with the editor*, off by default).
- **Form designer** with Borland's real design-time packages and property / component editors,
  visual form inheritance, frames, the Object Repository and component templates, the form
  positioner, and the Diagram tab. Design packages are installed through Component 閳?Install
  Packages.
- **Object Inspector** in Delphi 6's layout, with categories, value glyphs and Unicode property
  values.
- **Code editor** (Scintilla): navigation bar, code completion and code parameters, matching and
  typing aids, a minimap beside the scroll bar, sticky scroll, browse history, bookmarks, a macro recorder with a macro
  library, code templates, a source formatter, and file encodings; flow-control words and identifiers of your own list in colours of
  their own; case, sort and surround commands in Edit 閳?Line and in a menu that a button by the selection
  opens; file tabs in one row or several. Code insight works on Pascal sources. C/C++, C#, resource scripts, IDL, XML,
  HTML, INI-style files (`.ini`, `.dof`, `.dsk` ...), SQL, batch files and make files (`.bpg`)
  are highlighted in the theme's colours, can be folded and have Toggle Comment. Other files are
  plain text.
- **Names by kind**: in a Pascal unit, names are coloured by what code insight finds they are -
  types, routines, properties, fields, variables, local variables, parameters, constants and units
  - a moment after you stop typing or scrolling. A name it does not know keeps the identifier
  colour. Light and Dark colour the kinds; Classic, like Delphi 6, does not. Each kind can also be
  bold, italic or underlined (Tools 閳?Editor Options 閳?Color), as can the kinds of the completion
  list. `Exit`, `Break`, `Continue`, `Halt`, `Abort`, `raise` and `goto` have a colour of their own (*Flow
  control*, Tools 閳?Editor Options 閳?Highlighting), and so do the identifiers you list there (*Custom
  identifiers*).
- **Error Insight** (Tools 閳?Editor Options 閳?Code Insight, on by default): a second after you stop
  typing, the errors of the unit shown are underlined with a wavy line, in Delphi 6's compiler's
  words - syntax errors, undeclared identifiers and members, routines and methods declared without
  an implementation, methods implemented without a declaration or with another heading. Hover over
  one for its message; they are marked beside the scroll bar, counted in the status bar (click the
  count to see the list) and listed in the *Error List* (View ▸ Output Windows ▸ Error List, a tab beside Messages that
  comes to the front when the file gets errors, its title red while it has any; double-click
  to go to one). A name is reported only
  where every place it could come from is known: when a unit the file uses cannot be found with its
  source (one that comes as a DCU only), or a class's ancestor is unknown, its names are not
  checked. The compiler stays the judge: Error Insight finds the common mistakes as you type, not
  every error dcc32 would report.
- **History** (a tab after Code, Design and Diagram): the versions of every file, kept by D6 Studio
  in `%LOCALAPPDATA%\D6Studio\History` - at each save, the unsaved text every 5 minutes, the text a
  close without saving or a reload lets go, a change made by another program, the text before
  Format Project rewrites it. A timeline by day beside the chosen version's differences with the
  text now (inline or side by side, the changed words marked); *Restore Version*, *Restore Change*
  for one block, the routines each version changed, a search through the versions, labels. Tools 閳?  Editor Options 閳?Display 閳?*Keep file history* turns it off, *Versions kept* (50) sets how many a
  file keeps. It takes the place of Delphi 6's `.~pas` / `.~dfm` backup files.
- **Colour themes** (Tools 閳?Editor Options 閳?Color): Light, Dark and Classic built in, and themes
  of your own - every colour of the editor, its margins and highlights, the names by kind, the
  debugger's lines and the completion list, with a live sample; choosing an element shows where it
  is in the sample. Changing a built-in theme makes your own copy of it; themes can be duplicated,
  renamed, deleted, imported and exported (`*.d6theme`). *Tools | Import Delphi 6 Settings* takes
  Delphi 6's current colours.
- **Projects and project groups** compiled with Delphi 6's dcc32; Win64 builds through RAD
  Studio's dcc64 when one is installed (Professional or a higher edition: the compilers of a Community Edition or a trial do not
  compile from the command line). A project's resource scripts (`{$R 'x.res' 'x.rc'}`, *Add
  to Project* of a `.rc`) are compiled by Delphi 6's brcc32 when they or a file they name change.
  As in Delphi 6, packages opened with *File | Open* while a project is open stay beside it, any
  number of them, each in its own package editor; the Project Manager lists them after the project
  group, the one opened last is the active project, and a double click makes any project the
  active one (*Add Existing Project* puts a package into the group).
- **Integrated debugger**: breakpoints, watches, local variables, call stack, threads, modules,
  event log, evaluate/modify, CPU and FPU views; while stopped, the variables' values at the ends of the lines.
  Remote debugging: a program on another computer of the network, Windows XP or later, through D6 Studio Remote
  Debugger (`D6RemoteDebugger.exe`, of the same D6 Studio version) running there; a Win64 program through
  `D6RemoteDebugger64.exe` there.
- **Resources and type libraries**: a resource view (bitmaps, icons, cursors, string tables,
  version, manifest), Import Type Library, Import ActiveX Control and the Type Library view.
- **Experts**: Open Tools API experts (packages and DLLs), GExperts and CnWizards among them. *Tools 閳?Environment
  Options 閳?Experts* turns DLL experts on and off, adds, removes and orders them - Delphi 6's own list.
- **AI assistant** (View 閳?AI Assistant): a chat in a dockable window that reads, searches, edits
  and compiles the code and changes forms through the IDE. It also opens, makes, builds and runs projects and
  debugs their programs with the IDE's debugger, runs command lines, stages and commits in the project's Git
  repository (never a push), searches the web and reads web pages. It asks you before every change, build, run,
  command and commit, in its conversation - a command your rules in `.d7ai\settings.json` allow runs without asking,
  one they deny never; the same file holds hooks (after a save, before a commit, at a turn's end) and tools of the
  project's own, and a project's file applies only once you trust it. It keeps notes in `AGENTS.md` (`/init`,
  "remember that ..."), reads your skills in `.d7ai\skills` when a task needs one, can look at the running program's
  window and explains why the program stopped in the debugger (*Ask About the Exception*). Its sub-agents may use a
  cheaper model, and a message sent while it works reaches it at its next step. Its
  backends: Claude (Anthropic's API), OpenAI, OpenRouter, Ollama, LM Studio and any
  OpenAI-compatible endpoint, with your API key where the service needs one (Settings in its
  window); with Ollama or LM Studio the model runs on your own computer, and your code stays there. Its list of providers and models - with their context windows and prices - is a file
  you can edit (Settings, *Edit the list...*), to add models or OpenAI-compatible services. Type `/` for its
  commands - built in, or Markdown files of your own in the project's `.d7ai\commands` -, `@` to send a file
  with the message (the next message's attachments show above the box); Ctrl+F finds text in the conversation, Up
  brings back your earlier messages, each turn ends with its time and tokens; its Ask mode only reads and plans; the
  code editor's menu has an *AI Assistant* submenu
  and the Messages view's *Fix with AI Assistant*. The files its conversation names - a tool's file, search
  hits and errors, the files of its answers - open in the code editor at their line with a click. Each change
  shows its lines in the conversation, and a code block goes into the code editor with *Insert at Cursor*. Turned
  on in Settings (*Inline completion*), it suggests code as you type, with the chat's model, a faster one you choose or
  a code model's fill-in-the-middle endpoint: the suggestion shows in grey at the cursor, Tab puts it in, Ctrl+Right its
  next word, Alt+] shows another.
- **Git** (View ▸ Git, View ▸ Git History): the changes of the active project's repository in a
  dockable view - stage, commit, discard, branches, fetch, pull, push, stashes -, the history,
  diffs and blame, and Git in the code editor's local menu (the editor's unsaved text included). It
  runs Git for Windows' `git.exe`.
- Both experts are design packages that Setup installs unless they are left out on its Components
  page (`AiHarness.bpl`, `GitExpert.bpl` in Delphi 6's `Projects\Bpl`) and registers with Delphi 6, so both D6 Studio and Delphi 6's own IDE
  load them (they use only Delphi 6's Tools API; their sources also build for RAD Studio's IDE, 32-bit and 64-bit, in its light or dark theme:
  their READMEs); Component ▸ Install Packages in either IDE turns
  them off or removes them for both.
- **Delphi 6's keyboard defaults** and menus.