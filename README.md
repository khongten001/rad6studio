# RAD Studio

**RAD Studio** is a C++Builder 6 IDE built from the [D6 Studio](https://github.com/iznoguuud/d6studio)
sources with C++Builder 6's `dcc32`, running on a modernized RTL/VCL. It opens, builds, designs and
debugs C++Builder 6 projects (`.bpr`) while keeping the layout and the familiar workflow of the
Delphi/C++Builder IDE. C++ code insight works on the VCL headers and the project's own files:
completion, parameter hints, Find Declaration, tooltips, Error Insight from `bcc32`, the navigation
bar and the Diagram, with the unit's header declarations merged in.

![RAD Studio: the main window with the C++ form designer and the Components view](screenshots/rad6-designer.png)

![RAD Studio: the empty workspace with the RAD background](screenshots/rad6-main.png)

![RAD Studio's start-up screen](screenshots/rad6-splash.png)

## Download

The setup is on the [Releases](https://github.com/tony2u/rad6studio/releases/latest) page:

`RADStudio-2.2.2.4-setup.exe`

RAD Studio checks its [GitHub releases](https://github.com/tony2u/rad6studio/releases) for updates
(*Help | Check for Updates*). **Update** downloads the new setup, verifies its SHA-256, restores the
previous C++Builder 6 patch from its backup, installs the new IDE over the old one and applies the
new patch; `D6Studio.ini` and the user's settings are kept.

It needs:

- **C++Builder 6 with Update 4** (Enterprise or Professional), English, 32-bit, already installed.
- **Windows 10 1903 or later** (the IDE is 32-bit; it runs on x86 and x64 Windows).
- **Administrator rights** for Setup.
- `bcb.exe` closed while Setup runs.

Setup finds C++Builder 6 through `RootDir` of
`HKEY_CURRENT_USER` or `HKEY_LOCAL_MACHINE\Software\Borland\C++Builder\6.0`.
It checks the patch's payload by SHA-256 before it replaces anything, but it does not
version-check the installed build: use the C++Builder 6 Update 4 (English, 32-bit) build above.
Both the Enterprise and Professional editions are supported: their Update 4 run-time packages are identical and Setup applies the same patch to either.

### What Setup changes

- Installs the IDE as `<C++Builder 6>\Bin\RAD6Studio.exe` and creates a **RAD Studio** shortcut on
  the desktop.
- Patches the installed C++Builder 6 in place: the rebuilt run-time packages (`rtl60`, `vcl60`,
  `dbrtl60`, `vcldb60`, `vclx60`) in the 32-bit system folder (`SysWOW64`), the units and packages
  under `Lib`, the C++ headers under `Include\vcl`, and the VCL sources under `Source\vcl`.
- Keeps the original files under `<C++Builder 6>\RAD6Studio\backup`. Uninstalling RAD Studio
  restores them and removes the IDE; your `D6Studio.ini` settings are kept across updates.
  Packages built while it was installed, and programs built with run-time packages, were compiled
  against the modernized RTL/VCL and need building again in C++Builder 6 after uninstalling.
- Leaves C++Builder 6's own compiler, IDE and design packages in place: RAD Studio is an
  additional IDE, not a C++Builder 6 replacement.

### What the 1.5 alignment adds

RAD Studio is now based on d6studio 1.5.0.0, the Delphi 6 port of d7studio 1.5.0.0. The shared IDE
gained:

- the reworked **Components view** (tool bar, letter bar, favourites, captions, classic look);
- **Default Layout** and **Debug Layout** desktops, and *Reset Layout*;
- **Profiler**, **Diagnostic Tools**, **Memory Leaks** and **Coverage** views;
- **Test Explorer** for DUnit tests;
- **build configurations** and **exception reports** for Delphi projects;
- **release notes on update**, the new grouped Edit/View menus and the AI project/debug tools.

### What the 1.6 alignment adds

RAD Studio now carries d7studio 1.6.0.0's IDE changes as well:

- **spelling** in the code editor, the Object Inspector and *Project | Check Spelling*;
- the reorganized **View** menu, floating **Browser / Call Hierarchy / Type Hierarchy / Debug Inspector**
  windows, and **file tabs at the right**;
- the reworked **minimap**, **comment paragraphs** in code tips, and the redrawn **AI Assistant** and
  **Git** views.

The modernized RTL/VCL and the BCB6 packages did not change in 1.6.0, so only the IDE and the two experts were
rebuilt.

### What 1.6.1 adds

RAD Studio now carries **d6studio 1.6.1.0**'s IDE changes as well (d7studio 1.6.1.0): large projects
stay quick (Code Lens, Error Insight, the inspections, the Project Manager, Find in Files), the form
designer handles forms of thousands of components faster (paste, delete, move and align many at once,
undo, the zoomed view), and a To-Do item ticks with Space on its row. The modernized RTL/VCL gained
the Fastcode project's string and memory routines, faster message dispatch and record finalization,
and the 1.6.1 fixes; the BCB6 runtime packages, libraries and headers were rebuilt from it.

C++ projects keep the RAD Studio `bpr2mak` + `make` build, the compiler progress dialog, the C++
form designer and the TD32 debugger. The C++-specific parts of build configurations, exception
reports, DUnit tests and remote debugging are not adapted yet; see
[RELEASE-NOTES-RAD6.md](RELEASE-NOTES-RAD6.md).

### What 1.6.2 adds

RAD Studio now carries **d7studio 1.6.2.0**'s IDE changes as well (through d6studio 1.6.1.1):
downloads and the update check go through a proxy as git and curl do (`HTTPS_PROXY` with its login,
`NO_PROXY`), else Windows' proxy settings (automatic detection and the setup script) or netsh's,
with retries and a download that resumes where it stopped; the update notes render as the Markdown
preview does, their links opening in the browser; a control added to a form gets *ParentBackground*
off, so a themed panel, group box or radio group paints its own colour, and the designer no longer
flickers when one repaints; docked views keep their least size and the groups they are in when the
layout is rearranged; new forms use Tahoma and open centred. The Windows 11 components gained
TW11SearchBox and a sample control; the AI assistant follows the project's `AGENTS.md` and
`CLAUDE.md` and shows the effort the next message goes with.

The modernized RTL/VCL did not change in 1.6.2; the IDE, the two experts and the Windows 11
components were rebuilt. C++ projects keep the `bpr2mak` + `make` build and the gaps listed above.

### What 1.6.3 adds

RAD Studio now carries **d6studio 1.6.3.0** (d7studio 1.6.3.0)'s IDE changes as well: the Diagram
tab's mouse pointer zooms with the diagram, a view that floats for the first time opens centred on
the main window, an expert's key binding that hands a key on lets the IDE's own command run, and a
data module, frame or form a creator makes without a name is named after its unit. The shared AI
assistant gained saved chats, a review of its changes, slash commands and `@file`, Ask mode, its
commands in the editors' menus and pictures; the optional experts are in the shared sources but are
not installed by this setup.

The modernized RTL/VCL did not change in 1.6.3, so only the IDE was rebuilt. The C++ project model,
the `bpr2mak` + `make` build, the C++ form designer and the TD32 debugger are unchanged.

### What 1.6.4 adds

RAD Studio now carries **d6studio 1.6.4.0** (d7studio 1.6.4.0)'s IDE changes as well: a Data
Explorer that shows the project's database connections - the saved ones and those of its forms, ADO,
dbExpress, InterBase Express and the BDE - with their tables, fields and procedures; SQL files that
run on a connection, with a question before a statement that changes data, and completion of the
connection's tables and their fields; the rows a query returns in a Query Results view, a page at a
time, sorted by a column, copied or exported; and a table, field, procedure or connection dragged
onto a form with its components. Every dialog now opens centred on the main window, also one opened
from a floating view. The image editor has its drawing tools in a second tool bar with *Tool Options*
at its end, its list of an icon's images at the left edge, and its colours as high as the palette. A
designed form's title bar is the one the running program shows. Enter in a view's tree or list no
longer beeps; the optional experts are in the shared sources but are not installed by this setup.

The modernized RTL/VCL and the BCB6 packages did not change in 1.6.4, so only the IDE was rebuilt.
The C++ project model, the `bpr2mak` + `make` build, the C++ form designer and the TD32 debugger are
unchanged.

### What 1.6.5 adds

RAD Studio now carries **d6studio 1.6.5.1** (d7studio 1.6.5.1)'s IDE changes as well: *Search | Find
in Forms* finds the components of forms by their class (with *Descendants*), name and property values -
as text, as the whole value or as a regular expression - in the active project, the project group, the
open forms or a folder, and lists them in Search Results; a double click opens the form with the
component selected. *Search | Replace in Forms* sets or removes a property, replaces the class of
components or renames them by a pattern, the changes previewed in the Refactorings view. *Search |
Structural Search* and *Structural Replace* find Pascal code by its structure, with placeholders for
expressions, names and statements, saved patterns (.d6patterns files) and each pattern as an editor
inspection. The code of the views and dialogs moved to units of their own; no feature changed with it.

The modernized RTL/VCL and the BCB6 packages did not change in 1.6.5, so only the IDE was rebuilt.
The C++ project model, the `bpr2mak` + `make` build, the C++ form designer and the TD32 debugger are
unchanged.

### What 1.6.6 adds

RAD Studio now carries **d6studio 1.6.6.1** (d7studio 1.6.6.1)'s IDE changes as well: `cb6build.exe`
builds a Delphi 6 project or project group from the command line as the IDE does - build
configurations, sources in UTF-8, manifests, resource scripts and exception reports -, runs the DUnit
tests with their coverage and writes JUnit and Cobertura reports, its messages in Delphi's, MSBuild's
or GitHub Actions' format. It builds C++Builder 6 projects too - `.bpr`, `.bpk` and the project groups
`.bpg` - through `bpr2mak` and `make`, with the same messages and exit codes
([source/CB6BUILD.md](source/CB6BUILD.md)). The Components view's category list is a drop-down that
scrolls with the wheel; a dialog's Help button shows the help of the place the keyboard was in, and
every dialog has a white body (the *Dialog background* option is gone); *Help | About* no longer
carries the lines of Windows' version, Delphi's folder and the code pages. The AI Assistant opens the
files its conversation names.

The modernized RTL/VCL gained the combo boxes' `DropDownCount` fix for visual styles; the BCB6
packages, the patch and the headers were rebuilt from it. The IDE and the two experts were rebuilt.
The modernized RTL/VCL patch of the BCB6 setup carries the 1.6.5.1 changes and the `DropDownCount`
fix. The optional experts remain in the shared sources but are not installed by this setup.

### What 1.6.6.3 adds

*File | New | Other* now has a **C++Builder** page beside Delphi's: C++Builder Application,
C++ Console Application, C++ Dynamic-link Library, C++ Form, C++ Data Module and C++ Unit, each
written as C++Builder 6's own templates (`.bpr`, `.cpp`, `.h`, `.dfm`); the Delphi page keeps the
Pascal items. *New ... - Save Project As* defaults to the kind chosen - `C++Builder project (*.bpr)`
for a C++ project, `Delphi project (*.dpr)` for a Delphi one - so a C++ project is not saved as a
`.dpr` by mistake.

The IDE's executable is now **`RAD6Studio.exe`** (with `RAD6Studio.map`), not `D6Studio.exe`, so it
no longer shares its name with D6 Studio's.

### What 1.6.6.2 adds

RAD Studio now carries **d6studio 1.6.6.2** (d7studio 1.6.6.2)'s IDE changes as well: a project's
desktop file also keeps the arrangement of the views, which opening the project or project group
brings back; indentation guides in Pascal code follow the blocks (from each `begin`, `try`, `case` or
`repeat` to its `end`); names coloured by kind and parameter names cover the whole unit when it opens
and after an edit; a view docked at the top of the editor area lies above the file tabs.

The IDE and the two experts were rebuilt; the modernized RTL/VCL patch (with the combo boxes'
`DropDownCount` fix) is that of 1.6.6.1 in this build. The optional experts remain in the shared
sources but are not installed by this setup.

### What 1.7 adds

RAD Studio now carries **d6studio 1.7.0.0** (d7studio 1.7.0.0)'s IDE changes as well: build events
(*Project | Options | Build Events* runs pre-build and post-build commands with macros, their output
in Messages, and a command that fails fails the compile; `cb6build` runs them for Delphi 6 projects);
heap snapshots (*View | Analysis Windows | Heap Snapshots* takes a snapshot of what the program has
allocated - by class, strings and other memory, and in FullDebugMode by the line that allocated it -,
compares each one with the one before, and saves, opens and compares again); the file pages' Design tab
comes before Code; compiling an installed package takes the forms that use it out of the designer and
brings them back with the new build, unsaved changes kept, and uninstalling or switching off such a
package offers to close those forms instead of refusing. Animations jump to their end when Windows'
animation effects are off.

The IDE, `cb6build` and the two experts were rebuilt against the new RTL/VCL. The modernized RTL/VCL now
carries `System.HeapSnapshotProc`, which the memory manager - and `FastMM4` in FullDebugMode - uses to
list its allocated blocks for the debugger; the BCB6 packages, the static libraries, the C++Builder 6
patch (`Update4`) and the Delphi 6 patch (`Update2`) were rebuilt from the new sources. The optional
experts remain in the shared sources but are not installed by this setup.

### What 1.7.0.1 adds

- **Project options for C++Builder projects** - *Project | Options* now shows the same pages as a
  Delphi project's dialog (Forms, Application, Compiler, Compiler Messages, Linker,
  Directories/Conditionals, Build Events, Version Info, Packages) instead of the small four-field
  window. The Directories/Conditionals page's include and library paths and its defines, and the
  Packages page's run-time packages, are read from and written back to the `.bpr`'s macros;
  *Use runtime packages* off clears `PACKAGES` and the `USEPACKAGES`/`_RTLDLL` defines, so the
  program links the RTL statically.
- **The header beside a C++ unit** - a C++ source's view tabs now name its file (`Unit1.cpp`), with
  `Unit1.h` between it and *Design*; the header is shown, edited and saved in the same window.

### What 1.7.0.2 adds

- **Import settings** - the dialog offered at the first start, *Tools | Import C++Builder 6
  Settings* and its note name **C++Builder 6** and **RAD Studio**, not Delphi 6 and D6 Studio.

### What 1.7.0.3 adds

- **Static linking** - the Linker page of *Project | Options* has a **Linking** group with
  **Use dynamic RTL** and **Use debug libraries**. With *Use dynamic RTL* and *Build with runtime
  packages* both off, the `.bpr` now links `rtl.lib` and `vcl.lib` statically (it uses
  `cp32mt.lib` instead of `cp32mti.lib`, drops `Memmgr.Lib` and `_RTLDLL`, and adds `$(SPARELIBS)`
  to `ALLLIB`), so the build no longer stops with `Fatal: Unable to open file 'SYSTEM.OBJ'`.
- **Debug libraries** - *Use debug libraries* switches the linker's library path between
  `$(BCB)\lib\release` and `$(BCB)\lib\debug`.

### What 1.9 adds

RAD Studio now carries **d6studio 1.9.0.0**'s changes as well (d7studio 1.9.0.0, with 1.8.1.0, 1.8.1.1 and
1.8.1.2): **Edit and Continue** for the Delphi projects in a group (*Run | Apply Code Changes* changes
the routines whose code changed while the program stands, *Run | Restart Routine* begins the current
routine again, and *Project | Options | Linker | Reserve room for Edit and Continue* keeps the room they
are written into - a C++Builder project has none of it, its debugger cannot patch it, and none of its UI
is shown); the palette bar's **categories as tabs**; the title bar's *Save Current Desktop* button;
**project options rewritten like the project's files** (*Save* / *Save All*, the `.res` rebuilt, asked
about on close - a compile uses the unsaved values; a C++Builder project's `.bpr` options are left as
they were); *Default Project Options*' Application page; **file associations** that keep the icon
Explorer showed for a type; an unloaded expert's hooks taken off the IDE's windows; `ShowMessage` and
`MessageDlg` **centered on the active form** (the RTL/VCL patch to C++Builder 6's `Dialogs.pas`).

The Windows 11 components at 1.9 - Windows' own notifications, the icons' shapes before Windows 10 -
are in the shared sources; the RAD Studio setup still does not install them.

The IDE, `cb6build`, the experts and the C++Builder 6 patch were rebuilt; the load gate reports no
regressions.

### What 1.8.0.3 fixes

- **The sample components compile** - `TCCalendar`, `TCColorGrid`, `TCGauge`, `TCDirectoryOutline`,
  `TCSpinEdit` and the other controls of the *Samples* page now put the header they really have
  into the form's unit - `#include <Ccalendr.h>`, `<Cgrid.h>`, `<Cgauges.h>` ... - instead of a
  `.hpp` no installation has, so the compile no longer stops at *Unable to open include file*. The
  header is looked for in the project's, the C++ Library page's and C++Builder's include folders;
  a project made before gets its include lines corrected when it is saved or built.
- **The samples' package is linked** - those components come from `bcbsmp.bpi`/`bcbsmp60.bpl`,
  which the package list did not know (a C++ package has no package info table); it is read from
  the package's own exports now, so `PACKAGES` gets `bcbsmp.bpi` and the link no longer stops at
  `Unresolved external 'TCColorGrid::TCColorGrid'`.
- **InterBase controls no longer crash without the InterBase client** - with C++Builder 6
  installed without its *InterBase Client*, dropping a `TIBClientDataSet` or `TIBQuery` gave an
  access violation (`dbrtl60.bpl`, `ibxpress60.bpl`): the control's constructor loads `gds32.dll`
  and raises, then its destructor reads members it never made. Such a control is now refused with
  a message that names `gds32.dll`; install the InterBase Client (or put a `gds32.dll` - Firebird's
  `fbclient.dll` renamed - on the `PATH`) to use the InterBase controls.
- **WebSnap and SOAP projects link** - a `TXMLBroker` or `TInetXPageProducer` linked
  `webdsnap.bpi` alone and stopped at `Fatal: Unable to open file 'WEBCONST.OBJ'`; the packages a
  project links now bring what they require themselves (`inetdb.bpi`, `inet.bpi`, `xmlrtl.bpi`,
  `dsnap.bpi` ...), as C++Builder's IDE does.
- **A crash leaves a record** - an access violation no Delphi code catches - one in a package that
  the IDE called, which ended RAD Studio without a word and with nothing in `error.log` - is now
  written there with the faulting address (module, offset and exported symbol) and saved as a
  minidump, `error-<date>-<time>.dmp`, beside the log for a debugger to open.
- **The compiler's *Out of memory* says what it means** - `bcc32` compiles one unit with 64 MB of
  memory, and a unit that includes a large type library's import header - the five Office 2000
  ones, some 15 MB of declarations each - runs out of it; the compiler says only
  `Fatal F1008 ... Out of memory`. The Messages view and `cb6build.exe` now follow that line with
  the reason and the way out: split the components over more units (no more than three Office 2000
  libraries in one) or use COM at run time.

### What 1.8.0.2 fixes

- **The Components view is back at the right** - the 1.8.0.1 default layout had put it behind the
  Object Inspector at the lower left; it has a group of its own at the right again, below the Project
  Manager's, as before 1.7.1.0. A layout that 1.8.0.1 saved is corrected at the next start.
- **Editor colours come back** - a colour theme of the user's that had no colours of its own (its
  text and ground both *default*) painted every `.cpp`, `.h` and `.pas` character black; such a
  theme now uses the built-in *Light* palette, so comments, keywords, strings and directives are
  coloured again.
- **Chinese, Japanese and Korean text in the Object Inspector** - the IME's characters were taken
  for UTF-8 and became U+FFFD (a caption of `按钮` was saved as `#65533#65533`); the Object
  Inspector's value edit now reads them in UTF-16 and keeps them as typed.

### What 1.8.0.1 adds

- **The components' packages are linked** - a component whose class comes from a run-time package
  other than `vcl`/`rtl` - `TChart` in `tee.bpi`, `TDBGrid` in `vcldb.bpi`, `TQuickRep` in
  `qrpt.bpi` ... - now puts that package into the project's `PACKAGES` and its `.lib` into
  `SPARELIBS` when the project is saved or built, as C++Builder 6's own IDE does when the component
  is put on a form. The link no longer stops at `Unresolved external 'Chart::TChart::'`; a project
  made before gets the packages at its next build (or save), and static linking gets the `.lib`.
- **An event handler's caret goes into its body** - double-clicking a component puts the caret on
  the first line between the handler's braces. A handler with nothing between them gets a blank line
  with a Tab and the caret goes after the Tab, the line a new Delphi handler's empty body has; a
  second double click finds the line already there. The caret is placed by the line's bytes, so a
  Tab indentation puts it after the Tab.
- **C++ Library page** - *Tools | Environment Options* has *C++ Library* beside *Delphi Library*
  (the page that was *Library*): *Library path* and *Include path*, the package folders *BPL output
  directory* and *DCP output directory*, and *Browsing path*. The compiler and the linker add the
  two path lists to every C++Builder project's own search paths, so a folder of headers - a
  component set's, a library's - added there is found by every project without changing each
  project's options; a C++ package's `.bpl` and `.dcp` default to the C++ package folders, and the
  debugger looks for C++ sources on the C++ browsing path. The defaults are C++Builder 6's own,
  `$(BCB)\include;$(BCB)\include\vcl` and
  `$(BCB)\lib;$(BCB)\lib\obj;$(BCB)\lib\release;$(BCB)\lib\psdk`; `cb6build` reads the same settings
  from `D6Studio.ini`.

### What 1.8.0.0 adds

- **The shared IDE's 1.8.0.0** - *Default Project Options* (Project | Options without a project), the
  Object Inspector's right-click row menu and Esc, the Inspections tabs, the Event Log's text for
  exceptions that are no Delphi exception, SSE/SSE2 names in the CPU view, optimized locals read
  right, and the *Spelling* fixes of the Object Inspector.
- **Input methods (Chinese, Japanese, Korean)** - text entered with an IME into an edit arrives as
  typed, emoji included, instead of replacement characters.
- **Win64 is next** - the sources carry d7studio 1.8.0.0's Win64 support, but this version builds
  32-bit programs only: no Win64 target platform, no 64-bit debugger, and `cb6build -platform Win64`
  says so. The next version turns it on with RAD Studio XE3 or later (bcc64, C++Builder's 64-bit
  compiler, first came with XE3).

### What 1.7.1.1 adds

- **New C++ projects match C++Builder 6** - the new-project templates write C++Builder 6's own
  `WinMain` (its `catch (...)` handler included) and its single 32 x 32 application icon; the
  project's `.res` no longer carries the whole icon group of `bcb.exe`. Built with the same
  options, a new project's program is now exactly the size of the one C++Builder 6 builds.

### What 1.7.1.0 adds

- **Palette bar** - the Design view has a second bar above the form with a category's components: drag
  one onto the form, click it and then the form, or double-click it into the selected container, with
  the Components view's favourites and usage. *Tools | Environment Options | Designer | Show palette
  bar* shows or hides it.
- **Default Layout** - the Components view is a tab beside the Object Inspector, the Project Manager's
  group is hidden at the right edge, and the Object Inspector gets more of the left area.
- **Desktops** - the box on the title bar is always there and works like the window's caption buttons;
  the Desktops button on the tool bar row is gone.
- **Fixes** - the main window reopens on the monitor it was closed on, and *Debug | Inspect...* (Alt+F5)
  opens the Inspect dialog again.

The same page has **DXTools**, `DXTools-<version>-setup.exe` (with its `.sha256`): the AI assistant, Git
and the Windows 11 components without D6 Studio, for the IDEs you choose on its *Select IDEs* page -
Delphi 6 with the modernized RTL/VCL of D6 Studio's patch (where D6 Studio itself is installed, its own
setup installs them), and the 32-bit and 64-bit IDE of the RAD Studio version they were built with, which
that page names; the W11Demo gallery comes with the components and builds with either. An IDE must have started once.
Uninstalling takes the packages and library paths out again.

