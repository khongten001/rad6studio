# The experts' kit

Code that the IDE experts share: the AI harness (`..\aiharness`) and Git (`..\git`). Each expert is
a package of its own, and packages that are loaded together cannot hold units of the same name. So
the shared code is kept once, in include files, and each expert compiles them under its own unit
names.

| File | What it holds | AI harness | Git |
|---|---|---|---|
| `KitText.inc` | UTF-8 and code pages (a string of bytes as the bytes Windows takes and back, `KitNarrow` / `KitWiden`, `KitBytes`; pointer-sized integers, `KitNativeInt` / `KitNativeUInt`; the IDE's strings hold any character, `IdeIsUnicode`; a file's time as a DOS date, `KitFileAge`; `DropLastChar`: an IDE string without its last character, whole), files with their encodings and UTF-16 names (`ReadFileW`, `WriteFileW`, `FileExistsW`, `DirExistsW`; the encoding a byte order mark gives, `KitBomEncoding`; a file's time and size as one text, `KitFileStamp`), lines (`NormalizeNewLines`, `KitStartsWith`, `TrimRightText`), the middle dot of status lines (`KitMiddleDot`, `KitDot`); `TKitStringBuilder`; the experts' settings under `HKEY_CURRENT_USER` (`KitReadRegString`, `KitWriteRegString`: the unit uses `Registry` in its implementation), a code address as module + offset (`KitAddrInfo`, the self-tests' reports) | `AiText` | `GitText` |
| `KitProcess.inc` | A console program run with its output captured: `RunProcess` (UTF-16 command line, stdout and stderr apart, extra environment variables, cancellable; in a job object, so a cancel or a timeout ends every program it started; `RunProcessEx` also tells how it ended - by itself, after the time allowed or cancelled); git.exe found (`KitFindGitExe`: a setting, the PATH, Git for Windows' folder) and run as the experts read its output (`KitRunGit`: no pager, prompt or colours, paths unquoted), arguments quoted as Windows reads them back (`KitQuoteArg`) | `AiProcess` | `GitProcess` |
| `KitUI.inc` | The look of D6 Studio's views: flat tool bars and frames, a tool bar's row inside the view's frame (`KitFrameBar`: 2 px above and below the buttons, as D6 Studio's bars) and the gap between two sections inside that frame (`KitSplitGap`: a splitter or a paint box in the face colour between two flat lines, the sections without frames of their own) - a view's whole look at once by `KitFrameView` (its bar, the row, the frame round its body, the gaps), flat edits, a list box's horizontal range kept when the list gets a new window (`KitListRange`: a view docked or floated), the IDE's fonts and icons, the icon font's glyphs and Visual Studio's images from a bitmap resource (`KitBitmapIcons`; with alpha on comctl32 6, masked on comctl32 5 - Delphi 6's IDE; disabled ones greyed as Visual Studio greys them; in IntelliJ's dark colours under a dark theme of RAD Studio's), RAD Studio's light or dark theme over the experts' forms (`KitThemeForm`, which `KitUseIdeFont` calls: the theming services' `ApplyTheme` on the form in the theme's style, made again when the theme changes, the icons too; `KitThemed`, `KitDarkTheme`, `KitColor` - a system colour in the theme's -, `KitRGB`; nothing in Delphi 6's IDE and D6 Studio), a colour's brightness (`KitLuminance`), a rectangle filled in a theme's colour, the tool buttons' accent box, lines and a chevron (`KitFillRect`, `KitDrawAccent`, `KitDrawLines`, `KitDrawChevron`: the AI harness's block view draws with them too; a caption-only drop-down button gets its arrow as a chevron, which the bar's own drawing - skipped for its caption - would have drawn; a caption-only button is drawn centred in its button, found by the custom draw's item data (the VCL's `TToolButton`), also on a bar with images - whose buttons are then as high as an icon's: the AI harness's composer), a 32-bit DIB section (`KitNewDib`), what of a form does not follow the theme (`KitThemeMisses`), a view's first place in RAD Studio (`KitPlaceNewView`, which `KitFrameView` calls: its designed size - `KitDesignSize`, read from its `.dfm` - centred on the IDE, `KitCentredOnIde`, where RAD Studio has no place saved and gives it 209 x 121 in the screen's corner), a label in a tool bar's row, the view's status line, the keyboard passed on when a view shows one control in place of another (`KitPassKeyboard`), diff lines, dialogs prepared, D6 Studio's notice of changed options (`KitEditorOptionsMessage`: the controls of a form prepared with `KitUseIdeFont` take the editor's new font at once; `KitSendEditorOptions` sends it into a window), a control's window hook of a class (`KitFindHook`), the colours an expert paints a window of its own in (`TKitScheme`, below), a menu under its drop-down tool button (`KitDropMenu`: both experts' drop-downs), a menu's item by its name in any submenu (`KitFindMenuItem`: the experts' places in the IDE's main menu), an expert's action in the IDE's action list (`KitNewAction`), an expert's items in the IDE's local menus of a name (`TKitLocalMenu`: the code editor's `EditorLocalMenu` of every edit window, the Messages view's `MsgViewPopupMenu` / D6 Studio's `MsgPopup`; a submenu or items of their own, put in again when a file is opened - an IDE notifier - or a window comes, taken away with the object), an expert's buttons at the end of the IDE's standard tool bar after a separator of their own (`TKitToolButtons`: owned by it, so one the IDE frees takes itself out; in D6 Studio only - Delphi 6's IDE streams its bars' buttons into its registry key and makes them again, blank, at its next start) | `AiUI` | `GitUI` |
| `KitIde.inc` | The Open Tools API: the IDE's registry key and a key under it (`KitIdeRegKey`; `KitGitSubKey`, the Git expert's settings, whose git.exe the AI harness's git tools use too), projects, open modules, editor buffers; a module creator (`TKitModuleCreator`: the getters of `IOTAModuleCreator` once, of a unit or form, its file, owner and ancestor, `NewImplSource` virtual - the AI harness's new modules derive from it); a file opened as its text (`KitOpenFile`: a project, package or project group file through a module creator of the existing file - a module of its text in Delphi 6's IDE too -, as `IOTAActionServices.OpenFile` opens those as projects, in a group of their own; its creator, a `TKitModuleCreator`, gives the file's text, `TKitFileCreator.NewImplSource`: without it Delphi 6 opens such a file empty, and D6 Studio does the same); a project file (`KitIsProjectFile`: `.dpr`, `.dpk`, `.bpg`); a module's file by its editor (`KitEditorFile`: '' where Delphi 6's IDE gives no editor - `GetModuleFileEditor` may return nil there); a module read again from disk, its form too (`KitReloadModule`: RAD Studio's `ReloadFile` reads the text alone); a project's source file and its options file (`KitProjectFile`, `KitProjectOptionsFile`: RAD Studio's project is its `.dproj`); a self-test started by itself once the IDE's main window shows (`TKitStarter`, `<Prefix>_START`); the IDE's action of a name (`KitIdeAction`); a module that is a project, not a project group (`KitAsProject`); an expert's self-test in the IDE (`TKitSelfTest`: `Pause` - the IDE's messages go on -, `CheckThemeSwitch` - RAD Studio's theme switched through Tools | Options and back, the views checked each time -, `CheckNewViewPlaces` - the views' first place in RAD Studio -, run from a timer after its menu command, PASS / FAIL lines and the closing DONE line in the log its environment variables name - `<Prefix>_LOG`, `<Prefix>_DIR` -, an exception reported with its code address; with `<Prefix>_DIALOGS` set, every dialog of the expert shown in turn for pictures - `ShowDialogs`, which each expert's self-test implements for all its dialogs, `PrepareForPictures` -, the test scripts' `-Shots`; with `<Prefix>_VIEWS` too, the expert's views in named states before the dialogs (`ShowViews`, each state by `ViewPicture` - `VIEW <name>` in the log, the taker's file `<log>.<name>` its answer; the AI harness's front-page pictures); with `<Prefix>_START` set - a script runs it in Delphi 6's IDE, where nobody answers - the IDE's message boxes are answered while it runs: those the self-test expects (`Expect`) with their answer and a line `BOX`, any other with Yes, OK or Cancel and a FAIL line; the unit uses `ExtCtrls` for the timers and `Controls` for the box's label) | `AiIde` | `GitIde` |

What only one expert uses is that expert's own, in its units, not here: the AI harness's view of blocks (`AiBlocks`:
`TAiBlockView`, with `TAiScrollBar` and `TAiNewTextBox`), its colour schemes on the kit's `TKitScheme` (`AiUI`:
`AiSetScheme`), its font choice and faded buttons (`AiUI`), its text, path and line helpers, Base64 and DPAPI (`AiText`),
its editor helpers - the selection, the cursor, the open and modified files (`AiIde`) - and `RunConsole` (`AiProcess`).

`KitCompiler.inc` holds the experts' compiler settings once: every unit that needs one includes it, `KitText.inc` too.
In RAD Studio a `WideChar` tested against a set of characters is compiled right, also above #255, so its warning
(W1050) is off there; with it the experts compile without a warning or hint in Delphi 6 and in RAD Studio's IDE alike.

`KitStudio.inc` is a declaration alone, of no expert's unit names: the interface of D6 Studio's own services for
its experts (`IKitStudioServices`: code insight, Error Insight, Rename into the Refactorings view, the Test
Explorer; `IKitStudioEditor`: the code editor of the page shown, for an expert's inline completion - its events to the
expert's `IKitEditorSink`, its text, caret, ghost text and what code insight knows of the caret; `IKitStudioAndroid`:
its Android programs - which project is one, a compile of it as a check, its Run on the device, the runtime's
folder). D6 Studio's `SdOtaStudio` implements them, the AI harness's `AiStudioTools` includes the file and finds each with
`Supports(BorlandIDEServices, ...)`; in Delphi 6's and RAD Studio's IDEs it leaves the services out and works on their
editors through the Open Tools API instead (`AiEditorBridges`). Each GUID names its interface; a declaration may only grow
at its end, and a new group of methods is a new interface, so that an older D6 Studio answers `Supports` with False
instead of lacking a method an expert calls.

## How a unit takes a file

The unit names its own `uses` and includes the file twice: once in its interface, with
`KIT_INTERFACE` defined (the declarations), and once in its implementation (the code). An include
file says in its first comment which units its unit must use. A unit that needs another part of the
kit (`KitUI` uses `KitText`) names the expert's unit of that part:

```pascal
unit GitUI;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, StdCtrls, ComCtrls, ImgList, CommCtrl,
  RichEdit, Menus, ActnList;

{$DEFINE KIT_INTERFACE}
{$I ..\kit\KitUI.inc}
{$UNDEF KIT_INTERFACE}

implementation

uses
  ToolsAPI, GitText;

{$I ..\kit\KitUI.inc}

end.
```

dcc32 finds `..\kit\...` from the folder of the unit that includes it, so a program in another
folder compiles the units too. A unit may add
declarations of its own around the include file. `AiIde` keeps the paths of the AI harness's tools
there.

## RAD Studio

The kit and the experts compile with Delphi 6's dcc32 and with RAD Studio's dcc32 and dcc64 (`UNICODE`: `string` is
UTF-16), one source for all three: `{$IFDEF UNICODE}` where they differ, mostly here. The model:

- **A string of bytes holds one byte in each character** in RAD Studio (U+0000..U+00FF): UTF-8 text, a file's or a
  pipe's bytes, Base64. So the code that reads bytes - git's output, JSON, a file's encoding - is the same in both.
  Bytes reach Windows (a file, a pipe, DPAPI, WinHTTP) through `KitNarrow` and come back through `KitWiden` /
  `KitWidenBuf` (`KitBytes`: a `RawByteString` there, a `string` in Delphi 6); a builder of such a string takes them
  with `TKitStringBuilder.AppendBytes`.
- **The IDE's strings are UTF-16** in RAD Studio. The conversions take `CP_ACP` as the IDE's strings, as they do in
  Delphi 6 (`CodePageToWide(S, CP_ACP)` is `S` as it is), so `Utf8ToIde` / `IdeToUtf8` / `SystemToIde` are right in
  both; `ProcessIsUtf8` is False there (`IdeIsUnicode` True).
- **The code editor's buffer is UTF-8 in RAD Studio** and its reader and writer count bytes: `EditorText` gives the
  IDE's text, and the positions of `ReplaceText`, `CursorOffset` and `SelectionOf` count its characters, converted
  where the buffer is read or written.
- **Write a character literal #128..#255 with four digits** (`#$00C3#$009F`, not `#$C3#$9F`): RAD Studio takes a
  two-digit one in the code page of the source (1252 makes `#$9F` U+0178), a four-digit one as it is; Delphi 6 reads
  both as the byte.
- **A pointer-sized integer is `KitNativeInt` / `KitNativeUInt`**: Delphi 6 knows `NativeInt` but makes it 64 bits.
  `Integer(@X)` compiles for Win64 and cuts the pointer: a message's parameter is `LPARAM(@X)`.
- **`CompareMem`, `Move` and `SizeOf` count bytes**: a count of characters is multiplied by `SizeOf(Char)`; a buffer of
  bytes is `array of AnsiChar`, a buffer of characters is given to Windows with `Length`, not `SizeOf`.
- **A project group is an `IOTAProject` too** in RAD Studio: a module is a project through `KitAsProject`, never a bare
  `Supports(M, IOTAProject)`; `ActiveProject` asks RAD Studio's own `GetActiveProject` first.
- **A `.dfm` keeps a `ModalResult` as its number**, and RAD Studio numbers them otherwise from 8 on (`mrAll` is 8 in
  Delphi 6, 12 there, where 8 is `mrClose`): a button with `mrAll`, `mrNoToAll` or `mrYesToAll` gets it in code
  (the AI harness's approval dialog: its `Loaded`), never in the `.dfm`.

An expert's package for RAD Studio is compiled with RAD Studio's own library, the unit scope names that give Delphi 6's
unit names theirs (`Winapi`, `System.Win`, `System`, `Vcl`, `Vcl.Imaging`) and no `.cfg` of Delphi 6's beside the `.dpk`: its
README.md tells how.

**The theme.** RAD Studio's IDE themes its own windows, light or dark; an expert's form takes the theme through
`KitThemeForm` (`KitUseIdeFont` calls it, so every view and dialog prepared by the kit has it): the theming services
register its class and apply the theme to its controls, the lines of its `TShape`s get the theme's colour of their
system colour, and a notifier applies it again when the user changes the theme. RAD Studio themes a form by a VCL style
of its own (`StyleName`, `WinIDE_Light_Modern` ...) and gives a tool bar a gradient in the theme's colour, both when the
form is made and never again: the kit sets the form's style to the theme's and puts the tool bars back on `clBtnFace`
(the same colour in RAD Studio's themes) before each `ApplyTheme` (a panel tagged `KitEditGround` - on an edit's ground, the AI harness's composer - and its tool bars take the edit's colour after it, the window's while the theme has no style yet, as when the IDE starts with the view open; a flat bar there paints the theme's edit colour as it is when it paints, whatever its `Color`), sends `CM_STYLECHANGED`, and gives a panel that pads an
edit (its `BorderWidth` round one edit filling it) the edit's colour - styled, it would paint the style's panel colour,
a band round the edit. Code that paints with a
system colour takes it through `KitColor` (`KitRGB` for `ColorToRGB`): the theme's colour in RAD Studio, the colour
itself in Delphi 6's IDE and D6 Studio, whose look the theme leaves alone. The icons of `KitBitmapIcons` are IntelliJ's light ones; on a
dark ground (`KitDarkTheme`) they are the expert's second bitmap, the resource of the same name with `DARK` after it
(`AIICONSDARK`, `GITICONSDARK`: the same recipes drawn from IntelliJ's own `*_dark.svg` files, D6 Studio's drawings
recoloured before they are drawn); an expert without one gets its light icons' colours mapped to the dark ones
(`DarkIconColors`, the `*_dark.svg` files' pairs). Their image lists are made again when the theme changes. A disabled
icon is greyed at a quarter of its opacity on a light ground, at half on a dark one. The pixels go into a 32-bit image
list with their alpha straight: comctl32 6 multiplies by it itself as it draws. The images of the IDE's own list - the
experts' menu items and actions, `KitIdeImage` - go in through `INTAServices.AddMasked` in Delphi 6's IDE and D6 Studio,
through `INTAServices.AddImage` in RAD Studio 11 and later: its list is a `TVirtualImageList` over an image collection,
and an image `AddMasked` gave it while the packages load came out blank (measured in RAD Studio 13: every expert's menu
item showed the same empty picture). `TKitSelfTest.CheckThemeSwitch` tests it in RAD Studio:
it switches the theme as a user does (Tools | Options, the IDE Style page, Save - the dialog driven from a timer) and
back, and checks the expert's views each time.

**A scheme of its own.** An expert may paint a window in colours of its own instead of the IDE's, in every IDE alike (the
AI harness's chat window: its `AiSetScheme`, `TAiScheme`). The kit holds the means, the expert its schemes: a `TKitScheme`
maps the system colours the kit paints with (`MapColor`: `clWindow`, `clBtnFace`, `clHighlight`, `clBtnShadow` ...), says
whether its ground is dark (`Dark`: the dark icons), gives a diff's grounds (`DiffColors`, which `KitDiffColors` asks),
its code font (`CodeFont`) and the colour it gave a control's own `Color` (`ControlColor`: a flat bar's ground, which RAD
Studio's IDE sets again as it themes a form). The expert names the scheme a control lies in through `KitSchemeOfProc` -
nil while it paints no window in one, so that the kit's painting asks nothing then - and gives its schemes again over a
form RAD Studio's theme was applied to again through `KitThemeAppliedProc`. The scheme does not follow the IDE's theme.
The kit's own drawing goes through `KitColor` as ever, and while it paints a control in a scheme, `KitColor` maps
through it: `KitSchemeMessage` enters the control's scheme (`KitEnterScheme`, `KitLeaveScheme`; `KitPaintScheme` the one
painted in now) for the messages that paint it - `WM_PAINT`, `WM_NCPAINT`, `WM_ERASEBKGND`, `WM_PRINTCLIENT`,
`WM_NCACTIVATE`, `CM_COLORCHANGED`, a custom draw's `CN_NOTIFY` - and for no other: a click that opens a dialog runs
outside it, so the dialog keeps the IDE's colours. Every `TKitWindowHook` goes through it, and so does `KitSplitGap`; an
expert's control that paints itself does too (the AI harness's `TAiBlockView`, `TAiNewTextBox`), never a scheme of its
own. The flat frame of `KitFlatFrame` is the view's chrome and stays in the IDE's colours round a control in a scheme,
as the frame of the bar's row it continues, and so does `TKitStatusLine`.
A scheme's code font reaches the kit's controls in the code font through `KitViewCodeFont` - the controls
`KitUseIdeFont` gives the code font -, when they are made and at the notice they follow the editor's font by
(`KitSendEditorOptions` sends it into a window whose scheme changed).
`KitBitmapIcons` takes a second pair of image lists for the bars that lie in a scheme, made in it (its dark icons),
while the other bars, the menus and the actions keep the IDE's; `KitBitmapImages`' `Scope` does the same for one list, again when RAD
Studio's theme changes. Popup menus stay the IDE's.

**A view's own status line.** `TKitStatusLine`, made in code (`alBottom`), is drawn exactly as D6 Studio's view status line
(its `UIDrawViewStatus`): the face colour, a flat line at its left, right and bottom (in D6 Studio only: the other IDEs'
docks frame the view themselves - `KitFrameView` leaves the body without a border there, and a view shows two lines
alone, the bar row's bottom under the tool bar and the status line's top edge), as high
as the font's text and 6 px (a pixel more where the capitals would lie a pixel nearer one line than the other), the
text's capitals in the middle of the room its line leaves - not its cell, whose internal leading and descent hold
little ink (`KitCapMetrics`, `KitCapsTextTop`, which the AI harness's block view centres its lines by too) -,
the text 4 px in from its sides, shortened in its middle - in the IDE's colours, in every IDE (in D6 Studio the dock's
strip, which shows text alone, stays empty for the view: `KitViewStatus`). At its right, links (`AddLink`): each an
action's caption in the line's text colour, grey while disabled, a grey dot (`KitDot`) between two, underlined with the hand under the
pointer, no hint, a click running the action; `Show` updates the links' actions at once; the actions updated as the VCL updates a control's
(`InitiateAction`); `DropMenu` drops a menu under a link. `Show` sets the text, `TextHint` its hint; `LowerCaseLinks` shows the links in lower case. The AI harness's
window has it; the Git expert's views may take it the same way.

## Rules

- The shared names begin with `Kit` (`KitFlatToolBar`, `TKitStatusLine`, `TKitStringBuilder` ...).
  Names without a prefix (`Utf8ToIde`, `EditorText`) stay as they were. Plain names would clash with
  the VCL's (`Forms.TWindowHook`).
- A change to a file here changes every expert: build and test them all, in Delphi 6's IDE, D6 Studio and RAD Studio's two IDEs.
- An include file may end its implementation with `initialization` / `finalization` (`KitUI.inc`
  ends the code font's watch and the theme's notifier). A unit that adds code of its own puts it before that include.
- Code that would appear in two experts goes here, not into a copy; code that only one expert uses goes into that
  expert's units, not here.
- Read an editor buffer with `EditorText` only. Delphi 6's edit reader takes its count as 16 bits: a
  read of 65536 characters returns nothing, one of 32768 returns 32768 whatever the text's length.
  `EditorText` reads 16384 at a time. D6 Studio's reader has no such limit, so only a test in Delphi$16's own IDE shows a mistake there.
- A window that shows a font or setting of the IDE takes a change at once when D6 Studio's notice
  comes (`KitIsEditorOptionsMessage`, sent to every window of the IDE when options are applied), and
  when it is made: the notice misses windows that do not exist (a hidden tab's). The kit gives its
  own controls the new font (`KitUseIdeFont`'s forms also on `WM_CREATE`; the AI harness's `TAiBlockView` also in
  `CreateWnd`); a view that measures with that font measures again in its own `WndProc`, which runs
  after the kit's hook, and when it is shown (the Git Diff view: its rows and columns; not in
  `CreateWnd`, where the list's window may be the one being made). Delphi 6's and RAD Studio's IDEs send no notice:
  there the kit sends the same one itself (`TCodeFontWatch`, started by `KitUseIdeFont` outside D6 Studio -
  `KitInD7Studio`): it looks at the editor's font once a second and sends the notice to every window of the IDE's
  thread when it changed, so every handler of the notice serves all three IDEs - never a handler of its own for them.
- Text or a mark on the window's ground in the accent colour goes through `KitInk` (`KitAccent` does): the colour
  where it stands out from the ground (WCAG's 3:1), else Windows' link colour (`clHotLight`), else the text colour -
  RAD Studio's light theme has a pale highlight.

