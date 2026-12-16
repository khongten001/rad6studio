# D6 Studio in a nutshell

> **RAD Studio:** these are the shared IDE's features, from the D6 Studio code base. The
> C++Builder 6 port and its C++ specifics are described in the repository's `README.md`.

D6 Studio takes the place of Delphi 6's own IDE for Delphi 6 projects. It compiles with Delphi 6's
compiler, loads Delphi 6's design packages and experts, and keeps what your hands know: Delphi 6's
menus in their order, its default keys and its seven key mappings, its option pages and dialogs,
the Code Explorer and the Project Manager. This file lists, area by area, what D6 Studio's IDE adds
and what it does better.

What Setup changes in Delphi 6's folder, and what your programs get from the modernized RTL/VCL,
is in [README.md](README.md), beside this file (in Delphi 6's `Bin`); the
modernized RTL/VCL in full is in [MODERNIZATION.md](MODERNIZATION.md).

## The look

- **The look of the running Windows.** Every control is drawn with Windows' visual styles, list
  and tree views look like Explorer's, and borders are one flat line. Delphi 6's IDE shows the
  classic, unthemed controls.
- **Flat menus and a flat tool bar** in the style of Visual Studio: white, with an icon column and
  the shortcuts at the right - also those of keys the editor handles itself, such as Ctrl+Space
  for _Code Completion_.
- **The caption shows where you work.** The docked group that has the keyboard shows its caption
  in Windows' title-bar colour (the accent colour when Windows shows it on title bars); the others
  are grey.
- **Hints** are white and flat, and appear at once.
- **A UI font of your choice.** D6 Studio uses Windows' UI font, Segoe UI 9.
  _Tools ▸Environment Options ▸Preferences ▸User interface ▸Font_ (a name and a size) chooses another one
  (Tahoma 8 gives Delphi 6's proportions); it applies at the next start, and D6 Studio offers to
  restart at once.
- **Modern icons** - JetBrains' IntelliJ icons and drawings in their style - on every command and view, at 32 × 32 in _File ▸New ▸  Other_. Disabled images are faded, as Visual Studio fades them, not flat grey shapes.
- **No flicker**: views, tabs and lists never show a half-drawn state while they fill, resize or
  switch.
- **Lists** get a horizontal scroll bar as soon as a row is wider than the list, and roomier rows.

## The main window

- **One window.** The code editor and the form designer are pages of the main window, and every
  tool view docks in it: Object Inspector, Code Explorer, Object TreeView, Project Manager, File
  Explorer, Components, Messages, Search Results, To-Do List and the debugger views. In Delphi 6 the form,
  the code editor and the tool windows are windows of their own.
- **Docking areas** left of, right of and below the editor, and one across the whole bottom of the
  window. Views share an area in tabbed groups, or stand side by side in new columns.
- **Dock guides.** While you drag a view, guides like Visual Studio's show where it can dock: at
  the window's left, right and bottom edges, and in the middle of the group, floating window or
  editor under the pointer - as a tab, before or after a group, or beside the editor. Drop it on a
  guide to dock it there, with a translucent mark showing where it will land; drop it anywhere else
  and it floats. Esc cancels.
- **Docking inside the editor area.** The guides over the editor dock a view inside the editor
  area, under the file tabs, at the left, top, right or bottom of the page. The page keeps the rest;
  these areas have tabbed groups, splitters and auto hide like the others, and desktops keep them.
- **Desktops on the title bar.** A box left of the main window's minimize button shows the current desktop; a
  click lists the saved desktops to switch to, with _Desktops..._, _Save Desktop..._, _Delete..._, _Set Debug
  Desktop..._ and _Reset Layout_, which View ▸Desktops has too. It looks and works like the window's own minimize
  and maximize buttons: as tall as they are, the title bar showing through it, their hover and pressed shades.
- **Default Layout and Debug Layout desktops, ready-made**, as in RAD Studio. _Default Layout_ is the default layout;
  _Debug Layout_ is the debug desktop unless you chose another, so a debug run brings the Call Stack, Watches and
  Local Variables to the left, the Event Log, Breakpoints and Thread Status below the editor and Diagnostic Tools to a
  column at the right, and puts the design views and the Project Manager away until the debugger stops. Both are ordinary
  desktops you can change; _Reset Layout_ restores them.
- **The dock's commands in every view's menu** (right-click its caption or its tab): _Docking_ (_Dock Left_,
  _Dock Right_, _Dock Bottom_, _Dock Bottom (Full Width)_, _Dock in Editor Area_ - left, top, right or
  bottom -, _Floating_), _Tabs_ (top, bottom, left or right), _Auto Hide_ and _Close_.
- **Tool bars with or without captions.** Right-click a view's tool bar and choose _Show Captions_ to show
  each button's name beside its icon, or only the icons. Each view remembers its choice, and all package
  editors share one. Most views show the captions at first; the Components view shows only icons.
- **Auto hide.** The pin on a caption collapses its group into tabs along the window's edge. Click
  a tab, or rest the pointer on it, and the group slides out; it slides back when you leave it. Drag
  its inner edge to make it wider or taller. A failed compile slides Messages out, a debugger stop its view.
- **Floating groups.** Any group floats in a window of its own, which stays above the main window
  and has no task bar button. A double click on its caption docks it back where it was.
- **Tabs in any order.** Drag a group's tabs, or the file tabs, into the order you want.
- **File tabs** have a close box when the pointer is on them, a middle click closes them too, and in its place
  a modified file's tab shows a green dot, the others a light grey one. A file whose text is back to what was saved -
  by undo or by typing it back - is no longer modified. The project's desktop keeps their order, and Delphi 6 reopens the files in that order
  too. The tabs go into as many rows as they need with _Multi-line Tabs_ in their right-click menu.
- **A page's view tabs** (Code, Design, Diagram, Preview, History) at the left or the right end of the strip under
  the page: _Tabs at the Left_ / _Tabs at the Right_ in the strip's right-click menu.
- **The _Tabs_ menu** (Delphi 6's _Window_): _Next Tab_ (Ctrl+Tab) and _Previous Tab_ (Ctrl+Shift+Tab) go through
  the file tabs, then come the open files and the windows outside the main window - floating views and the
  components' design windows -, any of them brought to the front with a click.
- **Back where you left off.** D6 Studio opens the project that was open when it closed (or the
  files named on its command line), and no new Project1 is made. Its start-up screen shows what it
  is loading.
- **A Reopen list that stays clean.** _File ▸ Reopen_ takes an entry off the list when its file is gone or cannot
  be read, and _Clear Recent Items_ at its end empties it, after a question.
- **The window's place** is kept at every close and restored, on its monitor.
- **The Components view in place of the palette.** _View ▸Components_ lists the installed
  components of one palette page, or of all, as the Component Bar expert does. Its bold header shows the page
  (_All Components_, or the filter you type): click it for the list of pages, or step through them with the arrows
  beside it (Shift+Up / Shift+Down); the x beside them (or Esc) shows all components again. Type in the list to filter it over every page (`*` and `?` for a mask;
  Backspace takes a letter back, Esc clears it), or click a letter of the letter bar beside the list for the
  components that begin with it. Its tool bar (_Tool Bar_ in its menu shows it) sorts the list by name, last used, most used or palette order,
  filters by the names' start or anywhere in them (_Match Anywhere_), shows or hides the letter bar, shows your
  favourites and opens its options; its menu also resets the usage statistics. The status line below the
  list shows how many components it holds and their order. Enter or a
  double click puts the chosen component on the form - with Shift beside the one added before, in the same
  container, for several in a row; drag it to drop it where you want it; Ctrl+Enter shows its
  page. A click on the grey star at the end of a row - or _Add to Favourites_ in its menu - pins a component: its star
  lights up, and your favourites make the first category, _Favourites_ (the star on its tool bar shows it).
  _Classic Look_ in its menu, or _Tools ▸Environment Options ▸Components_, chooses Delphi 6's tiles or
  icons beside the names; the options page also sets
  the order and a shortcut key for the view.
- **IDE Insight** (_View ▸IDE Insight_, Ctrl+.): type part of a name and one list finds it among the menu
  commands (with their menu and shortcut; experts' commands too), the commands of the code editor's right-click menu
  and of the bar at the top of the code editor, the form designer and the _Diagram_ and _History_ tabs, the open,
  project and recent files, the pages of every Options dialog and each setting on them, the palette's components
  while you design a form, and your desktops. Enter or a click runs the command, opens the file, opens Options at
  that page (on the setting's control), puts the component on the form or loads the desktop;
  Esc or a click elsewhere closes it. What you chose before comes first, and an empty box lists it under
  _Recently Used_, each entry with its kind; Delete removes one, _Clear Recently Used_ all of them. Its window is as
  high as its list. While the status bar has nothing else to say, it reminds you of the key.
- **Filter the lists you choose from.** _View ▸ Units_ (Ctrl+F12), _View ▸ Forms_ (Shift+F12), _Remove From
  Project_, _Import Type Library_, _Import ActiveX Control_ and the other dialogs that list names have a filter box
  above the list: type part of a name (or a mask
  with `*` and `?`) and only the names that hold it remain, those that start with it first. The arrow keys move in
  the list while you type, and Enter opens the name chosen.
- **The status bar** also shows Error Insight's count of errors (click it for the list), the
  file's encoding and, when it is not 100 %, the zoom of what the page shows.
- **A tool bar on every page.** Above the code, the form, the diagram and a resource's editor, a bar
  holds what that view needs: the navigation boxes over Pascal code, the Diagram's buttons, a resource editor's
  commands - after the zoom bar, which comes first.
- **Zoom everywhere, one way.** The code editor, the form designer, the Diagram tab, the Markdown preview and the image, text and hex editors of resources zoom with the zoom bar - _Zoom Out_, _Zoom In_, _Reset Zoom_,
  and _Zoom to Fit_ for the form, the diagram and images -, with Ctrl+Num +, Ctrl+Num - and
  Ctrl+Num / and with the mouse wheel
  while you hold the zoom key: Ctrl by default, or Ctrl+Shift, or Alt, or none (_Tools ▸Environment
  Options ▸Preferences ▸Zoom key_). The wheel never zooms while a mouse button is down.
- **Search results** have a view of their own beside Messages, with the found text in Unicode. _Find in
  Files_ takes regular expressions too.
- **Replace in Files** (_Search ▸Replace in Files_, Shift+Ctrl+H): a text or a regular expression replaced in the
  project's files, the open files or a folder. The changes show first in the _Refactorings_ view, each with a check
  box to leave it out, and nothing changes before _Apply_; an open file's changes are undone in one step.

- **The Browser works without a compile.** _View ▸Browser_ reads the units as the editor has them,
  unsaved changes included; Delphi 6's needs a compiled project. It is brought up to date when you
D6 Studio takes the place of Delphi 6's own IDE for Delphi 6 projects. It compiles with Delphi 6's
compiler, loads Delphi 6's design packages and experts, and keeps what your hands know: Delphi 6's
menus in their order, its default keys and its seven key mappings, its option pages and dialogs,
the Code Explorer and the Project Manager. This file lists, area by area, what D6 Studio's IDE adds
and what it does better.

What Setup changes in Delphi 6's folder, and what your programs get from the modernized RTL/VCL,
is in [README.md](README.md), beside this file (in Delphi 6's `Bin`); the
modernized RTL/VCL in full is in [MODERNIZATION.md](MODERNIZATION.md).

## The look

- **The look of the running Windows.** Every control is drawn with Windows' visual styles, list
  and tree views look like Explorer's, and borders are one flat line. Delphi 6's IDE shows the
  classic, unthemed controls.
- **Flat menus and a flat tool bar** in the style of Visual Studio: white, with an icon column and
  the shortcuts at the right - also those of keys the editor handles itself, such as Ctrl+Space
  for _Code Completion_.
- **The caption shows where you work.** The docked group that has the keyboard shows its caption
  in Windows' title-bar colour (the accent colour when Windows shows it on title bars); the others
  are grey.
- **Hints** are white and flat, and appear at once.
- **A UI font of your choice.** D6 Studio uses Windows' UI font, Segoe UI 9.
  _Tools ▸Environment Options ▸Preferences ▸User interface ▸Font_ (a name and a size) chooses another one
  (Tahoma 8 gives Delphi 6's proportions); it applies at the next start, and D6 Studio offers to
  restart at once.
- **Modern icons** - JetBrains' IntelliJ icons and drawings in their style - on every command and view, at 32 × 32 in _File ▸New ▸  Other_. Disabled images are faded, as Visual Studio fades them, not flat grey shapes.
- **No flicker**: views, tabs and lists never show a half-drawn state while they fill, resize or
  switch.
- **Lists** get a horizontal scroll bar as soon as a row is wider than the list, and roomier rows.

## The main window

- **One window.** The code editor and the form designer are pages of the main window, and every
  tool view docks in it: Object Inspector, Code Explorer, Object TreeView, Project Manager, File
  Explorer, Components, Messages, Search Results, To-Do List and the debugger views. In Delphi 6 the form,
  the code editor and the tool windows are windows of their own.
- **Docking areas** left of, right of and below the editor, and one across the whole bottom of the
  window. Views share an area in tabbed groups, or stand side by side in new columns.
- **Dock guides.** While you drag a view, guides like Visual Studio's show where it can dock: at
  the window's left, right and bottom edges, and in the middle of the group, floating window or
  editor under the pointer - as a tab, before or after a group, or beside the editor. Drop it on a
  guide to dock it there, with a translucent mark showing where it will land; drop it anywhere else
  and it floats. Esc cancels.
- **Docking inside the editor area.** The guides over the editor dock a view inside the editor
  area, at the left, top, right or bottom of the file tabs and the page. The page keeps the rest;
  these areas have tabbed groups, splitters and auto hide like the others, and desktops keep them.
- **Desktops on the title bar.** A box left of the main window's minimize button shows the current desktop; a
  click lists the saved desktops to switch to, with _Desktops..._, _Save Desktop..._, _Delete..._, _Set Debug
  Desktop..._ and _Reset Layout_, which View ▸Desktops has too. It looks and works like the window's own minimize
  and maximize buttons: as tall as they are, the title bar showing through it, their hover and pressed shades.
  A button beside it, and _Save Current Desktop_ in its menu, save the layout on screen into the desktop shown.
- **Default Layout and Debug Layout desktops, ready-made**, as in RAD Studio. _Default Layout_ is the default layout;
  _Debug Layout_ is the debug desktop unless you chose another, so a debug run brings the Call Stack, Watches and
  Local Variables to the left, the Event Log, Breakpoints and Thread Status below the editor and Diagnostic Tools to a
  column at the right, and puts the design views and the Project Manager away until the debugger stops. Both are ordinary
  desktops you can change; _Reset Layout_ restores them.
- **The dock's commands in every view's menu** (right-click its caption or its tab): _Docking_ (_Dock Left_,
  _Dock Right_, _Dock Bottom_, _Dock Bottom (Full Width)_, _Dock in Editor Area_ - left, top, right or
  bottom -, _Floating_), _Tabs_ (top, bottom, left or right), _Auto Hide_ and _Close_.
- **Tool bars with or without captions.** Right-click a view's tool bar and choose _Show Captions_ to show
  each button's name beside its icon, or only the icons. Each view remembers its choice, and all package
  editors share one. Most views show the captions at first; the Components view shows only icons.
- **Auto hide.** The pin on a caption collapses its group into tabs along the window's edge. Click
  a tab, or rest the pointer on it, and the group slides out; it slides back when you leave it. Drag
  its inner edge to make it wider or taller. A failed compile slides Messages out, a debugger stop its view.
- **Floating groups.** Any group floats in a window of its own, which stays above the main window
  and has no task bar button. Its caption has a _Maximize_ button - the window then fills its monitor
  and the button becomes _Restore_ - and a _Dock_ button, which docks it back where it was, as a double
  click on the caption does. A desktop keeps a maximized window maximized.
- **Tabs in any order.** Drag a group's tabs, or the file tabs, into the order you want.
- **File tabs** have a close box when the pointer is on them, a middle click closes them too, and in its place
  a modified file's tab shows a green dot, the others a light grey one. A file whose text is back to what was saved -
  by undo or by typing it back - is no longer modified. The project's desktop keeps their order, and Delphi 6 reopens the files in that order
  too. The tabs go into as many rows as they need with _Multi-line Tabs_ in their right-click menu.
- **A page's view tabs** (Code, Design, Diagram, Preview, History) at the left or the right end of the strip under
  the page: _Tabs at the Left_ / _Tabs at the Right_ in the strip's right-click menu.
- **The _Tabs_ menu** (Delphi 6's _Window_): _Next Tab_ (Ctrl+Tab) and _Previous Tab_ (Ctrl+Shift+Tab) go through
  the file tabs, then come the open files and the windows outside the main window - floating views and the
  components' design windows -, any of them brought to the front with a click.
- **Back where you left off.** D6 Studio opens the project that was open when it closed (or the
  files named on its command line), and no new Project1 is made. Its start-up screen shows what it
  is loading.
- **The window's place** is kept at every close and restored, on its monitor.
- **The Components view in place of the palette.** _View ▸Components_ lists the installed
  components of one palette page, or of all, as the Component Bar expert does. Its bold header shows the page
  (_All Components_, or the filter you type): click it for the list of pages, or step through them with the arrows
  beside it (Shift+Up / Shift+Down); the x beside them (or Esc) shows all components again. Type in the list to filter it over every page (`*` and `?` for a mask;
  Backspace takes a letter back, Esc clears it), or click a letter of the letter bar beside the list for the
  components that begin with it. Its tool bar (_Tool Bar_ in its menu shows it) sorts the list by name, last used, most used or palette order,
  filters by the names' start or anywhere in them (_Match Anywhere_), shows or hides the letter bar, shows your
  favourites and opens its options; its menu also resets the usage statistics. The status line below the
  list shows how many components it holds and their order. Enter or a
  double click puts the chosen component on the form - with Shift beside the one added before, in the same
  container, for several in a row; drag it to drop it where you want it; Ctrl+Enter shows its
  page. A click on the grey star at the end of a row - or _Add to Favourites_ in its menu - pins a component: its star
  lights up, and your favourites make the first category, _Favourites_ (the star on its tool bar shows it).
  _Classic Look_ in its menu, or _Tools ▸Environment Options ▸Components_, chooses Delphi 6's tiles or
  icons beside the names; the options page also sets
  the order and a shortcut key for the view.
- **IDE Insight** (_View ▸IDE Insight_, Ctrl+.): type part of a name and one list finds it among the menu
  commands (with their menu and shortcut; experts' commands too), the commands of the code editor's right-click menu
  and of the bar at the top of the code editor, the form designer and the _Diagram_ and _History_ tabs, the open,
  project and recent files, the pages of every Options dialog and each setting on them, the palette's components
  while you design a form, and your desktops. Enter or a click runs the command, opens the file, opens Options at
  that page (on the setting's control), puts the component on the form or loads the desktop;
  Esc or a click elsewhere closes it. What you chose before comes first, and an empty box lists it under
  _Recently Used_, each entry with its kind; Delete removes one, _Clear Recently Used_ all of them. Its window is as
  high as its list. While the status bar has nothing else to say, it reminds you of the key.
- **Filter the lists you choose from.** _View ▸ Units_ (Ctrl+F12), _View ▸ Forms_ (Shift+F12), _Remove From
  Project_, _Import Type Library_, _Import ActiveX Control_ and the other dialogs that list names have a filter box
  above the list: type part of a name (or a mask
  with `*` and `?`) and only the names that hold it remain, those that start with it first. The arrow keys move in
  the list while you type, and Enter opens the name chosen.
- **The status bar** also shows Error Insight's count of errors (click it for the list), the
  file's encoding and, when it is not 100 %, the zoom of what the page shows.
- **A tool bar on every page.** Above the code, the form, the diagram and a resource's editor, a bar
  holds what that view needs: the navigation boxes over Pascal code, the Diagram's buttons, a resource editor's
  commands - after the zoom bar, which comes first.
- **Zoom everywhere, one way.** The code editor, the form designer, the Diagram tab, the Markdown preview and the image, text and hex editors of resources zoom with the zoom bar - _Zoom Out_, _Zoom In_, _Reset Zoom_,
  and _Zoom to Fit_ for the form, the diagram and images -, with Ctrl+Num +, Ctrl+Num - and
  Ctrl+Num / and with the mouse wheel
  while you hold the zoom key: Ctrl by default, or Ctrl+Shift, or Alt, or none (_Tools ▸Environment
  Options ▸Preferences ▸Zoom key_). The wheel never zooms while a mouse button is down.
- **Search results** have a view of their own beside Messages, with the found text in Unicode. _Find in
  Files_ takes regular expressions too.
- **Replace in Files** (_Search ▸Replace in Files_, Shift+Ctrl+H): a text or a regular expression replaced in the
  project's files, the open files or a folder. The changes show first in the _Refactorings_ view, each with a check
  box to leave it out, and nothing changes before _Apply_; an open file's changes are undone in one step.
- **Find in Forms** (_Search ▸ Find in Forms_): the components of the forms, found by their class - with _Descendants_,
  the classes derived from it too -, their name and their properties: a property's value as text, as the whole value
  or as a regular expression, in the active project's forms, the project group's, the open forms or a folder's. The
  results are listed in Search Results; a double click opens the form with the component selected.
- **Replace in Forms** (_Search ▸ Replace in Forms_) changes what it finds: a property's value set - checked against
  the component's properties, a string written as Delphi writes it -, a property removed, the components' class
  replaced - the unit's field and uses clause follow, and what the new class does not have is left out of the form -,
  or the components renamed by a pattern (`Edit*` to `ed*`), with the code and the forms that name them. The changes
  show first in the _Refactorings_ view, and nothing changes before _Apply_. Delphi 6 has neither.
- **Structural Search** (_Search ▸ Structural Search_): code found by its structure, not its text. A pattern is Pascal
  with placeholders - `$X$` an expression, `$X:ident$` a name, `$X:stmt$` a statement, `$X:stmts$` statements - and
  matches whatever the code's spacing, line breaks, comments and case; a placeholder used twice stands for the same
  code. _Search ▸ Structural Replace_ replaces what matches, each placeholder taking the code it matched -
  `$X$.Free; $X$ := nil;` becomes `FreeAndNil($X$);` -, previewed in the _Refactorings_ view. Patterns are saved by
  name, exported and imported as `.d6patterns` files; a few come with D6 Studio.
- **The Browser works without a compile.** _View ▸Browser_ reads the units as the editor has them,
  unsaved changes included; Delphi 6's needs a compiled project. It is brought up to date when you
  save a unit of the project, as well as after a compile. It docks like every view.
- **Resources in the IDE.** _View ▸Resources_ lists the active project's `.res`: bitmaps, icons,
  cursors, string tables, version information, the manifest. You can add new ones (icons and
  cursors in sizes up to 256 px) and import and export files. A resource opens as a page of its
  own, in an image editor with Visual Studio's tools and keys, a string table, a text editor or a
  hex editor; Save writes it into the `.res`, and a compile takes unsaved changes as they are. The
  image, text and hex editors zoom. Delphi 6 has only its separate Image Editor.

## Dialogs and options

- **Options in one dialog.** _Tools ▸Environment Options_, _Editor Options_, _Debugger Options_
  and _Formatter Options_ open one dialog with Delphi 6's pages in a tree, and OK applies them
  all; _Project ▸Options_ has the same form. The pages are larger, and their lists use the full
  height.
- **Dialogs open centred on the main window**, whatever window opened them, and kept inside one monitor's work
  area, also on monitors left of or above the primary one.
- **A clean dialog layout.** Dialogs have a white body and their command buttons in a gray band at
  the foot, below a thin line, all buttons of one size.
- **Open and Save dialogs** take file names with characters the system code page lacks.
- **Boxes of file and folder names** - in Tool Properties, Run Parameters, Install Component, New
  Component, Import Type Library, the directories of Project and Environment Options - complete the
  name as you type and take a file or folder dragged onto them from Explorer.
- **The search path editor** (the _..._ of a search path) has _Edit as text_, one folder per line,
  takes folders dragged onto it from Explorer, and makes the selected folder relative (to
  `$(DELPHI)` or the project's folder) or absolute.
- **Install Packages** has _Show in Folder_: Explorer opens with the package selected.
- **Tools ▸Configure Tools** exports the tools to a file and imports them from one, adding those
  the list does not have.
- **Auto close on successful compile** (_Tools ▸Environment Options ▸Preferences_, under _Show
  compiler progress_) closes the Compiling dialog after a compile without errors. _Compile All Projects_, _Build All
  Projects_ and _Build All Configurations_, when they compile more than one project or configuration, always close it
  after each compile without errors and say in a message box when all of them succeeded.

## The code editor

- **Files in any encoding.** Each file keeps its encoding: UTF-8, UTF-16, the system code page or
  another code page - a Greek file on a Western Windows shows its own characters and is saved byte
  for byte. The status bar shows the encoding; _File ▸Reopen with Encoding_ reads the file in
  another one, _File ▸Convert to Encoding_ saves it in another one. Find and Find in Files work in
  every encoding. Delphi 6's editor knows the system code page only.
- **Colour themes** (_Tools ▸Editor Options ▸Color_): Light (the default), Dark, Classic (Delphi$16's colours) and themes of your own, made from any of them and imported or exported as
  `*.d6theme` files. A theme colours the text, the gutter and margins, the highlights, the
  debugger's lines and the completion list, shown at once in a live sample. An element left at
  _Default_ follows the theme, so a new background is one change.
- **Names coloured by kind**: types, routines, properties, fields, variables, local variables,
  parameters, constants and units each have a colour of their own in Light and Dark, and can be
  bold, italic or underlined. An opened unit is coloured whole, the lines in view first and the rest in small steps
  while you work; after an edit, the lines in view and those you scroll to. Classic colours them all as identifiers,
  as Delphi 6 does.
- **Flow control and your own identifiers stand out**: `Exit`, `Break`, `Continue`, `Halt`, `Abort`, `raise` and
  `goto` in a colour of their own, and the identifiers you list (_Editor Options ▸Highlighting ▸Custom identifiers_)
  in another - elements of the colour themes like the rest.
- **The navigation bar** over the code: a _Class_ box and a _Methods/functions_ box that follow the
  caret and jump to what you choose (_Editor Options ▸Display ▸Navigation bar_).
- **Code folding** as in RAD Studio: the unit's `interface`, `implementation`, `initialization` and
  `finalization` sections, each routine from its heading (its `var` section and nested routines
  inside), types, `uses` clauses, statement blocks, `{$REGION}`s, `{$IFDEF}` blocks and comments. A
  folded block ends in a `...` box; rest the pointer on it to see the hidden code in a tip (_Editor
  Options ▸Display ▸Fold preview_). _Edit ▸  Folding_ and RAD Studio's Shift+Ctrl+K keys fold all, the methods, the classes, the sections, the
  nested routines or the regions, and turn folding on or off. **Line numbers** and **change bars** (unsaved and saved
  changes) in the gutter; the line numbers of line 1, every 5th line and the caret's line, with dots between, or of
  every line (_Editor Options ▸Display ▸Line numbers_).
- **Highlighting** (_Editor Options ▸Highlighting_): the bracket at the caret and its partner (a
  bracket without one in red); the words of the block at the caret (`begin` ... `end`, `try` ...
  `finally` ... `end`); every place of the name at the caret - code insight tells same-named
  symbols apart -; every match of the last search; the current line; indentation guides that follow
  Pascal's blocks, from each `begin`, `try`, `case` or class to its `end`, the one of the block at the
  caret highlighted; and rainbow brackets if you want them.
- **Markers on the scroll bar** for changed lines, search matches, the places of the name at the
  caret, breakpoints, bookmarks, the execution point and errors.
- **A minimap** beside the scroll bar: the file in miniature in its colours (the large minimap draws
  its characters from the editor's font), the lines in view in a
  box, the caret's line, the selection and search matches; the lines with errors or warnings are marked
  in their colour, even where the entire file is squeezed into it. The box moves like a scroll bar's
  thumb - the minimap's height stands for the whole file -, a click beside it jumps there, and the pointer over it shows the code around that line in a tip (_Editor Options ▸
  Display ▸ Scroll bars ▸ Minimap_: _Enabled + preview_, _Enabled_ without the tip, or _Disabled_). It
  can scroll with the view (the default) or show the entire file, squeezed to its height (_Layout_
  beside _Minimap_), and be drawn twice as large for big screens (_Large minimap_). A drop-down button
  at the right end of the code editor's bar has all four switches: show or hide it, its preview, the
  entire file and the large size.
- **Sticky scroll**: while you scroll through a routine, the first lines of the section, class, routine
  and blocks (`begin`, `try`, `case`, `for ... do` ...) around the code in view stay at the top of the
  editor, in its colours, with their line numbers; a click on one goes there. Other languages keep their
  folds' first lines (XML elements, C blocks). _Editor Options ▸Display ▸Sticky scroll_ (on) with _Max
  lines_ (5).
- **Typing aids** (_Editor Options ▸Typing_): brackets and quotes close themselves; Enter after
  `begin`, `try`, `repeat` or `case` adds the missing `end`, `finally` ... `end` or `until`; the
  next line is indented after `then`, `do`, `else` and section words, and `end` or `until` goes
  back to its block's indentation.
- **Multiple carets**: _Select Next Occurrence_ (Shift+Alt+.), _Select All Occurrences_
  (Shift+Alt+;), _Add Caret Above_ / _Below_ (Ctrl+Alt+Up / Down) (_Edit ▸Selection_), and Ctrl+Alt+click.
- **Line and selection commands**: _Duplicate_ (Shift+Ctrl+D), _Move Up_ / _Move Down_
  (Shift+Ctrl+Alt+Up / Down) and _Join_ (Shift+Ctrl+J) lines; _Upper Case_, _Lower Case_, _Toggle Case_, _Sort
  Lines_ and _Surround With_ `begin ... end`, `try ... finally`, `try ... except` (_Edit ▸Line_, with _Indent_ /
  _Unindent Block_); _Toggle Comment_ (Ctrl+/) in every language that has comments; _Expand_ / _Shrink
  Selection_ (Shift+Alt+= / Shift+Alt+-) by the code's structure (_Edit ▸Selection_).
- **A macro recorder** (_Edit ▸Macros_, and the _Macros_ drop-down on the code view's tool bar): record keys
  (Shift+Ctrl+R, again to stop), play them (Shift+Ctrl+P) or play them repeatedly - so many times, or until the end
  of the file -, undone in one step. Every recording is kept in the _Macro Library_ (_View ▸ Code Windows ▸ Macro Library_), also
  after a restart: choose the macro that Shift+Ctrl+P plays, rename, delete and reorder them, export them to a
  `.d7macros` file and import them from one. Delphi 6 has one unnamed macro, lost when it closes, and no menu for it.
- **A Bookmarks view** (_View ▸ Code Windows ▸ Bookmarks_): the bookmarks 0 - 9 of every open file in one list, with the text of
  their lines and names you give them (F2); a double click goes to one. Its buttons set a bookmark on the caret's line
  (the first free number), go to the previous or next bookmark across the open files, rename and delete them.
  Delphi 6 shows bookmarks only in the gutter.
- **A button by the selection** opens a menu of what applies to it: cut, copy, comment, indent, duplicate, move,
  case, sort, surround, format (_Editor Options ▸Display ▸Selection button_).
- **Word wrap** (_Editor Options ▸Display ▸Word wrap_) and **zoom** (the zoom bar, its shortcuts,
  the wheel with the zoom key): one zoom for every file, kept.
- **Back and Forward remember every jump**: also a switch to another file, and a line reached from
  Messages, Search Results, the To-Do List, the Code Explorer or _Go to Line Number_; going back
  reopens a file that was closed. Delphi 6 records only Ctrl+click and Find Declaration.
- **Other languages**: C/C++, C#, IDL, SQL, resource scripts, XML, HTML, INI-style files, batch
  files, make files and Markdown are coloured in the theme's colours, and all but the last three can be folded.
- **A class diagram.** The _Diagram_ tab of every unit, program and package draws its classes,
  interfaces and records as UML boxes with their fields, methods and properties, and lines to their
  ancestors and interfaces. Open and close the boxes, zoom (also to fit the whole diagram; the mouse
  pointer zooms with it), double-click to go to the code. (Delphi 6's Diagram page shows a module's components instead.)
- **A unit dependency graph.** The Diagram tab's _Units_ mode, and _Project ▸ Unit Dependencies_ for the active
  project, draws which units use which: a line from each unit to the units it uses (dashed through its
  implementation's uses clause), the units of a circular reference and their lines in red, Delphi's units as grey
  boxes (_Delphi's Units_ hides them). On a unit it shows the units it uses and those that use it. _Why Does A Use
  B?_ lists every place where A names something of B, or the chain of units between them, in Search Results.
- **The history of every file.** The _History_ tab keeps the versions of each
  file: every save, your unsaved text every five minutes, the text you let go when you close a file
  without saving or reload it, a change another program made, and Format Project's rewrite. On the
  left they are listed by day, each with its time, the lines it added and removed and the routines it
  changed; on the right the version you choose is compared with the text as it is now - or with the
  version before it, or with another version you choose with Ctrl -, in the editor's colours, inline
  or side by side, the changed words marked and the unchanged lines folded away. _Restore Version_
  puts a version back (a unit together with its form), _Restore Change_ only the change at the caret;
  Undo takes either back. Filter the versions by a routine (also _History of Routine_ in the
  editor's menu) or by a text they contain, and label a version to keep it for good. The versions are
  kept in D6 Studio's own folder, not in your project's (_Editor Options ▸Display ▸Keep file
  history_, 50 versions per file). Delphi 6 keeps one backup (`Unit1.~pas`) beside the file.
- **A Markdown preview.** The _Preview_ tab of a Markdown file (`.md`, `.markdown`) shows it rendered as it is in
  the editor, unsaved changes included: headings, emphasis, lists and task lists, quotes, tables, rules, pictures
  beside the file, and code blocks coloured as the code editor colours them in its theme (GitHub's Markdown: tables,
  task lists, strikethrough and bare web addresses too). A link to a heading of the file scrolls there, one to
  another Markdown file opens that file's preview, one to another file opens it in the IDE, a web address opens in
  your browser; the link's target shows when the pointer rests on it. Select text with the mouse (a double click: a
  word) and copy it; choose its font and size in _Editor Options ▸Display_ and zoom it like the other views; F12 switches between the code and the preview. Its right-click
  menu opens a link or copies its address, and _Show Code_ takes you to the line of the Markdown you clicked.

## Code insight

- **Error Insight** (_Tools ▸Editor Options ▸Code Insight ▸Error Insight_, on by default): a
  second after you stop typing, the errors of the unit shown get a wavy underline, in Delphi 6's
  compiler's words - syntax errors, undeclared identifiers and members, routines declared without
  an implementation, and headings that differ from their declaration. Point at one for its message.
  They are marked on the scroll bar, counted in the status bar and listed in the _Error List_
  (_View ▸ Output Windows ▸ Error List_), where a double click goes to one. Error Insight reports only what it is
  sure of: the compiler stays the judge.
- **Quick fixes** (_Edit ▸Quick Fix_, Alt+Enter, the light bulb in the gutter of an error's line, or the
  _Quick Fix_ submenu of the code editor's and the Error List's right-click menus): what can be done about the error, made at once and undone in one
  step. An undeclared name: the declared name spelled almost the same, the unit that declares it into
  the uses clause, a local variable or a field of the class. A method or routine without a body: its
  body; a method implemented but not declared: its declaration. A heading that differs from its
  declaration: the declaration's. A missing `;`, `then`, `do`, `of`, `)`, `end` inserted, `=` and `:=`
  exchanged, a `;` before `else` removed. Unused code: removed.
- **Unused code faded** (_Tools ▸Editor Options ▸Code Insight ▸Fade unused code_, on by default): in a unit
  without errors, what nothing uses is drawn faded - units of the uses clauses that nothing needs (not Delphi's own: its RTL, VCL and packages), local
  variables never used or only assigned, private fields, methods and properties, and routines of the
  implementation that nothing calls. Point at it for the reason, in the compiler's words where it has them; the
  _Error List_ lists them as hints, which are not counted as errors. A quick fix removes one, or every unused
  unit at once. Only code that is certainly unused is faded. Its colour is the theme's _Unused code_.
- **Code inspections** (_Tools ▸Editor Options ▸Inspections_, on by default): code that compiles but is likely wrong
  or unclear gets an amber wavy line, its message under the pointer and a _[Warning]_ row in the _Error List_ (not
  counted as an error) - an object freed outside try ... finally, `raise` of a typecast instead of a new exception,
  `Format` arguments that do not match the format, an empty except block, a function that never sets its Result, an
  override of a constructor, destructor or `Loaded` without `inherited`, `Destroy` called instead of `Free`, `Exit` in
  a finally block, a Boolean compared with True or False, a name assigned to itself, an empty statement after
  `then`, `do` or `else`, and `with` statements. Each can be turned off on the page. Where there is one, a quick fix
  makes it right: the object freed in try ... finally, `.Create`, `Free`, the Boolean itself, the statement removed,
  the with statement taken away. The colour is the theme's _Warnings_.
  Your own saved patterns of _Structural Search_ become inspections too on the _Your Inspections_ tab of _Editor
  Options ▸ Inspections_: a warning at each match, the pattern's replacement its quick fix. In a Win64 project the
  _Win64_ tab's checks warn of code that compiles for 64 bits but runs wrong there: pointers cut to 32-bit integers,
  `SetWindowLong` with a pointer, assembler, a string's `Length` taken as bytes, `Extended` in records, and the
  modernized VCL's routines RAD Studio does not have. In an Android project the _Android_ tab's checks warn, as you
  type, of what the Android compiler refuses - `asm` and `exports` -, in the words
  its build would use.
- **Spelling** (_Tools ▸ Editor Options ▸ Spelling_, on by default): the comments and string literals of every language,
  the text of Markdown and plain text files and, in the Object Inspector, captions, hints and texts are checked with
  Windows' spell checker - the lines in view first, the rest of the file in small steps while you work. A misspelled
  word has a blue wavy line (the theme's _Spelling_ colour), a marker on the scroll bar and a _[Spelling]_ row in the
  _Error List_; Alt+Enter offers Windows' suggestions, _Add to dictionary_ (your dictionary, on the same page) and
  _Ignore_, and removes a word written twice. Names the code uses, CamelCase, capitals, paths, addresses and format
  specifiers are left alone. Check several languages at once (by default Windows' own and English): a word counts as
  misspelled only when every one of them lacks it. _Project ▸ Check Spelling_ lists the whole project's misspelled
  words, forms included, in Search Results. Delphi 6 has no spell checker.
- **Code Lens** (_Tools ▸ Editor Options ▸ Code Insight ▸ Show references (Code Lens)_, on by default): how many places
  of the project name each declaration of a unit - "3 references" on a line above each routine's and method's
  implementation and above each class, record and interface, and at the end of the line of each other type, field,
  property, constant and variable (_Code Lens position_: all above, or all at the line's end, instead). The
  count takes the unit and the project's units that use it; it follows your edits after a pause. Click it for the
  list of the places, each as _File(line): text_, and choose one to go there. Its colour is the theme's _Code lens_.
  A routine's list begins with _Call Hierarchy_.
- **Call Hierarchy** (_Search ▸Call Hierarchy_, Shift+Ctrl+Alt+H, or the code editor's right-click menu): the
  routine at the caret in a view of its own, as a tree - the routines that call it, the routines that call those,
  and so on (_Callers_), or the routines it calls and the routines they call (_Callees_), one button to switch. Each
  level is looked for when you open it, in the project group's units. A virtual method's callers include the calls
  through its ancestor's declaration or an override, marked _(through ...)_. Beside the tree, the chosen routine's
  calls, each as _(line) text_; a double click goes to the routine or the call.
- **Type Hierarchy** (_Search ▸Type Hierarchy_, Ctrl+H, or the code editor's right-click menu): the class or interface
  at the caret in a view of its own, in three modes - _Class Hierarchy_ (its ancestors from `TObject` down to it, the
  classes derived from it below), _Supertypes_ (its ancestor and the interfaces it implements, and theirs) and
  _Subtypes_ (the classes derived from it; of an interface, also the classes that implement it) -, in the project
  group's units and Delphi's own. Beside the tree, the chosen type's members, each method marked where it overrides an
  ancestor's or is overridden; a double click goes there.
- **Override markers**: a method that overrides an ancestor's, or that a descendant overrides, has an icon in the
  gutter at its declaration and at its implementation. Rest the pointer on it to see which methods; click it for a menu
  that goes to each of them or opens the Type Hierarchy (_Tools ▸Editor Options ▸Code Insight ▸Show override
  markers in the gutter_, on by default).
- **Go to Symbol** (_Search ▸Go to Symbol_, Ctrl+T): type part of a name and go to the declaration of any type,
  routine, method, field, property, constant or variable of the project group, the packages beside it and the open
  files. It matches the way names are written - `TMF` or `TMaFo` find `TMainForm`, `MF` finds `MainForm` - and puts
  the best matches first, those in the case you typed before the others. Each row has the kind's icon, the class a
  member belongs to, and the file and line; an empty box lists the symbols you went to before. In the _Default_ key
  mapping Ctrl+Del deletes the word at the right, Delphi 6's Ctrl+T.
- **Peek Definition** (_Search ▸Peek Definition_, Alt+F12, or the code editor's right-click menu): the declaration of
  the name at the caret in a window laid into the code under its line - the lines below move down, the window
  scrolls with them, and the declaration is edited there as in its own file. A file that is not open is opened in
  the background and closed again unless you changed it. Esc or the window's close box closes it; its file name
  opens the file at that place; Alt+F12 inside it peeks again. On a form, Alt+F12 stays _View as Text_ / _View as
  Form_.
- **Parameter names** (_Tools ▸Editor Options ▸Code Insight ▸Show parameter names_, off by default): before each
  argument of a call the name of the parameter it is given, inside the line: `Copy(S, Index: 1, Count: 5)`. An
  argument that already says the name - `Count`, `FCount` or `ACount` for `Count` - gets none; of overloads, the one
  the number of arguments fits.
- **Completion while you type.** With _Code completion_ on, the list also opens two characters
  into a name, after the _Delay_, and it changes nothing you type unless you press Enter or Tab.
  Delphi 6 opens it by itself only after a dot.
- **Completion adds the uses** (_Tools ▸Editor Options ▸Code Insight ▸Complete names from all units_, on by
  default): once two characters of a name are typed, the list also offers the types, routines and constants of the
  units the file does not use - the project's, Delphi's own and those on the library path; CLX's only in a CLX
  project -, each with its unit at the row's right. Choosing one adds its unit to the uses clause of the part you are in. The units are read in the
  background when a project opens.
- **Tips that look like code.** The tip of a name shows its declaration coloured as code, with its
  unit and line; the parameter hint marks the current parameter in bold, on a highlighted background when
  the routine has more than one.
- **Comments as documentation.** The tip of a name, a tip beside the completion list's chosen item and
  the parameter hint show the comment that describes the declaration: the comment just above it (Delphi$16's own units included), one after it on its line, or a `///` XML doc comment - its summary, the
  result, and the parameters, the parameter hint the current one's (_Editor Options ▸ Code Insight ▸
  Show comments in tips_). The tip shows the comment's paragraphs wrapped to the declaration's width,
  its lists with bullets, and its tables as they are, in the code editor's font.
- **Value tips as trees.** While the program is stopped, the tip shows the value of the whole
  expression under the pointer, with records, arrays and objects to open in place. Delphi 6 shows
  one line.

## Refactoring

_Edit ▸Refactor_, the _Refactor_ button on the code editor's bar, and _Refactoring_ in the code editor's menu. Each
refactoring shows its changes first
in the _Refactorings_ view - every file and line it changes, each with a check box to leave it out, and the file before
and after compared as in the History tab, inline or side by side - and makes them when you
click _Apply_; an open file's changes are undone in one step, a closed file keeps its text before in its History.
Delphi 6 has none of them.

- **Rename** (F2): a variable, constant, type, routine, method, field, property or parameter, everywhere the project
  group uses it - code insight tells same-named symbols apart. A routine's overloads, a method's overrides and a
  parameter's other heading come along; a component, an event handler or a form's class is renamed in the form files
  too, and the open form designer follows.
- **Declare Variable** (Shift+Ctrl+V) and **Declare Field**: a name that is not declared yet becomes a local variable
  or a field of the class, its type guessed from how it is used.
- **Find Unit** (Shift+Ctrl+A): the units that declare the name at the caret; the one you choose goes into the uses
  clause.
- **Extract Method** (Shift+Ctrl+M): the selected statements become a method (or routine) of their own; the
  variables they need become its parameters, a value they produce its result, and the statements a call.
- **Introduce Variable** and **Inline Variable**: an expression kept in a new local variable, or a variable assigned
  once replaced by its value.
- **Change Parameters** (Shift+Ctrl+X): add, remove, reorder, rename and retype a routine's parameters; its
  declarations and every call change with them.
- **Extract Resource String** (Shift+Ctrl+L): the string at the caret becomes a resource string of the unit.
- **Extract Constant**: the number or string at the caret, or a selected constant expression, becomes a named
  constant of the routine, the implementation or the interface - the same value elsewhere there too, if you like.
- **Convert to Format**: a string concatenation becomes a call of `Format`: `'Total: ' + IntToStr(N)` becomes
  `Format('Total: %d', [N])`.
- **Implement Methods**: the methods of a class's interfaces that it lacks, and overrides of its ancestors' virtual
  and abstract methods, chosen from a list; they are declared and implemented, an override calling the inherited
  method.
- **Encapsulate Field**: a field goes behind a property - the field private, the property reading and writing it or
  writing through a setter -, and the code outside the class uses the property. It refuses where a property cannot
  stand, such as a var argument.
- **Complete Case**: a case statement on an enumeration gets a branch for each value none of its branches has.
- **Remove With**: a with statement goes and what it gave is named through its expression; a call or a typecast is
  kept in a new variable first.
- **Clean Uses**: the units a unit does not need are removed from its uses clauses, and those only its
  implementation needs move there - except a unit whose start-up code a program of the group would lose. Delphi 6's
  own units are left as they are.
- **Safe Delete**: a declaration nothing in the project uses is deleted with its implementation; otherwise it tells
  you where it is still used.
- **Const Parameters**: the string, record, array, Variant and interface parameters a routine never changes become
  `const`, in every heading of the routine.
- **Rename Unit**: a unit, everywhere it is named - uses clauses, the project's entry and path -, and its file and
  its form's file.
- **Move to Unit**: a type, routine, constant or variable goes into another unit of the project, and the uses
  clauses follow. What only it used of the unit's implementation goes with it; what other code there uses too, or a
  private member it reaches, stops the move with the reason.
- **Pull Members Up** and **Push Members Down**: members of a class move into its ancestor, or into each of its
  descendants, declared and implemented there.
- **Sync Edit**: the names that occur more than once in the selected text are linked - typing over one changes them
  all; Tab goes to the next name, Esc ends it.

## Code metrics

- **Project ▸Metrics** measures the active project's code as RAD Studio's QA Metrics do; Delphi 6 has nothing of
  the kind. Each routine, class and unit and the project get their size (lines, code lines, comment ratio,
  parameters, local declarations, fields, methods, properties), complexity (cyclomatic complexity, nesting depth,
  weighted methods per class), inheritance (depth, child classes), coupling and cohesion (coupling between objects,
  response for a class, lack of cohesion of methods, units used and used by), Halstead's measures and a
  maintainability index. A class or unit shows the sum, average, maximum or minimum of the values below it, as you
  choose for each metric.
- The **Metrics** view (_View ▸ Code Windows ▸ Metrics_) lists them as a tree with a column per metric: a value over its upper
  limit is red, under its lower one blue, and the row's name bold. Click a column's header to sort by it; _Outside_
  shows only what breaks a limit; a double click opens the code. The pointer on a header tells what the column
  counts. _Unit_ measures only the unit shown, _Export_ writes the results as an HTML or CSV file.
- **Environment Options ▸Metrics**: which metrics are computed, each one's limits and aggregation.

## The formatter

- **Format Source** (_Edit ▸Format Source_, Ctrl+D) formats the selected lines or the whole
  Pascal file, or a form's text, as one undo step. _Project ▸Format Project Sources_ formats the
  project's files, and an option formats each Pascal file when it is saved. Delphi 6 has no
  formatter.
- **RAD Studio's options and presets.** _Tools ▸Formatter Options_ has the options of RAD Studio's
  Delphi formatter under their names, with a live preview, built-in presets (RAD Studio, Borland
  Style Guide, JEDI Code Format, DelForExp ...) and presets of your own; it imports and exports RAD
  Studio's `Formatter.config`.
- **It never breaks your code**: when a result would not keep every token, nothing changes and a
  message names the line. Breakpoints and bookmarks stay on their lines.

## The form designer

- **Forms are designed in the main window**, each in the frame it will have at run time: the frame
  follows _BorderStyle_ and _BorderIcons_ (a dialog has a dialog frame with its narrower close
  button, a tool window a small close button, _biHelp_ a ? button) and the program's header: without
  _Modern program header_, or for Windows XP, a form with a fixed border has the thinner frame and
  lower title bar Windows gives such a program. The controls show the look of the running Windows. A form without an _Icon_ of its
  own shows the program's icon (_Project | Options | Application | Icon_), as it will at run time. A form without a border, a data
  module or a frame has no title bar, only a thin border line that marks its edges. Delphi 6 shows
  every form with a sizeable frame and classic controls.
- **Controls move and resize live** under the mouse, not as outlines; a box marks a resized control's
  new bounds while you drag; Esc puts them back.
- **Zoom the form** from 5 % to 400 % in steps of 5 %, or to fit the whole form in view, and work
  on it as at 100 %: select, move, size and drop components. The form's sizes and positions stay as
  they are. Each form has its own zoom, kept with its scroll position when the form is closed and
  opened again, and in the project desktop for the next session. Zoomed in, the form stays sharp; over the form the mouse
  pointer is zoomed with it, in and out.
- **The designer's commands above the form**: _Undo_ and _Redo_ (on the code editor's bar too), _Scale..._, _Tab Order..._, _Creation Order..._, _Flip
  Children_, _Hide Non-Visual Components_ (the non-visual components' tiles off every form), _Lock Controls_, _Bring to Front_, _Send to Back_, _Align..._, _Size..._, _Align to Grid_ and
  the ten alignments - edges, centers, center in window, space equally - on the bar at the top of the
  design view, each enabled when it applies to the selection. Delphi 6 has the
  alignments in a separate floating Alignment Palette and the others in its menus only.
- **The palette bar above the form**: in the design view, under the designer's commands, the category's name that
  drops the list of the categories, as the Components view's header does - your favourites first, then the
  palette's pages - and the chosen category's components as buttons. Drag one onto the form, click it and then the
  form (Shift keeps it for several), or double-click it into the selected container; the arrows at its end and the
  wheel scroll it. The categories can be tabs above the buttons instead, in one row that scrolls
  (_Categories shown as_ on the same page). It shares the favourites and the usage of the Components view.
  Right-click it to add the
  component or make it a favourite, switch the category, hide the bar or open its options
  (_Tools ?Environment Options ?Designer ?Show palette bar_, on). Delphi 6's palette is a band of tabs above the
  whole window, whatever the page shows.
- **Snap lines** (_Tools ▸Environment Options ▸Designer ▸Snap lines_, on): an edge you drag
  snaps to the edges of the other controls, to the usual spacing beside them and to the margin of
  their container, and a line shows it. A control you move also snaps by its text: its caption's or
  text's baseline onto another control's - a label beside an edit, a check box, a button, a panel, a Material
  control or a Windows 11 component - and the
  start of its text onto where another control's text begins, shown by a dashed line (_Snap to
  captions and text_, on).
- **Undo and Redo** of every designer change (Ctrl+Z, Shift+Ctrl+Z), up to 100 steps: drops,
  moves and sizes, Object Inspector edits, deletions, pastes, alignments - with the code the
  designer wrote for them. Delphi 6 has only _Undelete_.
- **The form positioner** (_Environment Options ▸Designer ▸Show form positioner_): a button at
  the lower right of the design area shows your monitors in miniature and where the form will
  open. Drag the form there to place it; a double click on a monitor centres it there.
- **New controls paint their own background** (_Environment Options ▸ Designer ▸ New controls:
  ParentBackground off_, on): a panel, group box, radio group or any control with _ParentBackground_
  that you add to a form gets it set to False, so under themes its _Color_ shows instead of the
  parent's background. Delphi 6 leaves it on, and a panel's color then does not show.
- **Design windows follow their form.** The Action List editor, the Menu Designer and the other
  design windows of the packages hide while their form is not shown and come back with it.
- **Paste is all or nothing**: text that cannot be read changes nothing, and the message says why
  and on which line.
- **Any character in captions and strings.** They are saved as Delphi's `#nnnn` codes, so the
  `.dfm` stays ASCII and Delphi 6 reads it.

## The Object Inspector

- **Check boxes** before Boolean values: one click toggles the value. Typing Yes or No works too.
- **Pictures** of the _Align_ and _Alignment_ values, in the rows and in the drop-down lists.
- **Readable values**: _Constraints_ shows its four numbers, _Font_ its name and size in that font,
  and the list of _Font.Name_ shows each name in its own font.
- **Unicode values.** A string property takes any character, such as a Greek caption on a Western
  Windows, and WideString properties (TNT controls, ADO's ConnectionString) are shown and edited
  in Unicode. Delphi 6 turns the characters its code page lacks into `?`.
- **The context menu of the row under the pointer**: a right click selects the row, its value ready to edit. The
  menu has the _Spelling_ fixes of a misspelled caption, hint or text and, on the value being edited, Cut, Copy,
  Paste, Delete and Select All.

## Code Explorer and To-Do List

- **Synchronize with the editor** (_Tools ▸Environment Options ▸Explorer_, off by default): a
  node you choose shows its code, and the caret selects the node of the declaration it is in.
- **To-Do items** are written in the file's own encoding, also in Unicode files. Changing several
  values of an item at once works (Delphi 6 can damage the comment), and _Table Properties_ of
  _Copy As ▸HTML Table_ are remembered.

## Projects and compiling

- **A File Explorer** (_View ▸File Explorer_, a tab beside the Project Manager): the files and folders
  of the active project's folder and of any folders you pin, with a filter box and _Show_ switches for
  Delphi's files only, the build output and hidden files. The project group's files are in bold, an
  open file with unsaved changes has the file tabs' green dot, and files made, renamed or deleted on the
  disk show at once. A double click opens a file, its menu adds it to the active project, makes,
  renames (a unit through _Rename Unit_) and deletes files and folders (to the Recycle Bin), copies the
  path, opens Explorer or a command prompt there and searches the folder with _Find in Files_. _Locate
  Active File_ and _Follow the Editor_ find the file being edited.
- **Drop files on the Project Manager** to add units and resource scripts to the active project.
- **Sources in UTF-8 or UTF-16 compile.** D6 Studio gives Delphi 6's compiler a copy in the system
  code page; Delphi 6 compiles code-page text only and stops at a byte order mark. A character the
  code page lacks in a string or in code is reported as a warning on its line in _Messages_, and so
  is an include file in another encoding.
- **Resource scripts** (`{$R 'x.res' 'x.rc'}`) are compiled by Delphi 6's brcc32 when the script
  or a file it names (an icon, a bitmap, a header) has changed, unsaved scripts as the editor shows
  them; brcc32's errors appear in _Messages_ like the compiler's, and a double click opens the line.
- **A modern icon for new programs.** A new project gets an application window in the style of
  Windows 11 as its icon, in full colour and sharp from 16 to 64 pixels, so at every display scaling
  up to 250 %.
- **Sharp programs on every display scale.** The programs D6 Studio builds are per-monitor DPI
  aware by default (_Project ▸ Options ▸ Application ▸ DPI awareness_): their forms scale to the
  monitor they are on, where Windows would stretch a Delphi 6 program and blur its text.
- **A current manifest for every program.** Besides the visual styles, D6 Studio's manifest
  declares Windows Vista to 11, long paths and the rights the program asks for (_Project ▸ Options ▸
  Application ▸ Execution level_: as invoker, highest available, or require administrator).
- **Win64 comes in the next version.** The IDE carries d7studio 1.8.0.0's Win64 support - the target
  platform, the 64-bit debugger, the Win64 inspections and the tests host -, but this version builds
  32-bit programs only: _Project ? Options ? Application ? Target platform_ offers Win32 alone, the
  Library page has no Win64 group, and the Setup installs no 64-bit debugger. The next version turns it
  on for RAD Studio XE3 or later: `dcc64` builds a Delphi project for Win64, and `bcc64`, C++Builder's
  64-bit compiler, a C++Builder project (bcc64 first came with XE3).
- **Android.** _Project ▸ Options ▸ Application ▸ Target platform_ Android builds the program with D6 Studio's own
  compiler, Delphi 6 Pascal to Android's bytecode, into a signed `.apk` - no RAD Studio, Free Pascal or Android SDK;
  _File ▸ New ▸ Android Application_ makes one. Its forms are designed with Delphi 6's components and run as
  Android's own views - lists, combo boxes, radio groups, images, main and popup menus, timers, page controls, progress and
  track bars, status bars, report list views, speed and bitmap buttons, up-downs, date and time pickers, tree views, check
  list boxes, string and draw grids, splitters, shapes, scroll boxes, image lists, Align and Anchors among them -, each text, mark and frame where the designer draws it, in Material 3's look and the phone's own
  colours - or, with *Controls* The device's (*Project ▸ Options ▸ Android ▸ Appearance*), buttons, edits, check boxes, radio buttons and
  drop-downs in the device's own look, each grown to its height and the controls below moved down; the palette offers only what the Android runtime has, and its page _Material Controls_ Material 3's own controls - switch, slider, text field, search bar, card, chips, segmented button, floating action button, progress circle, list, badges, bottom navigation, tab bar, snackbar, navigation drawer, bottom sheet, and date and time pickers -, drawn in the designer as on the device in the phone's colours or their own, an app bar component that gives a form's top app bar its own title, colours, icons and actions, and controls of your own derived from their base, which the palette offers too; an Android form shows no form positioner; the runtime brings `SysUtils`, `Classes`,
  `Math`, `StrUtils`, `DateUtils`, `IniFiles` and `Contnrs`; pointers to records and objects, `goto`, addresses (`@`,
  `PChar` and SysUtils' `Str*` routines, `absolute`, `@` of fields, memory read as another type - `PByte(@I)^`, `absolute` over another type -), `GetMem` / `FreeMem`, `FillChar`, `Move` and `CompareMem` through Delphi 6's bytes, untyped parameters, `Windows`' routines that need no Windows, `Variant`, `object` types with `TypeOf` and `New(P, Init)`, several forms - dialog forms floating - with `ShowModal`, `MessageDlg` and `InputQuery` that wait for their answer, a canvas to draw on, touches and keys as the mouse and key events, `TThread` with `Synchronize`, `threadvar` and `SyncObjs`, `ScktComp`'s sockets and Indy's TCP and UDP clients and servers, Indy's `TIdHTTP` over http:// and https:// and TLS for its TCP clients - on Android's own TLS -, ADO's components on Android's SQLite with `TDataSet`'s fields, filters and lookups, the data-aware controls and `TDBGrid`, actions (`TActionList`), `TScrollBar`, `TStaticText`, `TLabeledEdit`, `TColorBox`, tool bars, `TTabControl`, `THeaderControl`, `TMonthCalendar`, `TRichEdit`, `TMaskEdit`, `TValueListEditor`, the open, save, colour, font, find and replace dialogs, `TMediaPlayer`, `TWebBrowser`, frames, `XMLDoc`'s `TXMLDocument` reading and writing files as MSXML does, interfaces with `Supports` and `as`, the clipboard, `ShellExecute`, notifications, speech, a place in Android's share sheet, work in the background, Bluetooth, NFC tags, sensors, the location, the camera and photos with Android's permission prompts, text and typed files and variant records work as in Delphi 6, records in Delphi 6's layout - a data file of a Windows program reads on
  the phone, a variant part's fields overlay one another at Delphi 6's offsets. Run installs the package on the device chosen in _Run ▸ Android Device_ (or the one attached) and
  starts it under the debugger - breakpoints with conditions and pass counts, steps, Pause, the call stack, local
  variables, watches, Evaluate/Modify and changed values, stops at exceptions with Delphi's message, the program's
  `Writeln` lines in the Event Log, breakpoints in a thread's code with its `threadvar`s, the Threads view's threads by their Java names, data breakpoints on a global variable or an object's field; _View ▸ Debug Windows ▸ Logcat_ shows the device's log, the program's lines alone or everyone's, errors and warnings alone. While it runs, _Run ▸ Apply Form Changes_ gives it what you changed on its forms in seconds, without building and installing it again, its state kept. _Project ▸ Options ▸ Android_
  sets the package's name, label, versions, SDK levels, permissions and a release keystore on its _General_ page, the theme
  (the device's light or dark one, or either) and the top app bar - its colours, subtitle and shadow, or none - on
  _Appearance_; a form shown over the main one gets a back arrow in the bar, and writes an App Bundle (`.aab`) for Google Play beside the package when asked; a `library`
  builds an Android library (`.aar`) whose exports an app made with Android Studio calls; d6build builds them with `-platform Android`. Code insight reads the Android runtime's units for it - the Java classes' members complete, and
  Error Insight leaves the runtime's own units out of its unused-unit hints - and the code inspections' _Android_ tab
  warns of what its compiler refuses. _Help ▸ Android Programs_ opens the whole guide, [ANDROID.md](ANDROID.md), also a book of the help.
- **Build events.** _Project ▸ Options ▸ Build Events_ runs commands of your own around a compile: pre-build
  commands before the compiler, post-build commands after the program is built - to generate a file,
  copy or pack the program. Macros give the program's and the project's names and folders, the configuration and the
  platform (`$(OUTPUTPATH)`, `$(PROJECTDIR)`, `$(CONFIG)` ...) and any environment variable. Messages lists each
  command and what it writes, a tool's `file(line): error ...` as an error you can double-click; a command that fails
  fails the compile, and the Compiling dialog's _Cancel_ stops it. Each build configuration has its own, and the
  command-line build runs them too. Delphi 6 has none.
- **Build configurations.** A project keeps named sets of its Compiler, Compiler Messages, Linker,
  Directories/Conditionals and Build Events options - one for debugging and one for a release, say -, each project its own, also in a
  project group. Right-click a project in the Project Manager: _Build Configuration_ switches it to another, _Configuration
  Manager_ adds them - as they are, for debugging or for a release -, activates, renames and deletes them, and _Build All
  Configurations_ builds it in each of them; the _Project_ menu has all three for the active project, and the status bar
  shows its configuration - a click switches it. The Project Manager shows each project's configuration after its name,
  and _Project ▸Options_ edits the active one. A new configuration gets output folders of its own (_Release_,
  _Release\dcu_) unless you decline them: each keeps its program, and a switch needs no full rebuild; configurations that
  share a unit output folder compile every unit again after a switch, so that no unit of another one is linked.
  Compiles name the configuration in the status bar and in Messages, and _Environment Options ▸Preferences ▸New
  projects get Debug and Release configurations_ gives every new project both. The options stay where Delphi 6 reads
  them, so Delphi 6 builds the project as it is. Delphi 6 has one set of options per project.
- **Exception reports.** _Project ▸Options ▸Linker ▸Report unhandled exceptions_ makes your program
  write a report when an exception reaches the top: its stack, the exceptions before it, every thread's
  stack, the modules with their versions and the system. It is appended to `<program>.crash.txt` beside the
  program (else under the user's local application data); a program with windows shows the error in a
  dialog with the stack, _Copy Report_ and a link to the file, a console program writes it to its error
  output. Each frame names its routine and source line - `Unit1.TForm1.Button1Click (Unit1.pas, line
  42)` - from a table of the program's routines and lines that D6 Studio puts into the program when it
  builds it, so no map file has to go with it. D6 Studio links the code in at the compile; your sources
  do not change, and Delphi 6 builds the project without it. Win64 programs get the same reports.
  _View ▸ Analysis Windows ▸ Crash Reports_ reads them back - the active project's program's and report files you open or
  drop -, the same crash's reports as one row with their count, versions and last time, each report's stacks and threads,
  Go to Code, Copy, Save As and Delete; D6 Studio keeps each build's map in a build archive, so the frames a report left
  without a name - a library's, a package's - are named from exactly the build that wrote it.
- **A hint about antivirus programs**: when one blocks or removes the program you have just built,
  the message says so and suggests excluding the output folder.

## Databases

- **A Data Explorer** (_View ▸ Project Windows ▸ Data Explorer_, a tab beside the Project Manager): your database
  connections as a tree - those you saved, and under the active project the connection components of its forms and
  data modules (`TADOConnection`, `TSQLConnection`, `TIBDatabase`, `TDatabase`), as the forms are, also while one is
  being designed. Double-click a connection or press Enter to open it: its _Tables_ and _Procedures_, each with the number of names, and a
  table's fields with their types. A form's connection opens through a copy, so the component on the form never
  changes. Delphi 6 has only its separate SQL Explorer, for the BDE.
- **Drag onto a form.** A table dropped on the form being designed adds its dataset, a _TDataSource_ and a _TDBGrid_;
  a field adds a label and the data-aware control of its type (an edit, a memo, an image, a check box) on the table's
  data source, the table too when the form has none; a procedure its stored procedure; a connection its component.
  The form's own connection component is used when it connects to the same database, else one is added - with the
  user name but never the password: the program asks for it when it connects.
- **ADO, dbExpress, InterBase Express and the BDE**, through Delphi 6's own components. _New Connection_ sets one up:
  a connection string with Windows' _Data Link Properties_ (_Build..._), one of dbExpress's named connections or
  drivers with its parameters, an InterBase or Firebird database, a BDE alias; a user and a password; _Test
  Connection_ tries it. The connections are kept with D6 Studio's settings, a password only when you ask for it,
  protected by Windows for your user account.
- **SQL files.** A `.sql` file runs on a connection of the Data Explorer, chosen on the SQL bar above it: _Run
  Statement_ (Ctrl+Enter) runs the statement at the caret or those selected, _Run Script_ (Shift+Ctrl+Enter) all of
  them. A statement that changes data or structure asks first. Completion offers the connection's tables and, after
  `table.`, its fields. Errors go to the Message view's SQL tab with their line marked. _New SQL File_ and _Select Rows_
  in the Data Explorer's menu open one.
- **A Query Results view**: a query's rows a page of 1000 at a time, each page fetched when you go to it, sorted by a
  click on a column's header; _Copy_ them tab-separated into a spreadsheet or _Export CSV_.

## The profiler

- **Run ▸Profile** builds the active project and runs it while D6 Studio samples where it spends its processor
  time, about a thousand times a second, without the debugger and without changing the program. Threads that wait
  are not counted. _Stop_ ends the sampling and leaves the program running, _Snapshot_ shows what was gathered so
  far. A Win64 program is sampled by `D6RemoteDebugger64.exe`, the 64-bit debugger. Delphi 6 has no profiler.
- The **Profiler** view (_View ▸ Analysis Windows ▸ Profiler_) shows a profile four ways: the **routines** with the time they ran
  themselves (_Self_) and the time they were on the stack (_Total_), as a share and in milliseconds; the **call
  tree** from the outermost routines in; the **callers** of each routine that ran; and a **flame graph** - a double
  click on a bar zooms into it, Backspace and Esc zoom out. A double click on a routine opens its code; the routines of
  the packages and of Windows are named after their exports.
- **Heat in the editor**: every line the samples met shows its share at its end, with a coloured strip in the gutter
  that is stronger the hotter the line (_Show Heat in Editor_; the _Profiler heat_ colour of the editor's theme).
- **Every profile is kept** (in D6 Studio's data folder, per project): _Open..._ shows an earlier one, _Compare..._
  shows how much each routine's share changed since it, red where it grew, green where it shrank.

## Testing

- **A Test Explorer** (_View ▸Test Explorer_, a tab beside the Project Manager) lists the DUnit tests of the project
  group - found in the sources: the classes that descend from `TTestCase` and their published methods, inherited ones
  too - and runs them. Each test shows its last result, its time and why it failed; a double click opens the line that
  failed. _Run All_, _Run Failed_, _Run_ (the tests, classes or units chosen) and _Failed Only_. It uses the DUnit on
  Delphi 6's library path, which D6 Studio shares. Delphi 6 has no test runner in the IDE.
- **Run ▸Run Tests** (Ctrl+Alt+F9) builds a test host from the test project - its own units and a main block that
  reports to the IDE; the program itself is not changed - and runs it without a window. The failures also go to a
  _Tests_ tab of Messages with their lines.
- **Run ▸Debug Tests** runs them under the debugger: breakpoints stop in the tests and the code they test, an
  exception of that code stops, a failed check does not.
- **Code coverage**: _Run ▸Run Tests with Coverage_ shows which lines of the group's units the tests ran - per file
  and routine on the Test Explorer's _Coverage_ page, and as a green and red strip beside the code. Each line costs one
  stop the first time it runs and nothing after, so the tests run at nearly full speed.
- **Tests in the gutter**: each test class and test method has a mark with its last result; a click runs, debugs or
  covers it, and so do _Run Test_, _Debug Test_ and _Run Test with Coverage_ in the editor's menu.
- **Run tests after a save** (Environment Options ▸Preferences): saving a unit of a test project runs its tests.
- _File ▸New ▸Other_ has **Test Project** (a DUnit program) and **Test Case**: a test unit for a class or the routines
  of a unit, a test for each public method you choose, `SetUp` and `TearDown` making and freeing the object.

## The debugger

- **Edit and Continue.** While the program stands - at a breakpoint, a pause, an exception - change its routines and
  go on with the new code: _Run ▸ Apply Code Changes_ (Alt+F10) builds the project again from the editor's text into a
  folder of its own and writes the routines that changed into the running program, its forms, objects, files and
  connections as they were. Every later call takes the new code - direct, virtual, through an event -, a call that
  runs finishes in the old one, new routines come along; Messages lists what was applied. What cannot be applied - a
  unit's global variables, a routine's parameters, a class's fields or virtual methods, units added or removed,
  initialization sections - is refused with its reason, and _Program Reset_ and _Run_ are offered. A Win32 program
  needs _Project ▸ Options ▸ Linker ▸ Reserve room for Edit and Continue_, on by default and off in a Release
  configuration (room in memory; the file does not grow); with run-time packages too, and in the packages and DLLs of the project group the program has loaded. _Run_ and the steps apply the
  changes first (_Debugger Options ▸ General ▸ Apply code changes before run or step_). The debugger knows the new code:
  breakpoints on its lines, the call stack, values, Step Over and Trace Into through it, a mark in the gutter on each
  routine applied. **_Run ▸ Restart Routine_** begins the routine the program stands in again, in its newest code, its
  parameters as they are - a call that stood in a changed routine reruns in the new code.
- **Diagnostic Tools.** The CPU and memory of every program the IDE runs on this machine - under the debugger, without
  it, profiled or as a test host - while it runs (_View ▸ Analysis Windows ▸ Diagnostic Tools_, and in the Debug Layout desktop while debugging): graphs of its processor share and of its private
  bytes and working set over the whole run, a lane of its events above them - the debugger's stops, shaded across the
  graphs while they last, exceptions, debug output -, and a table of its counters now and at their peak: CPU, CPU time,
  memory, threads, handles, GDI and USER objects, page faults, I/O. The pointer's hint gives the values and events at
  that moment; _Pause Collection_, _Clear_, _Copy_ and _Export CSV_ in its menu.
- **Memory leaks in a view.** When a program run under the debugger ends, FastMM4's leak report fills the _Memory
  Leaks_ view (_View ▸ Analysis Windows ▸ Memory Leaks_) instead of a message box: every module that leaked, what it leaked - classes,
  strings, medium and large blocks - with counts and sizes. With the `FastMM4` unit in FullDebugMode every leaked
  block also shows the stack that allocated it, its routines and lines; _Go to Code_ opens the line - where there is
  none, it says what to change -, _Copy_ puts the report on the clipboard. **_Record Stacks_** gets those stacks for
  you: it puts `FastMM4` first in the program's uses clause under the define `FULLDEBUG`, adds the define to the
  project's options and runs the program again (also from _Go to Code_ on a report without stacks and from the
  view's status line). The view's tab is red while it holds
  leaks. _Project ▸ Options ▸ Compiler ▸ Report memory leaks on exit_ (on by default) asks every
  program for its report while it runs under the debugger, without a line of code. Delphi 6 reports no leaks.
- **Heap snapshots.** _View ▸ Analysis Windows ▸ Heap Snapshots_: _Take Snapshot_ while the program runs - it stops for
  an instant, with no stop shown - or stands at a breakpoint, and the view lists what it has allocated at that moment:
  its objects by class, its strings and its other memory by size, with their blocks and bytes. Each snapshot is
  compared with the one before it - what grew in red, what shrank in green -, so memory that grows while the program
  runs shows up long before it would leak; saved snapshots open and compare too. With the `FastMM4` unit in
  FullDebugMode (_Record Stacks_) _By Place_ shows the lines that allocated the blocks, and _Go to Code_ opens them.
  Programs with run-time packages too. Delphi 6 has none.
- **Values in the code.** While the program is stopped, each line of the routine from its `begin` to the line it
  stopped on shows the values of the variables it names at its end - `I = 3, Limit = 5`, also members, elements and
  dereferences such as `R.X`, `Items[I]` or `P^.Next` -, for the frame the Call Stack shows. A line where a value
  changed since the last stop is drawn in another colour (_Changed inline values_ of the editor's theme). Nothing is
  called in the program to read them. _Tools ▸Debugger Options ▸General ▸Show values inline_ (on) and _Value
  length_. Delphi 6 shows a value only in a tip or a view.
- **Visualizers.** Wherever a value is shown - the value tip, Local Variables, the Watch List, the values in the
  code, the Debug Inspector, Evaluate/Modify - a `TDateTime`, `TDate` or `TTime` shows as a date and time
  (`29/02/2024 13:14:15 (45351.5515625)`, in Windows' formats), a `TColor` by its name (`clBtnFace`, else
  `$00FF8000`) with a swatch of the colour, a `TStringList` as `TStringList(3) ('alpha', 'beta', 'gamma')` - opened,
  its lines before its fields; another `TStrings` where function calls are allowed -, a Variant with its type
  (`'text' (varString)`, a date as a date, a variant array's element type and bounds), and a set opens into its
  members, an enumeration's every value with True or False as the Object Inspector shows it. A component shows its
  name (`Button1: TButton`), a control its text, place and size too (`Button1: TButton 'OK' (10, 20, 75 x 25)`), a
  menu item its caption, an exception its class and message (`EConvertError('...')`); an event its object's method
  (`Form1.Button1Click`); a `TList`, `TObjectList`, `TCollection` or `TInterfaceList` its number of items and its first
  items - opened, its items before its fields -, a `TBits` its set bits (`TBits(16) [1, 3, 8]`), a string list's line
  the object it holds; a tree node its text and data (`TTreeNode('Root', Data $00000007)`), a list item its caption,
  data and sub-items; a memory or string stream its size and position, a file stream its file too (another stream
  where function calls are allowed); an interface the object behind it (`IShape -> TSquare($...)`), into whose fields
  it opens; a `TFont` its name, size, style and colour with a swatch (`TFont(Tahoma, 9 pt, [fsBold], clRed)`), a `TPen`
  and a `TBrush` theirs, a bitmap its size and bits (`TBitmap(32 x 16, 24 bits)`), an icon and a picture theirs; a
  `TThread` its ID and state; an `HWND` its window's class and text (`$0001A2B3 (Button 'OK')`); a `TMessage`, `TMsg`
  or `TWM...` record its message (`WM_LBUTTONDOWN (X 20, Y 16, MK_LBUTTON)`, the VCL's `CM_` / `CN_` and registered
  messages by name); a `TRegistry` its key (`TRegistry(HKEY_CURRENT_USER\Software\MyApp)`), an ini file its name, a
  `TMemIniFile` its sections; an array of `Byte` hexadecimal and text (`48 65 6C 6C 6F 00 |Hello.|`); a variant array
  opens into its elements, one of more dimensions into its slices; a `TRect` its corners and size (`(10, 20)-(110, 70)
  100 x 50`), a `TPoint` and a `TSize` their values; a `TGUID` its text with the name of the interface or class the
  registry has for it; an `HRESULT` its name and Windows' message (`E_NOINTERFACE ($80004002): No such interface
  supported`); a `TFileTime` its local time and UTC, a `TSystemTime` its date and time, an alias of `TDateTime`
  (`TMyDate = TDateTime`) a date. Where function calls are allowed a dataset shows its record (`TClientDataSet(record
  1 of 2)`) and opens into its fields, a field its value (`CustomerName = 'Smith'`). Expressions take `as` - `(Shape
  as TSquare).FSide` reads the object behind an interface - and index a variant array (`V[2]`, `V[1, 2]`). _Tools ▸Debugger Options ▸Visualizers_ turns each on or off, Watch Properties' _Use visualizer_
  one watch. Delphi 6 shows the number, the class and address, the bare value.
- **Local Variables** opens objects and records as a tree, and the debug views keep what you opened
  and selected from one stop to the next.
- **Copy from the CPU view**: its menu copies the selected lines, a number of lines from the selected one -
  decoding code and reading memory beyond what the pane shows -, or the whole pane, or opens them in an editor page.
- **The Watch List** opens a value with members, as Local Variables does; Delphi 6's cannot. A
  watch moved to another group keeps its group and its _Break When Changed_ breakpoint.
- **Attach to Process finds what you look for.** A _Filter_ box narrows the processes by name, process ID, window
  title or path and chooses the first match (Enter attaches); each process shows its icon and its main window's
  title. The _Computer_ box offers the computers of D6 Studio Remote Debugger you reached before and the project's
  remote host, and _Find_ asks the network which computers run it. The line under the box names the computer or
  says why it could not be read. Delphi 6's dialog lists names, IDs and paths, and its machine is typed.
- **A font for the debugger views** (_Tools ▸ Environment Options ▸ Preferences ▸ User interface ▸
  Fixed-size font_):
  Windows' fixed-width font by default.

## Files and settings

- **Any character in the IDE.** D6 Studio runs with UTF-8 as its code page: captions in the
  designer, Object Inspector values, and file and folder names can hold any character, such as
  Greek on a Western Windows. Projects in such folders build, and messages that name such files
  open them. Delphi 6's IDE knows the characters of the system code page only.
- **Safe saving**: every save writes a temporary file first and then replaces the old file in one
  step, so a save that fails leaves the old file as it was.
- **Settings in one file** next to `D6Studio.exe` (`D6Studio.ini`), one per copy of D6 Studio.
  Several copies can run at once without undoing each other's changes.
- **Shared with Delphi 6**: the installed packages and experts, the library paths, the environment variables,
  the palette's arrangement, the code, menu and component templates and the Object Repository are Delphi 6's
  own - a component installed in either IDE is in both. _Tools ▸Import Delphi 6 Settings..._ takes the rest
  of Delphi 6's settings (options, colours, key mapping, Tools menu, history) into D6 Studio's, one way.
- **A crash log**: an unexpected error is written with D6 Studio's version and its call stack to `error.log` next
  to the settings. _Help ▸Create Bug Report..._ turns it into `bugreport.txt` for an issue: the errors grouped with
  the versions that logged them, their call stacks with procedures, lines and source, and the system, Delphi 6, the
  packages and experts.
- **Updates from GitHub**: _Help ▸ Check for Updates..._, and once a day at start-up (_Tools ▸ Environment
  Options ▸ Preferences ▸ Check for updates at start-up_), look for a newer release. Its dialog
  shows what's new: the release notes of every version since yours, rendered as the Markdown preview renders them,
  their links opening in the browser; _Update_ downloads the setup, checks its SHA-256, closes D6 Studio and
  starts the setup, which updates D6 Studio in place with its settings kept. They go through a proxy as git and curl
  do (`HTTPS_PROXY` with its login, `NO_PROXY`), else Windows' proxy settings or netsh's, and a download that breaks off
  goes on from where it stopped. At the first start of the new
  version the release notes open in a tab at what changed (_Show release notes after an update_, on the same
  page); _Help ▸ Release Notes_ opens them there at any time.
- **A command-line build** for build servers: `cb6build` builds a Delphi 6 or C++Builder 6 project, or
  a project group of them, as the IDE does - a Delphi 6 project with each build configuration, sources
  in UTF-8, the manifest, resource scripts and exception reports, its DUnit tests with their code
  coverage and JUnit and Cobertura reports; a C++Builder 6 project (`.bpr`, `.bpk`) through `bpr2mak`
  and `make` - its messages in the formats of MSBuild and GitHub Actions (CB6BUILD.md, in C++Builder
  6's `Bin`).
- **Its own help, in the style of Delphi 6's**: _Help ▸ D6 Studio Help_ opens a WinHelp file about the whole IDE, and F1
  in every dialog, Options page and view opens its topic - so does a dialog's Help button, at the page shown. _Help ▸ D6 Studio in a Nutshell_ opens this file. Delphi 6's own help stays for the language: the Help menu
  opens its language reference, compiler messages and directives, VCL and object references and developer's guides,
  and F1 in the code editor finds the word at the cursor in them.

## Experts

Delphi 6's experts run in D6 Studio: design-time packages and DLL experts, GExperts and CnWizards
among them, and Delphi 1-3's experts and version control managers. What is new:

- **An expert manager** (_Tools ▸Environment Options ▸Experts_): the DLL experts in a list - check one to
  load it, uncheck it to keep it without loading, and see whether each one is loaded, failed to load, loads at
  the next start or has lost its file. _Add..._ (or drop DLLs on the list) takes only real experts, _Remove_
  takes one off the list and leaves its file, _Move Up_ / _Move Down_ set the order they load in. A change
  applies at the next start, and D6 Studio offers to restart at once. Delphi 6's IDE follows the same list. Delphi 6 has no such page: its experts are registry entries.
- **Experts' windows dock** like D6 Studio's own views - tabs, auto hide, floating groups -, and
  desktops keep them and open them again.
- **Unloading is safe.** When an expert package is unloaded or rebuilt, D6 Studio first drops the
  notifiers, key bindings and file systems the package registered, so nothing calls into code that
  is gone.
- **An expert's error in a notifier** goes to `error.log` instead of interrupting your work.
- **For expert authors**: D6 Studio sends the registered message `D6Studio.EditorOptionsChanged` to
  its windows when options change, so an expert can take a new editor font at once, and
  `D6Studio.ExpertViewStatus` shows an expert's text in its view's status line.
- **An AI assistant** (View ▸ AI Assistant), a chat that works with your projects in the IDE: it reads and
  searches the code, edits it in the editor, compiles it, changes forms, makes, builds and runs projects and
  debugs their programs. It asks before every change, build and run, right in the conversation - allowed one by one or by kind for the
  chat, its proposed text changed first if you like -, and after its changes it compiles the project and fixes
  what does not compile. Claude, OpenAI, OpenRouter, any OpenAI-compatible service, or a model on your own
  computer (Ollama, LM Studio). Slash commands, built in and your own; files handed to it with `@`; an Ask
  mode that only explains and plans; *Explain*, *Fix*, *Review*, *Document* and *Write Tests* in the code
  editor's menu and *Fix with AI Assistant* in the Messages view's. It uses code insight and Error Insight to find declarations, references and errors, proposes renames in the
  Refactorings view, runs your DUnit tests in the Test Explorer, compiles, builds and runs Android programs - on the
  device, under the debugger too - with their own runtime's units and D6 Studio's guide to them in mind, reading the
  device's log after a run, sets event handlers, sees the designed form
  and pictures you paste, reads the project's Git history and stages and commits its changes when you allow it
  (`/commit`, branches and stashes too, never a push), runs command lines - build scripts, generators, console tools - with
  rules of your own for what runs without asking or never and hooks that run your formatter, checks or tests (a
  project's only once you trust its file), calls the project's own tools - command lines with parameters in the same
  file -, reads your skills (instructions for a kind of work) when a task needs one, keeps notes in `AGENTS.md` (`/init`,
  "remember that ..."), takes a picture of the running program's window and plays it as a user would - keys, typed
  text, clicks, drags and the wheel, without touching your mouse and keyboard -, shows each change in the code editor
  or the Form Designer as it makes it, runs the IDE's commands - its own and those of your packages and experts - when
  you allow it, puts a form's controls on the form rather than creating them in code, explains why the program stopped in the
  debugger (*Ask About the Exception*, in the editor's menu and the Run menu), searches the web and reads web pages,
  asks you questions with answers to click when it needs your choice, and hands independent tasks to up to four
  sub-agents that work at the same time - on a cheaper model of their own if you like -, their changes asked about as
  its own. A message sent while it works reaches it at its next step, to steer it without stopping it. Turned on in
  its Settings, it also completes code inline as you type, as VS Code's inline suggestions (the status bar's *Inline completion on / off*
  or Editor Options' Code Insight page turns it off, Alt+\ asks at once): the chat's model, a faster one you
  choose or a local code model's fill-in-the-middle completes the line or the next few lines in grey at the cursor - Tab
  puts the suggestion in, Ctrl+Right its next word, Alt+] shows another -, knowing the unit's declarations and similar
  code of your open files. Its chats are saved, named by their model (or by you), listed by project and day, pinned,
  cleaned up and reopened - a project brings its last chat back - and edited - a message edited and
  sent again, or the chat forked, in a new one -, the files, forms and options it changed reviewed and put back
  (Changes), its cost kept under a limit you set. It follows your installed components to their units and sources, and
  finds any unit on the library path. The files its conversation names - a tool's file, search hits,
  errors, the files of its answers - are links that open the file in the editor at their line; each change shows its lines in the conversation, a code block has Copy and Insert at Cursor, a table is drawn as a table, the tools that only read fold into one line, while it works a line at its foot says what it does, and longer work keeps a task list above the message box, and the next message's pictures and `@` files show there as
  chips you can take away; under the box are the mode, the model, the effort, Attach and Send. Ctrl+F finds text in
  the whole conversation, folded rows too; Up and Down in the box bring back your earlier messages; each turn ends
  with its time and tokens; and the taskbar button flashes when the assistant needs you while you work
  elsewhere. It follows the
  project's `AGENTS.md` and `CLAUDE.md`.
- **Git** (View ▸ Git, View ▸ Git History): the changes, history, diffs and blame of the project's repository.
- Both are packages that Setup installs and D6 Studio loads (Component ▸ Install Packages turns them off); they
  use only Delphi 6's Tools API, so they load in Delphi 6's IDE too.