### What the 2.1 alignment adds

RAD Studio now carries **d6studio 2.1.0.0** (d7studio 2.1.0.0):

- **the Android runtime grown up** - a canvas to draw on, touches and keys, threads with `Synchronize`,
  several forms with dialog forms and message boxes, ComCtrls' page control, list view, track and status
  bars, more controls (buttons, trees, grids, pickers, splitters, scroll boxes), sockets (ScktComp's and
  Indy's TCP and UDP clients and servers), the device (clipboard, share, notifications, sensors,
  location, camera), the light or dark theme and the App Bundle Google Play takes;
- **nine Android demos** in `Demos\AndroidDemos` (Pascal, one feature each) and the C++ demo beside them;
- **the C++ page builds them too**: the front end takes a form's own `Show`, `Hide` and `Visible` (2.1's
  `TCustomForm` declares them again), a `.dfm`'s sets (`Font.Style`, `Anchors`, `BorderIcons`) lower to the
  value the runtime keeps them in, and the new runtime units' headers are in `Include\Android\`;
- **the modernized RTL/VCL of 2.1** - the UTF-8 layer lives in `SysUtils` now -, rebuilt for C++Builder 6:
  the run-time packages, the static libraries, the `.bpi`s and the headers;
- **form zoom and scroll memory** in the form designer, and 2.1's other IDE changes.

C++ specifics are in [RELEASE-NOTES-RAD6.md](RELEASE-NOTES-RAD6.md).

### What the 2.2 alignment adds

RAD Studio now carries **d6studio 2.2.2.0** (d7studio 2.2.2.0):

- **the Android runtime, further** - databases through Delphi 6's ADO components on SQLite and the data-aware
  controls, Indy's HTTP and HTTPS, XML, interfaces, actions, frames, tool, tab and header controls, rich and
  masked edits, the common dialogs, a media player and a web browser; speech, background work, Bluetooth, NFC
  and Android libraries (`.aar`); *Run | Android Device*, *View | Debug Windows | Logcat*, *Run | Apply Form
  Changes* and the *Crash Reports* window;
- **Material controls** on a palette page of their own - TSwitch, TSlider, TTextField, TCard, TChip, TSnackbar,
  TBottomNavigation, TTabBar and the rest -, drawn in Material 3 on the phone, in the form designer and in
  Windows programs; Setup's Material task installs their packages, their units and the Roboto font;
- **sixteen Android demos** in `Demos\RAD6Studio\AndroidDemo` - seven more programs (Database, Actions, Notes,
  Media, Web, Material) and an Android library -, the C++ demo in `AndroidDemoCpp`, and `ModernDemo` and
  `OtaDemo` beside them;
- **the C++ page keeps up**: the runtime's 84 units' headers (85 with `Android.hpp`) are regenerated in
  `Include\Android\`, a C++ program compiles only the units its `#include`s name, and a form's inline frame
  stops the build with the reason rather than being left out;
- **the project options** are the `.dof`'s `[RAD Studio]` section, which a project's `[D6 Studio]` one is
  moved over to when it is opened.

C++ specifics are in [RELEASE-NOTES-RAD6.md](RELEASE-NOTES-RAD6.md).

## What you get


- **C++Builder 6 projects** - open and manage `.bpr` projects, add or remove C++ sources and
  resource scripts, build with `bpr2mak` + `make`, compile and run, with the compiler progress
  dialog, compiler messages and error navigation.
- **C++ forms** - *File | New | C++ Application*, *Form* and *Unit*; the form designer, palette and
  Object Inspector work with C++ forms, and event handlers are written to the `.h` and `.cpp`
  files beside the `.dfm`.
- **C++ debugging** - breakpoints, stepping, Local Variables, Call Stack and Program Reset, reading
  the TD32 debug information C++Builder 6 writes.
- **Android programs** - a project can target Android and is built to a signed `.apk`, installed and
  started on a device and debugged over JDWP, by RAD Studio's own compiler, packager and debugger -
  no Android SDK or NDK. The Delphi page builds Android programs from Pascal; the C++ page builds
  them from C++Builder 6's C++ with its own C++ front end, which stops - at the place, with the
  reason - at what the runtime does not have (`asm`, exports, the Windows API, templates, multiple
  inheritance, a class passed by value). *File | New | Other... | C++ Android Application* writes a
  C++Builder VCL project whose `main()` starts the form `Unit1`; the form designer and the palette
  work on it as on a Win32 form. A C++ program can also build its UI in code (`Demos\AndroidDemoCpp`).
- **The RAD Studio IDE** - docked and tabbed views, the Scintilla code editor with code insight,
  Error Insight, quick fixes, refactorings, Find and Replace in Forms, Structural Search and Replace,
  history, code metrics, diagrams, light and dark themes, and the familiar Delphi 6/C++Builder layout.
- **Profiler and diagnostics** - *Run | Profile*, the Profiler view with its call tree and flame
  graph, *View | Debug Windows | Diagnostic Tools* with process memory and CPU graphs, the
  Memory Leaks view and coverage.
- **Desktops and the Components view** - Default and Debug layouts, *Reset Layout*, the letter bar,
  favourites and the classic look of the Components view.
- **Delphi-side 1.5 features** - build configurations, exception reports and the DUnit Test
  Explorer. These are available for Delphi projects; the C++ project model does not use them yet.
- **The modernized RTL/VCL** - programs built with the patched C++Builder 6 can use UTF-8 as their
  code page, per-monitor DPI awareness, the current Windows file and folder dialogs and the Windows
  API from Windows XP up to Windows 11, while remaining binary compatible with C++Builder 6
  packages and existing DCUs.


The optional AI assistant, Git expert and Windows 11 components of D6 Studio are in the shared
sources but are **not installed by the RAD Studio setup**. C++Builder 6 is 32-bit only: there is
no 64-bit target and no C++11 or later (the compiler is bcc32 5.6).

The 1.5 alignment is complete for the shared IDE, but some new features are still Delphi-first:

- **C++ build configurations** are not mapped to `.bpr`; the Configuration Manager edits the
  `.dof` of Delphi projects.
- **C++ exception reports** are not linked into `.bpr` projects; the option is disabled for them.
- **Test Explorer** needs DUnit, which C++Builder 6 does not ship.
- **Remote debugging** and the **Delphi 6 help file** are present as shared sources but are not
  installed or validated by the RAD Studio setup yet.

## Building from source

The IDE is built with C++Builder 6's own command-line compiler and against rebuilt RTL/VCL
packages. The build expects:

- **C++Builder 6 Update 4**, English, 32-bit, in `C:\Program Files (x86)\Borland\CBuilder6`
  (or pass `-BcbRoot` to the scripts);
- the **Phase 1 outputs** in `work\p1`: the rebuilt DCPs in `work\p1\build` and the DCUs/DLLs in
  `work\p1\extra` (made by the scripts in `tools\pkg`; they are not committed, because they contain
  builds of Borland's RTL/VCL);
- **Inno Setup 6** for the installer.

Build the IDE:

```powershell
.\tools\port\Build-IdeBCB6.ps1
```

This writes `work\p2\ide\RAD6Studio.exe` (the source program keeps D6 Studio's internal name, the
executable has RAD Studio's) with the run-time BPLs, design packages, Scintilla/Lexilla and
`borlndmm.dll` beside it.

Build the command-line build:

```powershell
.\tools\port\Build-CB6Build.ps1 -CompiledDir work\p1\build -ExtraDir work\p1\extra
```

This writes `work\cb6build\cb6build.exe` - it links the rebuilt packages and the units no package
holds, as the IDE does.

Build *Help | Create Bug Report*'s tool (`bugreport.exe`, which Setup installs into C++Builder 6's `Bin`):

```powershell
.\tools\port\Build-BugReport.ps1 -IdeDir work\p2\ide -CompiledDir work\p1\build -ExtraDir work\p1\extra
```

It links the same packages the IDE's build used, into `work\bugreport\bugreport.exe` (or `-OutDir`), which
`Make-InstallerBCB6.ps1` copies into the payload (`-BugReportExe` names another file).

Build the C++Builder 6 patch payload and the setup:

```powershell
.\tools\pkg\Build-PatchBCB6.ps1
.\tools\release\Make-InstallerBCB6.ps1 -Compile
```

`Build-PatchBCB6.ps1` writes `patch\Update4` (`Files\` and `manifest.txt`); it is generated, not
committed. `Make-InstallerBCB6.ps1` assembles `installer\payload-bcb6` (the IDE from `work\p2\ide`
and `cb6build.exe` from `work\cb6build`) and compiles `installer\RAD6Studio.iss`, producing
`dist\RADStudio-2.2.2.4-setup.exe`.

## This repository

- `source\` - the IDE sources (the shared D6 Studio code base, with RAD Studio's
  `{$IFDEF RAD6}` changes). `source\D6Studio.dpr` is the program; `source\ide`, `source\editor`,
  `source\designer`, `source\codeinsight` and `source\debugger` hold its parts. `source\runtime`
  holds the exception-report units, `source\testing` the DUnit test runner, `source\remote` the
  remote-debugger agent, and `source\help` the WinHelp sources.
- `tools\merge\` - merges the Delphi 6/Delphi 6 RTL and VCL sources used by the modernization.
- `tools\pkg\` - builds the modernized packages, units, headers, patch payload and the patch
  applier (`Apply-PatchBCB6.ps1`).
- `tools\port\` - builds the IDE with C++Builder 6 (`Build-IdeBCB6.ps1`), the command-line build
  (`Build-CB6Build.ps1`) and the RAD6 icon resource.
- `tools\release\` - assembles the RAD Studio setup (`Make-InstallerBCB6.ps1`); the Delphi 6
  setup scripts of D6 Studio are beside it.
- `installer\RAD6Studio.iss` - the RAD Studio Inno Setup script; `installer\README.md` has its
  build and test details.
- `patch\Update2\` - the Delphi 6 RTL/VCL patch of D6 Studio (legacy, kept for the shared build);
  `patch\Update4\` - the C++Builder 6 payload generated by `Build-PatchBCB6.ps1` (not committed).
- `components\W11\`, `demos\`, `scintilla\`, `screenshots\`, `tests\` - shared components, demos,
  the editor DLLs, the screenshots above and the test harnesses.
- `work\`, `installer\payload-bcb6\`, `dist\` - build outputs, not committed.

## Documents

| Document | For |
|---|---|
| [installer/README.md](installer/README.md) | RAD Studio's Setup: building it, `/BcbRoot=`/`/SystemFolder=` tests, install and uninstall |
| [RELEASE-NOTES-RAD6.md](RELEASE-NOTES-RAD6.md) | What changed in each RAD Studio version |
| [source/CB6BUILD.md](source/CB6BUILD.md) | cb6build, the command-line build for build servers: its options, C++Builder 6 projects, tests and reports, with pipeline examples |
| [source/FEATURES.md](source/FEATURES.md) | The shared IDE's features, area by area (D6 Studio origin) |
| [patch/MODERNIZATION.md](patch/MODERNIZATION.md) | The modernized RTL/VCL and what a developer should know |
| [LICENSE.txt](LICENSE.txt) | RAD Studio's MIT license (D6 Studio and RAD Studio's port) |
| [source/THIRD-PARTY-NOTICES.md](source/THIRD-PARTY-NOTICES.md) | The third-party components and the Delphi 6/C++Builder 6 terms |

D6 Studio's own documentation remains in [source/README.md](source/README.md) and
[RELEASE-NOTES.md](RELEASE-NOTES.md); it describes the Delphi 6 setup of the shared code base, not
the C++Builder 6 setup.

## License

RAD Studio's own work - the port, the IDE changes, the setup and the C++Builder 6 patch build - is
released under the MIT License: [LICENSE.txt](LICENSE.txt). Parts made by others keep their own
licenses, which [THIRD-PARTY-NOTICES.md](source/THIRD-PARTY-NOTICES.md) lists. Delphi 6 and
C++Builder 6 are not part of RAD Studio: it needs
your own licensed C++Builder 6 installation, and the setup patches that installation in place.
RAD Studio is not affiliated with, endorsed or sponsored by Borland or Embarcadero.

