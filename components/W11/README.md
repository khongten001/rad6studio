# Windows 11 Components for Delphi 6

103 components that give a Delphi 6 program the look of a native Windows 11 application: the
window's Mica backdrop and title bar, light and dark themes that follow Windows, the accent colour,
and controls drawn as WinUI 3 draws them - buttons, menus, check boxes, toggle switches, text fields,
pickers, lists, trees, a data grid, a property grid, sliders, ratings, progress, a navigation pane,
tabs, breadcrumbs, a command bar, dialogs, teaching tips, charts, cards, settings cards, expanders,
scroll viewers, split views and info bars - the task bar's progress, buttons and jump list, and Windows' own
notifications.
They work in Win32 and Win64 programs, on Windows XP and later: Windows 11 shows them complete, earlier
versions without the backdrop (section 1).

They are ordinary windowed VCL controls (no XAML, nothing to deploy), painted with Direct2D
and DirectWrite - GDI+ where Windows lacks them - in antialiased shapes and grayscale-antialiased
text, crisp at every scale with per-monitor DPI.

![W11Demo, the components' gallery: its Overview page in the light theme](screenshot.png)

*The demo's Overview page (`demo\`), light theme: the title bar and the navigation pane, buttons, a toggle switch,
a check box, radio buttons, a text box, a combo box, a number box, a slider, a rating, progress, info badges, an info
bar, a selector bar, filter chips, a person picture, a radial gauge, a chart, a stepper and a pager.*

Contents:

1. [Requirements](#1-requirements)
2. [Building and installing](#2-building-and-installing)
3. [Using the components](#3-using-the-components)
4. [The components](#4-the-components)
5. [Themes, colours and text](#5-themes-colours-and-text)
6. [The backdrop and the title bar](#6-the-backdrop-and-the-title-bar)
7. [How it is built](#7-how-it-is-built)
8. [Writing controls of your own](#8-writing-controls-of-your-own)
9. [Limits](#9-limits)

---

## 1. Requirements

* **Delphi 6 patched with the modernized RTL/VCL** (D6 Studio's Setup, or `patch.ps1` of its patch:
  see `MODERNIZATION.md`). The components use units the patch adds - `DwmApi`, `ShellScaling`,
  `Utf8Mode` - and its per-monitor DPI scaling of the VCL. A stock Delphi 6 cannot compile them.
* **For Win64 programs: RAD Studio's dcc64** (Delphi XE2 or later, a licensed edition that compiles from the command
  line), with which D6 Studio builds Win64 programs. The run-time package compiles with it too, against RAD Studio's
  RTL and VCL and the modernized units it lacks (`DwmApi`, `ShellScaling`, `WindowsEx` ...: the patch's `Source`).
* **Windows 11** for everything; Windows 10 shows the controls and the themes but no backdrop and
  no rounded window corners (the attributes are simply refused). Direct2D and DirectWrite, which
  draw the controls, are part of Windows 7 and later (Vista with its Platform Update); without them
  the controls draw with GDI+, part of every Windows since XP (section 7, "Drawing engines"). They run on Windows
  XP, Vista, 7 and 8 as well, without the backdrop: where Windows has no icon font (before
  Windows 10) the icons are drawn as shapes of the same design (section 7, "Icons without an icon font"), and where
  DWM does not compose the window (XP; Vista and 7 without Aero) `ExtendTitleBar` leaves Windows' own title bar in
  place (section 6). Build such a program for Windows XP (D6 Studio's *Target Windows: XP or later*).
* A program built with them should carry the modern manifest - `ModernManUtf8` (or `ModernMan`)
  first in its `uses` clause, or D6 Studio's default manifest - for Common Controls 6 (the text
  fields' placeholder), per-monitor DPI awareness, and the layered windows of the VCL's own controls
  on a backdrop (Windows 8 and later; section 6).

## 2. Building and installing

The source lies in this folder:

| File | What it is |
|---|---|
| `W11Components.dpk` | the run-time package: every unit below except `W11Reg`; for Win32 (Delphi 6) and Win64 (RAD Studio's dcc64) - `W11Components60.bpl` for Delphi 6, `W11Components370.bpl` for RAD Studio 37 ... (below) |
| `dclW11Components.dpk` | the design-time package: `W11Reg` (palette pages, editors); requires `W11Components` - `dclW11Components60.bpl`, `dclW11Components370.bpl` ... |
| `W11Reg.dcr` | the palette bitmaps: a 24 x 24 bitmap per component, drawn from the icon font |
| `demo\` | W11Demo, the gallery (section 3) |

**D6 Studio's Setup installs them** (its Components page, *Windows 11 components*, on by default):
`W11Components60.bpl`, its `W11Components.dcp` and `dclW11Components60.bpl` in Delphi 6's
`Projects\Bpl`, the design-time package added to Delphi 6's installed packages; the units' `.dcu`
files in Delphi 6's `Components\W11`, which Setup adds to Delphi 6's library path; and the demo in
Delphi 6's `Demos\W11Demo`. The four palette pages are there at the next start of D6 Studio or
Delphi 6, and programs compile against the components with or without run-time packages. Leaving
them out of a later update, or uninstalling D6 Studio, takes all of it out again.

**Each IDE's packages have a file name of their own**: Delphi 6's end in `60` (`W11Components60.bpl`,
`dclW11Components60.bpl`), RAD Studio's in its version (`W11Components370.bpl` for RAD Studio 37), set by
`{$LIBSUFFIX}` in the `.dpk` files. Every IDE's package folder lies on the `PATH`, where a design package finds the
run-time package it requires by name: with one name for all, Delphi 6's IDE could load RAD Studio's build and stop
with *Entry Point Not Found*. The `.dcp` files keep the packages' names, so a package that `requires W11Components`
needs no change. A program built with run-time packages ships `W11Components60.bpl`.

For Win64 programs Setup installs the run-time package built by RAD Studio's dcc64 as well: `W11Components60.bpl`
and `W11Components.dcp` in Delphi 6's `Projects\Bpl\Win64` - D6 Studio's folder of Win64 packages - and the units
in `Components\W11\Win64`, which every Win64 build of D6 Studio finds, as it finds the modernized RTL/VCL's units.
A `.dcu` is bound to the compiler that made it: these suit the RAD Studio version Setup was built with. With another
version, build the package yourself (below). The design-time package stays Win32 only: the IDE is a 32-bit program.

To build them yourself, open the two `.dpk` files in D6 Studio or Delphi 6 and compile them (**Project |
Compile**), the run-time package first: the design-time package needs its `W11Components.dcp`. By
default Delphi 6 puts the `.bpl` and `.dcp` files into its `Projects\Bpl` and the `.dcu` files
beside the sources (**Project | Options | Directories/Conditionals** changes that).

To install what you built (Setup does it for its own build):

1. Copy `W11Components60.bpl` into a folder on the `PATH` - Delphi 6's `Projects\Bpl` is the usual one -
   so that the IDE and the programs built with run-time packages find it.
2. **Component | Install Packages | Add...** and choose `dclW11Components60.bpl`. The pages
   **W11 Input**, **W11 Collections**, **W11 Status** and **W11 Layout** appear in the Components view (D6 Studio) or
   the palette (Delphi 6).
3. Add this folder (or the folder of the `.dcu` files) to **Tools | Environment Options | Library |
   Library path**, so that programs compile against the units.

A program can also take the units without the packages: add this folder to the project's search
path, as the demo does.

For Win64, compile `W11Components.dpk` with dcc64: the unit scopes
`System;System.Win;Winapi;Vcl;Vcl.Imaging`, and the folder of the modernized units RAD Studio lacks (`DwmApi`,
`ShellScaling`, `ShLwApi`, `Utf8Mode`, `WindowsEx` from the patch's `Source\Rtl\Win`) on its unit path. Compile a
copy of the sources without the `.cfg` files Delphi 6 writes beside them: dcc64 reads them, and they name Delphi 6's `Lib`. The demo builds for Win64 the same way. For D6 Studio's Win64 programs, define `W11_DELPHI6`, which gives `W11Components60.bpl`, the name D6 Studio's Setup installs; without it RAD Studio's suffix.

## 3. Using the components

The quickest way in is the demo, `demo\` (`W11Demo.dpr`): a gallery with a page for every
group of controls, light and dark, the accent colour and the backdrop switchable at run time.

A Windows 11 form, step by step:

1. Drop a **TW11Window** on the form. At run time the form gets the Mica backdrop and a title bar
   in the theme's mode. Dropped in the designer it also gives the form the Windows 11 text font.
2. Set `ExtendTitleBar` to `True` and drop a **TW11TitleBar** (it aligns to the top): the form's
   client area then reaches into the title bar, Windows still draws the caption buttons, and the
   title bar shows the icon and the caption.
3. Drop a **TW11NavigationView** (it aligns to the left) and a **TW11Card** with `Align = alClient`
   and `Surface = sfLayer` for the content.
4. For every page, put a TW11Card (`Surface = sfTransparent`, `ShowBorder = False`,
   `Align = alClient`) in the content card, add an item to the navigation view and set the item's
   `Page` to it. Selecting an item shows its page and hides the others - in the designer too: click
   an item to design its page.
5. Put the controls on the pages - inside cards (`sfCard`) to group them, as Windows' Settings does.
6. Optionally drop a **TW11Theme** to give the program a mode (light, dark), an accent colour or a
   drawing engine of its own.

Use **TW11TextBlock** for text in the Windows 11 type ramp. The VCL's own controls (`TLabel`,
`TButton`, `TEdit` ...) work on a form with a backdrop too, in Windows' own look: TW11Window composes
them with it (see [section 6](#6-the-backdrop-and-the-title-bar)).

## 4. The components

The palette has four pages, by role: **W11 Input** (the subsections Basic input, Text, Date and
time), **W11 Collections** (Collections, Navigation, and the menu bar and popup menu of Dialogs and
menus), **W11 Status** (Status, the dialogs, tip and flyout of Dialogs and menus, Charts) and
**W11 Layout** (Window, Layout, Icons). Properties common to the controls: `Align`,
`Anchors`, `Constraints`, `Enabled`, `Hint`, `ShowHint`, `PopupMenu`, `Visible` and the mouse
events; the focusable ones add `TabOrder` / `TabStop`. **`SystemFont`** (default `True`) draws the
text in the Windows 11 type ramp; set it to `False` to use the control's `Font` instead, whose
height then is the body text's.

### Window

| Component | What it does | Main properties and events |
|---|---|---|
| **TW11Window** | the form's backdrop, title bar mode, corners and colours; one per form, non-visual | `Backdrop` (`wbNone`, `wbMica`, `wbMicaAlt`, `wbAcrylic`), `ExtendTitleBar`, `AccentTitleBar` (`atIgnore`, `atFollow`), `TitleBarHeight`, `Corners`, `CaptionColor`, `CaptionTextColor`, `BorderColor`, `ThemeBackground`, `ComposeStandardControls` (the VCL's own controls composed with the backdrop: section 6); `BackdropActive`, `Composer` at run time |
| **TW11TitleBar** | the title bar of a form whose TW11Window extends into it: icon, title, subtitle; holds controls (a search box); where it shows nothing it moves the window | `Caption` (empty: the form's), `Subtitle`, `ShowIcon`, `Padding` |
| **TW11Theme** | the program's theme mode, accent colour and drawing engine; non-visual | `Mode` (`tmSystem`, `tmLight`, `tmDark`), `AccentColor` (`clDefault`: Windows'), `RenderEngine` (`reAuto`, `reGdiPlus`, `reDirect2D`), `OnChange`, `OnCustomizePalette` |
| **TW11TaskbarProgress** | the progress and an overlay icon on the program's task bar button (`ITaskbarList3`); non-visual | `State` (`tpsNone`, `tpsIndeterminate`, `tpsNormal`, `tpsError`, `tpsPaused`), `Position`, `Max`, `OverlayIcon` (a glyph), `OverlayDescription` |
| **TW11TrayIcon** | an icon in the notification area with a hint, a menu and balloons; non-visual | `Visible`, `Icon` (empty: the program's), `Hint`, `PopupMenu` (a `TW11PopupMenu` shows as a Windows 11 menu), `MinimizeToTray`, `ShowBalloon`, `OnClick`, `OnDblClick`, `OnBalloonClick`, `OnBalloonClosed` |
| **TW11ThumbnailButtons** | up to seven buttons under the task bar thumbnail (play, pause, next ...): icon-font glyphs in the task bar's colour, tooltips, disabled or hidden ones; non-visual | `Buttons` (`Icon`, `Hint`, `Enabled`, `Visible`, `DismissOnClick`, `Tag`, `OnClick`), `OnButtonClick`; `Apply` |
| **TW11JumpList** | the program's jump list on the task bar and the Start menu: tasks (command lines of the program, separators), categories of one's own, the Recent / Frequent files Windows keeps; non-visual | `Tasks` (`Title`, `Arguments`, `Description`, `Path`, `IconFile`, `IconIndex`, `Separator`), `Categories` (`Title`, `Items`), `ShowRecent`, `ShowFrequent`, `AppUserModelID`, `AutoApply`; `Apply`, `Clear`, `AddToRecent` |

### Basic input

| Component | Main properties and events |
|---|---|
| **TW11Button** | `Caption`, `Icon`, `Kind` (`bkStandard`, `bkAccent`, `bkSubtle`, `bkHyperlink`), `ModalResult`, `Default` (Enter; shows as an accent button), `Cancel` (Esc), `Action`, `OnClick` |
| **TW11DropDownButton** | a button that drops `DropDownMenu` (any `TPopupMenu`) as a Windows 11 menu; `Caption`, `Icon`, `Kind`; Alt+Down / F4 drop it too |
| **TW11SplitButton** | the main part clicks (`OnClick`, `Action`), the part with the chevron drops `DropDownMenu` |
| **TW11ToggleButton** | a button that stays down - an accent button while `Checked`; `OnChange` |
| **TW11CheckBox** | `Caption`, `Checked`, `State`, `AllowGrayed`, `OnChange`, `OnClick` |
| **TW11RadioButton** | `Caption`, `Checked`, `GroupIndex` (one checked per parent and group), `OnChange` |
| **TW11ToggleSwitch** | `Caption`, `IsOn`, `OnText` / `OffText` (shown instead of the caption), `OnChange` |
| **TW11Slider** | `Min`, `Max`, `Position`, `Orientation` (`orHorizontal`, `orVertical`), `SmallChange`, `LargeChange`, `TickFrequency`, `OnChange` |
| **TW11RangeSelector** | two thumbs: `RangeStart` and `RangeEnd` between `Min` and `Max`, the track between them in the accent colour; `Orientation`, `TickFrequency`, `OnChange`; Shift + arrows move the second thumb |
| **TW11RadioButtons** | a `Header` and its `Items` as radio buttons, one checked (`ItemIndex`), in `MaxColumns` columns filled top to bottom; the arrow keys move the check; `OnChange` |
| **TW11ColorPicker** | WinUI's ColorPicker: a spectrum (a saturation / value square with a hue slider, or a hue ring around the square), an alpha slider, a preview (new above, previous below), a hex box and RGB or HSV number boxes; `Color`, `Alpha`, `ColorSpectrumShape` (`csBox`, `csRing`), `ColorModel` (`cmRGB`, `cmHSV`), `IsAlphaEnabled`, `IsColorPreviewVisible`, `IsHexInputVisible`, `IsColorChannelTextInputVisible`, `OnColorChanged`; arrows, Page Up / Down |
| **TW11ColorPickerButton** | a field with a swatch and the colour's name that drops the spectrum, sliders and preview; `Color`, `Alpha`, `ColorSpectrumShape`, `IsAlphaEnabled`, `Header`, `OnColorChanged` |
| **TW11ColorSwatches** | a grid of preset colours that wraps at its width, the chosen one ringed: Windows' 48 accent colours, or `Colors` (a colour a line: `#RRGGBB`, a VCL name, a number); the + at the end opens the colour flyout for a colour of one's own, kept in `CustomColors` after the presets; `Color` (`clNone`: none), `CellSize`, `Spacing` (96 DPI), `ShowCustomButton`, `AutoSize` (the height fitted to the rows), `OnChange`; the arrows choose, Home, End, Space or Enter on the + opens the flyout |
| **TW11DropArea** | a dashed zone for files dragged from Explorer, highlighted while files it takes are over it, with a Browse button: `Caption`, `Description`, `Icon`, `Filter` (`*.png;*.jpg`), `Multiple`, `ShowBrowse`, `BrowseCaption`, `OnFilesDropped`; `Browse` |
| **TW11SampleChip** | the worked example of [Writing controls of your own](#8-writing-controls-of-your-own) (unit `W11Sample`, read it beside the chapter): a chip a click chooses and clears, with an optional icon and a close button that hides it; `Caption`, `Icon`, `Checked`, `Checkable`, `ShowClose`, `Padding` (pixels at the control's DPI), `AutoSize`, `OnChange`, `OnClose` (may keep it); Space / Enter choose, Delete / Backspace close |
| **TW11RatingControl** | stars: `MaxRating`, `Value` (the mouse previews, a click sets it), `IsClearEnabled` (the same value again clears it), `IsReadOnly`, `PlaceholderValue` (greyed while there is no value), `Caption` after the stars, `OnChange` |

### Text

| Component | Main properties and events |
|---|---|
| **TW11TextBlock** | `Caption`, `TextStyle` (`txCaption`, `txBody`, `txBodyStrong`, `txBodyLarge`, `txSubtitle`, `txTitle`, `txTitleLarge`, `txDisplay`), `Foreground` (`tcPrimary`, `tcSecondary`, `tcTertiary`, `tcDisabled`, `tcAccent`, `tcOnAccent`), `Alignment`, `Layout`, `WordWrap`, `AutoSize` |
| **TW11TextBox** | `Text`, `Header` (a caption above the field), `PlaceholderText`, `ReadOnly`, `MaxLength`, `OnChange`; a clear button while it has text and the focus |
| **TW11PasswordBox** | `Password`, `Header`, `PlaceholderText`, `MaxLength`, `OnChange`; a reveal button |
| **TW11NumberBox** | `Value`, `Minimum`, `Maximum`, `SmallChange`, `Decimals`, `Header`, `OnChange` (with a new value); up / down buttons, the arrow and page keys, the wheel; checked and formatted when the field is left |
| **TW11MaskedTextBox** | a text box with an input mask (`0` / `9` a digit, `L` / `l` a letter, `A` / `a` a letter or digit - required / optional -, `\x` and other characters literals: `(000) 000-0000`): the literals and `PromptChar` in the empty slots shown, only keys a slot takes accepted, a typed literal moves past itself, Backspace / Delete keep the literals, a paste fills slots; `EditMask`, `Text` (the typed characters), `TextWithLiterals`, `IsComplete`, `PromptChar`, `Header`, `PlaceholderText`, `ReadOnly`, `OnChange` |
| **TW11TextArea** | WinUI's TextBox with several lines: word wrap, Windows 11's overlay scroll bar beside the text, the placeholder while it is empty; `Lines`, `Text`, `WordWrap`, `Header`, `PlaceholderText`, `ReadOnly`, `MaxLength`, `OnChange`; Enter starts a line, Tab moves on |
| **TW11AutoSuggestBox** | a text box that suggests as one types: `Suggestions` (filtered by what is typed when `AutoFilter`, else as `OnTextChanged` leaves them), `QueryIcon` (a button at the right), `OnQuerySubmitted` (Enter, the button, or a chosen suggestion, with its index), `OnSuggestionChosen` |
| **TW11SearchBox** | the search field of a program (in its title bar, over a list): an auto-suggest box whose `ShortCut` (Ctrl+E by default) gives it the focus from anywhere in its form - while that form is active it comes before the form's own shortcuts, a menu item's or an action's of the same keys too -, shown as a key cap at its right while it is empty (`ShowShortCut`); Esc clears it; Enter with no suggestion marked submits the best match - the suggestion equal to the text, else the first that matches (`SubmitFirstMatch`); `Suggestions`, `AutoFilter`, `QueryIcon`, `PlaceholderText` ("Search"), `OnQuerySubmitted`, `OnSuggestionChosen`, `OnTextChanged`; `Activate` |
| **TW11TokenizingTextBox** | entries become removable chips (tags, recipients) in rows that wrap; suggestions as one types, without the chips already there; grows with its rows: `Tokens`, `TokenDelimiter`, `MaxTokens`, `Suggestions`, `AutoFilter`, `Header`, `PlaceholderText` (while there is no chip), `OnTokenAdding` (may change or refuse), `OnTokenRemoved`, `OnChange`; Backspace / Left at the start select the last chip, Left / Right move, Backspace / Delete remove |
| **TW11EditableComboBox** | WinUI's editable ComboBox: a text field whose chevron (Alt+Down, F4) drops every item, the current one marked; typing filters them, and the text may be any value; `Items`, `ItemIndex` (the item whose text is `Text`, -1 for another), `Text`, `AutoFilter`, `Header`, `PlaceholderText`, `OnChange`, `OnTextSubmitted` (Enter: the text and the item's index); `DropDown` |
| **TW11HotkeyBox** | a shortcut recorder: a key combination pressed while it has the focus becomes its `ShortCut`, shown as key caps (Ctrl, Alt, Shift, the key); the modifiers held show at once; Backspace or Delete alone clear it, Tab / Esc / Enter alone keep their meaning (recorded with Ctrl or Alt), a clear button; `ShortCut`, `ShortCutText`, `Header`, `PlaceholderText`, `OnChange` |
| **TW11ComboBox** | `Items`, `ItemIndex`, `Header`, `PlaceholderText`, `DropDownCount`, `OnChange`; `Text`, `DropDown`, `CloseUp` |
| **TW11FontPicker** | a field that drops the installed fonts, each name drawn in its own face (a symbol font's in the body font); typing filters them, Enter takes one, Up / Down step through them while it is closed; the value shows in its own face; `FontName`, `Header`, `PlaceholderText`, `DropDownCount`, `OnChange`; `W11InstalledFonts` lists them |

### Date and time

| Component | What it does | Main properties and events |
|---|---|---|
| **TW11CalendarView** | a month calendar: arrows for the previous / next page, today in the accent colour, the selected day ringed; a click on the title shows the months of the year, again the years of the decade | `Date`, `MinDate`, `MaxDate` (0: no bound), `FirstDayOfWeek` (`fdLocale` ...), `OnChange`; arrows, Page Up / Down, Home / End, Enter, the wheel |
| **TW11CalendarDatePicker** | a field that drops a calendar | `Date` (0: none), `DateFormat` (Windows' date picture, e.g. `dd MMMM yyyy`; empty: the user's short date), `MinDate`, `MaxDate`, `FirstDayOfWeek`, `Header`, `PlaceholderText`, `OnChange`; `DropDown`, `CloseUp` |
| **TW11DateRangePicker** | a field showing "start – end" that drops a calendar: the first day clicked starts the range, the second ends it; the days between drawn as a band, the ends in the accent colour, a preview to the day under the mouse | `StartDate`, `EndDate`, `SetRange`, `DayCount`, `DateFormat`, `MinDate`, `MaxDate`, `FirstDayOfWeek`, `Header`, `PlaceholderText`, `OnChange` |
| **TW11TimePicker** | a time in segments; its flyout has looping columns (hours, minutes, AM/PM) with accept and dismiss buttons | `Time`, `ClockIdentifier` (`ciLocale`, `ci12Hour`, `ci24Hour`), `MinuteIncrement`, `Header`, `OnChange` |
| **TW11DurationPicker** | a duration in segments (`1 h`, `05 min`, `30 s`); its flyout has a looping column for each, with accept and dismiss buttons | `Duration` (seconds), `ShowHours`, `ShowSeconds`, `MaxHours`, `MinuteIncrement`, `Header`, `OnChange` |

Day and month names, the first day of the week, the 12 / 24-hour clock and the date format are the
user's locale's (read through Windows' Unicode calls, right in UTF-8 mode too).

### Collections

| Component | What it does | Main properties and events |
|---|---|---|
| **TW11ListView** | a scrolling list of items (icon, caption, a description line, badge); the selected row with the accent pill, check boxes in multiple selection; Windows 11's overlay scroll bar | `Items` (TW11Item: `Caption`, `Description`, `Icon`, `Badge`, `Enabled`, `Visible`, `Tag`, `OnClick`), `ItemIndex`, `SelectionMode` (`smNone`, `smSingle`, `smMultiple`), `Selected[]`, `SelectedCount`, `SelectAll`, `ClearSelection`, `ItemHeight` (0: one or two lines), `EmptyText`, `OnChange`, `OnItemClick`, `OnDblClick`, `OnPaintItem` (rows of one's own) |
| **TW11GridView** | the items as tiles in lines that wrap to the width: the picture (`Pictures`) or the icon over the caption and description; the selected tile in an accent border, a check in the corner in multiple selection; the overlay scroll bar | `Items`, `Pictures`, `ItemIndex`, `SelectionMode`, `Selected[]`, `TileWidth`, `TileHeight`, `Spacing` (96 DPI), `EmptyText`, `OnChange`, `OnItemClick`, `OnPaintItem` |
| **TW11FlipView** | one item at a time: its picture covering the view with its caption on a band, else its icon and texts; arrows at the sides under the mouse, a slide between items, pips | `Items`, `Pictures`, `ItemIndex`, `ShowPips`, `OnChange`, `OnPaintItem`; `Next`, `Previous`; arrows, Home, End, the wheel |
| **TW11DataGrid** | a data grid: a header that sorts (click) and sizes columns (drag an edge), rows with the current row's pill, alternate rows and grid lines if wanted, both overlay scroll bars, a cell edited in place (F2, Enter, a double click or typing; Enter commits, Esc cancels) | `Columns` (`Caption`, `Width`, `Alignment`, `ReadOnly`), `RowCount`, `Cells[]`, `AddRow`, `DeleteRow`, `Clear`, `RowHeight`, `HeaderHeight`, `GridLines`, `AlternatingRows`, `ReadOnly`, `SortBy`, `OnGetCellText` / `OnSetCellText` (a virtual grid), `OnCellEdited`, `OnSelectCell`, `OnSort` |
| **TW11TreeView** | a tree: chevrons that open and close, indentation, icons, the selected node with the pill; the overlay scroll bar | `Lines` (one node a line, its level by tabs or two spaces, an icon after a bar: `Folder\|Folder`), `Nodes` (`Add`, `Insert`, `Delete`, `Clear`, `BeginUpdate` / `EndUpdate`), `Selected`, `FullExpand`, `FullCollapse`, `MakeVisible`, `ItemHeight`, `EmptyText`, `OnChange`, `OnExpanding`, `OnCollapsing` (may refuse), `OnNodeClick`, `OnDblClick` |
| **TW11TreeList** | a tree with columns: the data grid's header (a click sorts through `OnSort`, a drag of an edge sizes a column) over the tree view's nodes - chevrons, indent and icon in the first column, the other columns' texts beside them; the selected row's pill, both overlay scroll bars (Shift and the wheel scroll the columns) | `Columns` (`Caption`, `Width`, `Alignment`), `Lines` (`Name\|Icon\|Cell 1\|Cell 2`, the level by tabs), `Nodes`, `Cells[Node, Col]`, `Selected`, `HeaderHeight`, `ItemHeight`, `EmptyText`, `OnGetCellText` (a tree over data of one's own), `OnSort`, `OnChange`, `OnExpanding` / `OnCollapsing`, `OnNodeClick`; `FullExpand`, `SortBy` |
| **TW11PropertyGrid** | properties by category, in the style of Windows' Settings: category headers that close and open, a name and a value a row, the selected property's description at the foot; a value is edited in place by the Windows 11 control of its kind (a text box, a number box, a combo box, a colour button, a date picker), a boolean toggles; the values may live elsewhere | `Properties` (`Category`, `Name`, `Kind`: `pkText`, `pkNumber`, `pkBoolean`, `pkChoice`, `pkColor`, `pkDate`; `Value` as text - numbers with a point, dates as `yyyy-mm-dd`, colours as `#RRGGBB` or a VCL name -, `Choices`, `ReadOnly`, `Hint` (the description), `Minimum`, `Maximum`, `Decimals`, `Tag`), `Values[Name]`, `Selected`, `NameWidth` (0: two fifths of the row), `ShowDescription`, `DescriptionHeight`, `EmptyText`, `OnGetValue` / `OnSetValue` (values kept elsewhere; may refuse one), `OnChange`, `OnSelectionChanged`; `BeginEdit`, `EndEdit`, `ExpandAll`, `CollapseAll`; arrows, Home, End, Page Up / Down, Left / Right close and open a category, Enter or F2 edit (in the editor Enter keeps the value, Esc puts the old one back), Enter or Space toggle a boolean |
| **TW11Timeline** | dated events grouped by day under headings, newest first: a line down the left through a marker per event (its icon in a circle, or a dot, in its severity's colour), the title, the time at the right, the text that wraps; the overlay scroll bar | `Items` (`Date`, `Title`, `Text`, `Icon`, `Severity`), `Order` (`toNewestFirst`, `toOldestFirst`, `toAsListed`), `ShowTime`, `EmptyText`, `OnItemClick`; `ScrollToItem`; arrows, Home, End, Enter |

The list, grid and flip views take a picture per item from `Pictures` (matched by index). Keys: arrows, Home, End, Page Up / Down; Space or Enter clicks the focused row (toggles it in
multiple selection), Shift selects a range, Ctrl+A selects all; in the tree Right opens a node or
goes to its first child, Left closes it or goes to its parent. The nodes a tree or a tree list makes
in code are not written back to `Lines`.

### Navigation

The items controls share their items (**TW11Item**: `Caption`, `Description`, `Icon`, `Badge`, `Hint`,
`Enabled`, `Visible`, `Separator`, `Group`, `Page`, `Tag`, `OnClick`), `ItemIndex`, `OnChange` and
`OnItemClick`. Double click one in the designer for the items editor; its menu also has **Add
Item**. An item's `Page` (any control) shows while the item is selected.

| Component | What it does | Its own properties and events |
|---|---|---|
| **TW11NavigationView** | the pane at the left: a menu button that opens and compacts it, the items with an accent pill on the selected one and their badges; items of `Group = igSecondary` (Settings) sit at the bottom; the others scroll (the wheel, the overlay bar, the keys) when they do not fit | `Caption` (the pane's title), `Expanded`, `OpenPaneWidth`, `CompactPaneWidth`, `ShowMenuButton`, `OnPaneChanged` |
| **TW11TabView** | tabs; the selected one joins the content under it; close buttons, an add button | `CanCloseTabs`, `ShowAddButton`, `TabMinWidth`, `TabMaxWidth`, `OnAddTab`, `OnCloseTab` (may refuse; the page is not freed) |
| **TW11BreadcrumbBar** | the items as a path, chevrons between them, the last the current place; those that do not fit in a "..." menu | `TextStyle`, `OnItemClick`; `TrimAfter(Index)` |
| **TW11SelectorBar** | text (and icons) in a row, the selected one underlined by a pill that slides to it | `ItemIndex`, `OnChange` |
| **TW11Segmented** | the items joined in one track, the selected one raised on it | `ItemIndex`, `OnChange` |
| **TW11CommandBar** | commands with icons and labels; those that do not fit, and those of `Group = igSecondary`, in the **More** menu | `ShowLabels` |
| **TW11Pager** | WinUI's PagerControl: first / previous, the pages as numbers with ellipses round the current one (or a number box or combo box between "Page" and "of N"), next / last | `NumberOfPages`, `SelectedPageIndex`, `DisplayMode` (`pdButtonPanel`, `pdNumberBox`, `pdComboBox`), `ButtonVisibility` (`pvVisible`, `pvHiddenOnEdge`, `pvHidden`), `ShowFirstLast`, `PrefixText`, `SuffixText` (`%d`: the pages), `OnChange`; `First`, `Previous`, `Next`, `Last`; arrows, Page Up / Down, Home, End |
| **TW11ChipGroup** | chips that toggle - one chosen, several (with a check mark) or none (action chips) - in rows that wrap, the height fitted to them | `Items`, `SelectionMode` (`smNone`, `smSingle`, `smMultiple`), `ItemIndex`, `Selected[]`, `SelectAll`, `ClearSelection`, `SelectedCount`, `AutoSize`, `OnChange`, `OnItemClick` |
| **TW11Stepper** | a wizard's steps in a row: done (a check), current (accent, haloed), to come; captions and descriptions under them, connectors that fill as steps are done; an item's `Page` shows while its step is current | `Items`, `StepIndex`, `StepClick` (`scNone`, `scCompleted`, `scAll`), `OnChange`; `Next`, `Previous` |
| **TW11TabbedCommandBar** | tabs (Home, Insert, View ...) over a command bar on a layer: each tab its own commands, the overflow in the More menu | `Tabs` (`Caption`, `Icon`, `Items`), `TabIndex`, `ShowLabels`, `Surface`, `OnItemClick` (the tab's own item), `OnTabChange` |
| **TW11CommandPalette** | a Ctrl+Shift+P pop-up at the top of the form: a search box over the form's actions and main menu items (or `ActionList` / `Menu`) and `Items`, filtered as one types by fuzzy matching (letters in order, word starts first, the matches marked), shortcut text and path at the right, the commands run lately first; Up / Down / Page keys move, Enter runs, Esc or a click outside closes; non-visual | `ShortCut`, `ActionList`, `Menu`, `Items`, `MaxRecent`, `VisibleRows`, `Width`, `PlaceholderText`, `OnFilter` (leave out or change a command), `OnExecute` (may handle it), `OnClosed`; `Execute`, `Close` |
| **TW11PipsPager** | a dot per page (at most `MaxVisiblePips`, the row moving with the selection), previous / next buttons | `NumberOfPages`, `SelectedPageIndex`, `MaxVisiblePips`, `ButtonVisibility` (`pbVisible`, `pbVisibleOnHover`, `pbCollapsed`), `OnChange` |

### Status

| Component | What it does | Main properties and events |
|---|---|---|
| **TW11ProgressBar** | a line | `Min`, `Max`, `Position`, `Indeterminate`, `ProgressState` (`wpNormal`, `wpPaused`, `wpError`) |
| **TW11ProgressRing** | the same, as a ring | the same |
| **TW11InfoBar** | a message bar | `Severity` (`isInformational`, `isSuccess`, `isWarning`, `isError`), `Title`, `Message`, `ActionCaption` + `OnAction`, `Closable` + `OnClose`; `Close` |
| **TW11InfoBadge** | a dot or a count | `Value` (`W11BadgeDot` = 0, a count, `W11BadgeNone` = -1), `Severity` (`bsAttention`, `bsInformational`, `bsSuccess`, `bsCaution`, `bsCritical`); sizes itself |
| **TW11PersonPicture** | a round picture, else initials, else a contact glyph | `Picture`, `DisplayName` (its initials), `Initials`, `Badge` |
| **TW11StatusBar** | panels at the foot of a window, as in Notepad: a line above, caption-size text, dividers; a panel holds text and an icon, a progress bar, or a control placed on the bar | `Panels` (`Style`: `spText`, `spProgress`, `spControl`; `Text`, `Icon`, `Alignment`, `Width`, `AutoSize`, `Spring`, `Control`, `Position`, `Max`, `Indeterminate`, `Hint`), `SimplePanel`, `SimpleText`, `ShowSeparators`, `ShowTopLine`, `OnPanelClick` |
| **TW11Notification** | notices that slide in at a corner of the form, stack and close themselves (an info bar each); non-visual | `Title`, `Message`, `Severity`, `Icon`, `ActionCaption` + `OnAction`, `Duration` (0: until closed), `Position`, `MaxVisible`, `BarWidth`, `OnClosed`; `Show`, `ShowNotice` |
| **TW11SystemNotification** | Windows' own notifications (toasts) that pop up at the corner of the screen and stay in Notification Center: texts, pictures, up to five buttons, a text box or a choice, a progress bar updated in place, sounds and scenarios (reminder, alarm, call, urgent); the events come on the main thread while the program runs; before Windows 10 a balloon of the notification area instead; non-visual | `Title`, `Message`, `Detail`, `Attribution`, `LogoFile` (`LogoCircle`), `HeroImageFile`, `ImageFile`, `Arguments`, `Buttons` (`Caption`, `Arguments`, `ImageFile`, `NextToInput`, `Tag`, `OnClick`), `Input` (`tinNone`, `tinText`, `tinChoice`), `InputTitle`, `InputPlaceholder`, `Choices`, `DefaultChoice`, `Progress` (`Visible`, `Title`, `Value` - -1: indeterminate -, `ValueText`, `Status`), `Scenario`, `Sound`, `LongDuration`, `SuppressPopup`, `ExpiresAfter`, `Tag`, `Group`, `AppUserModelID`, `AppName`, `AppIconFile`, `ActivateOnClick`, `FallbackToBalloon`, `TrayIcon`, `OnClick`, `OnButtonClick`, `OnDismissed`, `OnFailed`; `Show`, `Hide`, `Remove`, `ClearAll`, `UpdateProgress`, `Setting`, `UnregisterApp`, `Supported` |
| **TW11Skeleton** | placeholder shapes with a shimmer that sweeps over them while content loads | `Kind` (`skText`, `skRectangle`, `skCircle`, `skListRows`), `Lines`, `Animate` |
| **TW11BusyOverlay** | covers a control (or the form's client area) while work runs: what it covers dimmed, a card with a progress ring, a message and an optional Cancel button; the mouse and the keyboard stay off the covered controls; non-visual | `Target`, `Message`, `Progress` (-1: turning, 0 .. 100), `ShowCancel`, `CancelCaption`, `OnCancel` (Esc too); `Show`, `Hide`, `Active` |
| **TW11EmptyState** | the "nothing here yet" view: a large glyph, a title, a line of text that wraps and an action button, centred | `Icon`, `Title`, `Text`, `ActionCaption` (empty: no button), `OnAction` (a click, Enter, Space) |

### Dialogs and menus

| Component | What it does | Main properties and events |
|---|---|---|
| **TW11ContentDialog** | Windows 11's modal dialog over the dimmed window: a title, a message or a content of one's own (a card designed on the form), up to three buttons; non-visual | `Title`, `Text`, `Content`, `PrimaryButtonText`, `SecondaryButtonText`, `CloseButtonText`, `DefaultButton`, `Execute` (`drNone`, `drPrimary`, `drSecondary`), `OnPrimaryButtonClick` / `OnSecondaryButtonClick` (may keep it open); `W11MessageDialog` makes one in a call |
| **TW11TeachingTip** | a tip that points at a control: title, subtitle, icon, action and close buttons; non-visual | `Target`, `Title`, `Subtitle`, `Icon`, `ActionButtonText`, `CloseButtonText`, `PreferredPlacement`, `IsLightDismissEnabled`, `Show` / `Hide`, `OnActionButtonClick`, `OnClosed` |
| **TW11Flyout** | a light-dismiss flyout at a control, holding a control designed on the form (a card) as its content; non-visual | `Content`, `Target`, `Placement`, `IsLightDismissEnabled`, `ShowAt`, `Hide`, `IsOpen`, `OnOpening`, `OnOpened`, `OnClosed` |
| **TW11MenuBar** | WinUI's MenuBar: the items of `Menu` (a `TMainMenu`, edited in the menu designer) in a row, each dropping a Windows 11 menu; the mouse or Left / Right move between them while one is open; Alt + an accelerator opens one; the form's own menu bar is taken off at run time | `Menu`, `OnGetIcon`; `OpenMenu` |
| **TW11PopupMenu** | a `TPopupMenu` (the menu designer edits it, every control's `PopupMenu` takes it) shown as a Windows 11 menu flyout: glyphs or images, check marks, shortcut text, sub-menus | `Items`, `Images`, `OnGetIcon` (an item's glyph), `OnPopup`; `W11ShowMenu` drops any menu's items |

Windows 11 tooltips for the whole program: `W11UseStyledHints(True)` (unit `W11Dialogs`).

### Charts

| Component | What it does | Main properties and events |
|---|---|---|
| **TW11Chart** | a line, area or bar chart: axes with round steps, grid lines, category labels, a legend that wraps; the point under the mouse marked, its value in the hint. A pie or donut of the first series: a slice a value in the theme's chart colours, the categories in the legend, the slice under the mouse raised with its share in the hint, a donut's centre the total or that slice | `Series` (`Caption`, `Color` - `clDefault`: the accent, then the theme's series hues -, `Data`: `"12, 19, 15"`; `SetValues` in code), `Categories`, `Kind` (`ckLine`, `ckArea`, `ckBar`, `ckPie`, `ckDonut`), `AutoScale` / `Minimum` / `Maximum`, `ShowGrid`, `ShowLegend` |
| **TW11RadialGauge** | a value on an arc: the track, the value's part in the accent colour, ticks, a needle, the value and its units in the middle, Min and Max at the ends; with `IsInteractive` a click or a drag on the arc and the keys set it | `Min`, `Max`, `Position`, `StartAngle`, `SweepAngle`, `TrackWidth`, `TickFrequency`, `ShowNeedle`, `ShowValue`, `Units`, `IsInteractive`, `OnChange` |
| **TW11Sparkline** | one series small, no axes, the last point marked | `Data`, `Color`, `Kind`, `ShowLastPoint` |
| **TW11MetricTile** | a KPI card: a caption, a big value, the change as an arrow and a percentage - green when good, red when bad - and a sparkline under them | `Caption`, `Value`, `Change`, `ShowChange`, `GoodWhenLower`, `Data`, `SparkKind`, `SparkColor`, `Surface`; `Sparkline` |
| **TW11HeatMap** | a calendar heat map: weeks of days as small squares shaded in five steps of the accent colour, the months above, weekdays at the left, a Less ... More legend; the day under the mouse ringed, its value and date in the hint | `SetValue(Date, Value)`, `ValueOf`, `Clear`, `EndDate` (0: today), `Weeks`, `FirstDayOfWeek`, `MaxValue` (0: the largest), `ShowLabels`, `ShowLegend`, `OnDayClick` |

### Layout

| Component | What it does | Main properties and events |
|---|---|---|
| **TW11Card** | a rounded surface that holds controls | `Surface` (`sfCard`, `sfCardSecondary`, `sfLayer`, `sfSolid`, `sfTransparent`), `Radius`, `ShowBorder`, `Padding` |
| **TW11Expander** | a header (icon, caption, description, chevron) that opens and closes the content under it | `Caption`, `Description`, `Icon`, `Expanded`, `HeaderHeight`, `ExpandedHeight` (taken from the open expander's height in the designer), `OnExpandedChanged` |
| **TW11Accordion** | the expanders placed on it stacked top to bottom, as wide as it: opening one closes the others, each animating as it does alone; with `FillOpen` the open one takes the height the closed ones leave | `ExpandMode` (`emSingle`: at most one open, `emAtLeastOne`: one always open once one is, `emMultiple`: any), `FillOpen`, `Spacing`, `AutoSize` (the height follows the expanders), `OnExpandedChanged`; `Expand`, `CollapseAll`, `ExpanderCount`, `Expanders(Index)` |
| **TW11SettingsCard** | a row of Windows' Settings app: icon, header, description; the controls placed on it sit at its right, centred; inside a settings expander it is one of its rows | `Header`, `Description`, `Icon`, `IsClickEnabled` (the whole card a button with a chevron) + `OnClick` |
| **TW11SettingsExpander** | a settings card's header that opens to the settings cards placed on it, stacked as rows with dividers | `Header`, `Description`, `Icon`, `HeaderControl` (a control in the header), `Expanded`, `OnExpandedChanged` |
| **TW11ScrollViewer** | its children scroll vertically: Windows 11's bar, smooth scrolling, the wheel wherever the pointer is over it, the focused control kept in view | `Padding`; `ScrollInView`, `UpdateContent` (after moving children in code) |
| **TW11SplitView** | a pane (any control placed on it) at a side, opening over the content or beside it, with a compact strip if wanted; a click outside an overlay pane closes it | `Pane`, `IsPaneOpen`, `DisplayMode` (`sdOverlay`, `sdInline`, `sdCompactOverlay`, `sdCompactInline`), `PaneWidth`, `CompactPaneWidth`, `PanePlacement`, `PaneBackground`, `OnPaneOpening`, `OnPaneClosed` |
| **TW11Divider** | a line in the theme's divider colour, a caption in its middle | `Caption`, `Orientation` |
| **TW11DockPanel** | docks its children to its edges in the order they were made, by their `Align` (top, bottom, left, right; none docks left); the `alClient` ones - else the last child - fill the rest | `LastChildFill`, `Spacing`, `Surface` |
| **TW11Splitter** | a grip between two aligned controls that resizes the one on its `Align` side as it is dragged; a thin line that thickens in the accent colour under the mouse | `Align`, `MinSize`, `OnCanResize` (may change or refuse a size), `OnMoved` |
| **TW11ListDetailsView** | a list at the left, a splitter, the chosen item's details at the right (its `Page`, else `Details`); narrower than `CompactWidth` it shows the list, then the details under a back button | `Items`, `Pictures`, `ItemIndex`, `Details`, `ListPaneWidth`, `CompactWidth`, `OnSelectionChanged`; `GoBack`, `ShowDetailsPane`, `SelectedItem`, `Compact` |
| **TW11StackPanel** | lays its children out in a column or a row, Spacing apart; their order is their order on the screen | `Orientation` (`soVertical`, `soHorizontal`), `Spacing`, `ChildAlignment` (`caStretch`, `caStart`, `caCenter`, `caEnd`), `AutoSize`, `Surface` |
| **TW11WrapPanel** | lays its children out in rows (or columns) that wrap at its edge | `Orientation`, `HorizontalSpacing`, `VerticalSpacing`, `ChildAlignment` (across a line), `AutoSize` |
| **TW11UniformGrid** | its children in equal cells | `Columns`, `Rows` (0: automatic), `Spacing`, `ChildAlignment` |
| **TW11Grid** | rows and columns of auto, pixel or star sizes; `Cells` place a child (row, column, spans, alignment), the others fill the free cells | `RowDefinitions`, `ColumnDefinitions` (`Kind`: `gsAuto`, `gsPixel`, `gsStar`; `Value`), `Cells` (`Control`, `Row`, `Column`, `RowSpan`, `ColumnSpan`, `HorzAlign`, `VertAlign`), `RowSpacing`, `ColumnSpacing` |
| **TW11HeaderedContent** | a header above (or beside) its content | `Header`, `HeaderStyle`, `HeaderSpacing`, `Orientation` |
| **TW11Viewbox** | scales its children to fit at run time (in the designer they keep their design size) | `Stretch` (`vsUniform`, `vsUniformToFill`, `vsFill`), `StretchDirection` (`vdBoth`, `vdUpOnly`, `vdDownOnly`); `ResetDesignSize` after changing the children in code |
| **TW11Image** | a picture in a stretch mode, aligned, with rounded corners | `Picture`, `Stretch` (`isNone`, `isFill`, `isUniform`, `isUniformToFill`), `Radius`, `HorzAlign`, `VertAlign` |
| **TW11ShadowPanel** | a card that casts a soft shadow; its children sit on the card | `BlurRadius`, `OffsetX`, `OffsetY`, `ShadowColor`, `ShadowOpacity` (0: the theme's), `Surface`, `Radius` |
| **TW11AdaptiveTrigger** | a layout that adapts to the window's width, as WinUI's visual states with an adaptive trigger: while the form (or `Target`) is at least a state's `MinWidth` wide, and narrower than the next state's, that state's setters show, hide, align or size their controls; leaving the state gives the controls back what they had, so a state lists only what differs from the form as designed; nothing changes in the designer; non-visual | `States` (`Caption`, `MinWidth` at 96 DPI, `Setters`: `Control`, `Visible` - `svKeep`, `svShow`, `svHide` -, `Align` - `saKeep`, `saNone` ... `saClient` -, `Width`, `Height` - at 96 DPI, 0 keeps them), `Target` (empty: the owner form), `OnStateChanged`; `CurrentState`, `Update` |

A layout panel (stack, wrap, dock panel, uniform grid, grid, viewbox, accordion) places its children itself: their `Align` and
`Anchors` are ignored, and their order is their order on the screen (in the designer a child dragged past
another swaps places with it). A viewbox scales the fonts of controls with `SystemFont = False` only.

### Icons

`Icon` properties take a glyph of **Segoe Fluent Icons** (Segoe MDL2 Assets before Windows 11).
The Object Inspector lists the icons of `W11IconNames` by name, each drawn beside its name; any
other glyph can be typed as its hexadecimal code (`E710`). In code use the constants of
`W11Visuals` (`icoAdd`, `icoSettings`, `icoHome` ...). Before Windows 10, which has neither font, the
icons of `W11IconNames` and the others the components and W11Demo use are drawn as shapes (section 7).

| Component | What it does | Main properties and events |
|---|---|---|
| **TW11GlyphImageList** | such glyphs as a `TImageList` for the VCL's own controls (`TMainMenu`, `TPopupMenu`, `TToolBar`, `TListView`, `TTreeView`, `TActionList` ...), in the theme's colours and drawn again when the theme changes; on a monitor of another scale the images are drawn for it, never resampled (the modernized image list's resolutions); a form file keeps the glyphs' names, not their images (a form saved with them still loads); non-visual | `Glyphs` (an icon a line, by name - `Save` - or code - `E74E` -, its line the image's index), `Size` (16, at 96 DPI), `GlyphColor` (`gcText`, `gcSecondary`, `gcAccent`, `gcCustom`: `CustomColor`), `OnChange`; `Rebuild` |

## 5. Themes, colours and text

**The theme manager.** `W11ThemeManager` (unit `W11Theme`) is the program's one theme: its mode
(`IsDark`), its accent ramp and its **palette**, the colours every control is drawn with. It follows
Windows' app mode and accent colour (*Settings > Personalization > Colors*) and changes with them
while the program runs, or keeps a `Mode` and an `AccentColor` of the program's own (what TW11Theme
sets). Every change reaches its clients - every Windows 11 control, every TW11Window - which repaint.

**The palette.** `TW11Palette` holds WinUI 3's theme colours under their names: `TextPrimary`
(`TextFillColorPrimary`), `ControlFill` (`ControlFillColorDefault`), `CardBackground`,
`Accent`, `SolidBackground` ... - the light or the dark set (`W11BuildPalette`), with the accent's
shades from Windows' accent palette (`W11SystemAccentRamp`) or derived from one colour
(`W11AccentRampFrom`). Colours are ARGB (`TW11Color`): many are translucent, as in WinUI, and
compose with what is under them.

**Customizing.** `OnCustomizePalette` (TW11Theme or the manager) gets every palette built, before the
controls do - change any colour there:

```pascal
procedure TMainForm.W11Theme1CustomizePalette(Sender: TObject; var Palette: TW11Palette);
begin
  if not Palette.Dark then
    Palette.SolidBackground := HexArgb($FFF7F3EE);   { a warmer page }
end;
```

**Text.** The type ramp of Windows 11 (`TW11TextStyle`, `W11TextStyleFont`): Caption 12 px, Body
14, Body Strong 14 semibold, Body Large 18, Subtitle 20, Title 28, Title Large 40, Display 68 (at
96 DPI), in Segoe UI Variable (Segoe UI before Windows 11). Text is UTF-16 inside the controls;
captions are the program's strings, which in UTF-8 mode hold any language.

## 6. The backdrop and the title bar

With a backdrop (Mica, Mica Alt, Acrylic) the form's whole client area shows the backdrop: Windows
draws it where the window's pixels are transparent. The Windows 11 controls know it (they ask the
form, `CM_W11QUERYBACKDROP`) and leave their ground transparent; their translucent fills then
compose with the backdrop as in WinUI. The text fields' inner EDIT control is made opaque for it.

**The VCL's own controls** draw with GDI, which leaves the alpha of their pixels at 0: on a backdrop
their text and fills would be see-through. While the backdrop shows, TW11Window composes them with
it (`ComposeStandardControls`, on by default; unit `W11Compose`), wherever they lie - on the form, on
a card, in a panel:

* Most are painted twice into buffers, over a black ground and over a white one: where the two agree
  a pixel is opaque, where they differ the difference is its transparency. Their text and fills come
  out opaque, and their transparent parts - the ground round a check box, a flat tool bar, a panel -
  show the backdrop exactly. A border drawn with GDI is made opaque after it is painted, a combo box
  is repainted after input, as it draws some of it at once. The form's graphic controls (`TLabel`,
  `TImage`, `TSpeedButton`) and those on a Windows 11 control (a `TLabel` on a card) are painted the
  same way.
* Edits, memos, rich edits, list boxes, list views and tree views - opaque, with square corners -
  become opaque layered windows, which Windows composes whole: typing, the selection and the caret
  show as they are. So do the windows inside a composed control that belong to no VCL control (a
  combo box's edit). Windows layers a child window from Windows 8 on, in a program whose manifest
  says so - the modern manifest of section 1 does; where it does not, edits and lists are painted
  twice and repainted after input, and a rich edit, which paints into its own window only, is left as
  it paints.

A track bar is left as it paints: it writes its ground as transparent black itself, and the backdrop
shows through it; its tick marks look faint. The standard controls keep Windows' light look, their
black text hard to read on a dark theme's backdrop. A control painted twice costs twice its paint.
`ComposeStandardControls = False` leaves them as GDI draws them; `Backdrop = wbNone` gives the form
the theme's solid background (`ThemeBackground`) instead of a backdrop.

`BackdropActive` tells whether Windows took the backdrop (Windows 11 22H2 and later). Elsewhere the
form simply has the solid background.

**ExtendTitleBar.** The client area starts at the window's top edge; Windows draws the caption
buttons over it, and the band at the top - the height of the TW11TitleBar on the form, else
`TitleBarHeight` - moves and maximizes the window. Controls placed on the title bar (a search box)
get the mouse as usual. Where Windows cannot extend the frame - DWM composes no window on Windows XP, nor on Vista
and 7 without Aero - it would draw no caption buttons there: the window then keeps Windows' own title bar, and a
TW11TitleBar shows only the controls it holds, on the theme's ground (`CM_W11QUERYBACKDROP` answers
`W11BackdropTitleNative`). Aero turned on or off while the program runs switches between the two.

**AccentTitleBar.** Windows' setting *Show accent colour on title bars and window borders* would paint the
caption strip that DWM keeps behind such a bar (as high as a standard caption) in the accent colour, under
the taller TW11TitleBar. `atIgnore` (the default) does what Windows 11's own apps do: the strip gets no
colour of its own, so the bar shows the backdrop (the theme's background without one). `atFollow` honours
the setting: while the window is active, TW11TitleBar paints its whole band in the accent colour, with white
or black text, whichever reads better, and leaves the caption buttons' area to Windows.

## 7. How it is built

Units, from the bottom up:

| Unit | What it holds |
|---|---|
| `W11Compat` | the names the components use that only one of the two VCLs has: for RAD Studio's (Win64) the modernized VCL's - a control's DPI, values scaled for it, the place of a drop-down list, a monitor's work area, `MainFormOnTaskbar`, `DecimalSeparator` -, for Delphi 7's RAD Studio's `NativeInt`, `NativeUInt` and `CharInSet`; `LocaleFormatSettings` for both. The other differences - a control's DPI change, the form's DPI message, the image list's sizes, the FPU's masks - are under `UNICODE` or `CPUX64` where they are |
| `W11Paint` | **TW11Painter** (a 32-bit premultiplied bitmap drawn through an engine: rounded rectangles, ellipses, arcs, lines, polygons, text, glyphs, icons, images, pictures in shapes; pixels written one by one - `BlendPixel`, `DrawPixels` - for gradients and shadows, ring sectors - `FillSector` - for slices and gauges, dashed borders), `W11RoundRectCoverage`, `W11BoxBlur`, ARGB colour helpers, the Windows 11 fonts, text measurement, `Flatten` / `TakeAlpha` (a drawing composed over a colour; the alpha of a GDI drawing from a pass over black and one over white); **TW11PaintEngine** (what an engine does: fill and stroke paths and rectangles, clip to them, draw and measure text), **TW11Path** (lines, elliptic arcs and cubic Bezier curves), `W11RenderEngine` / `W11SetRenderEngine` (the engine of the painters made from then on) |
| `W11IconPaths` | the icons' shapes where Windows has no icon font: `W11IconPathData`, a glyph code's figures, made from Microsoft's Fluent UI System Icons (MIT License; the license is in `W11IconPaths.inc`, which holds them) |
| `W11Gdip` | **TW11GdipEngine**, the GDI+ engine, and the part of GDI+'s flat API it uses, bound at first use |
| `W11D2D` | **TW11D2DEngine**, the Direct2D engine (DirectWrite's text), and the part of Direct2D and DirectWrite it uses, bound at first use |
| `W11Theme` | the palette, the accent ramp, the type ramp, **TW11ThemeManager**, **TW11Theme** |
| `W11Visuals` | the pieces controls are made of: button and input colours per state, the elevated frame, the focus visual, glyph buttons, the check mark, check box and radio circle, badges, chips, the selection pill, the checkerboard under translucent colours, the icon names |
| `W11Controls` | **TW11Control** (the base of every control), **TW11HeaderedControl**, **TW11PopupWindow** (the flyouts), **TW11OwnedForm** (a form owned by another: flyouts and dialogs that take the keyboard), **TW11ContentLoan** (a designed control lent to a flyout or dialog and given back), **TW11Animation**, the part numbers, `W11ListenWindow` / `W11UnlistenWindow` (a window's messages for any number of listeners, before or after its own procedure), `W11GroundPass` (the composer's pass under way) |
| `W11Scroll` | **TW11ScrollBar** (the overlay bar), **TW11Scroller** (what a scrolling control composes) |
| `W11Text` | TW11TextBlock |
| `W11Lists` | TW11PopupList (the flyout list; `ItemFont` for rows in fonts of their own), **TW11CustomDropDownField** (a field that drops a flyout), TW11ComboBox |
| `W11Menus` | TW11MenuList (the menu flyout), **TW11PopupMenu**, **TW11MenuBar**, `W11ShowMenu`, `W11ShowMenuEx` |
| `W11Buttons` | TW11CustomButton, TW11Button, TW11CustomMenuButton, TW11DropDownButton, TW11SplitButton, TW11CustomCheck, TW11ToggleButton, TW11CustomLabeledCheck, TW11CheckBox, TW11RadioButton, TW11ToggleSwitch |
| `W11Range` | TW11CustomRange, **TW11CustomSlider** (a track with thumbs, horizontal or vertical), TW11Slider, TW11RangeSelector, TW11CustomProgress, TW11ProgressBar, TW11ProgressRing, TW11RatingControl |
| `W11Edits` | TW11InnerEdit (its class a host's `InnerEditClass`), TW11CustomEditHost, TW11TextBox, TW11PasswordBox, TW11NumberBox, **TW11CustomAutoSuggestBox** (a field with a list that follows the text), TW11AutoSuggestBox, TW11EditableComboBox |
| `W11Search` | TW11SearchBox |
| `W11Sample` | TW11SampleChip, the worked example of chapter 8 |
| `W11Navigation` | TW11Item, TW11Items, TW11CustomItemsControl, TW11NavigationView, TW11TabView, TW11CommandBar, TW11BreadcrumbBar, TW11CustomSelector, TW11SelectorBar, TW11Segmented, TW11RadioButtons, TW11PipsPager |
| `W11Containers` | TW11Padding, TW11CustomPanel, TW11Card, TW11Expander, TW11InfoBar, `W11DrawSettingsHeader`, `W11SeverityColors` |
| `W11Status` | TW11InfoBadge, TW11PersonPicture |
| `W11Charts` | TW11Skeleton, TW11ChartSeries, **TW11CustomChart** (values to the plot, one routine for a series as a line, an area or bars, a pie or donut), TW11Chart, TW11Sparkline, TW11RadialGauge |
| `W11Pickers` | `W11FormatDate`, `W11LocaleFirstDay`, TW11Calendar (the calendar, without a window), TW11CalendarView, TW11CalendarFlyout, TW11CalendarDatePicker, TW11TimeFlyout (looping columns), **TW11CustomTimePicker** (segments that drop them), TW11TimePicker |
| `W11Collections` | **TW11CustomRowList** (scrolling rows, or cells in columns), `W11DrawRowGround`, TW11PictureItem, TW11Pictures, TW11CustomListView, TW11ListView, TW11GridView, TW11FlipView, TW11TreeNode, TW11TreeNodes, TW11TreeView |
| `W11DataGrid` | TW11GridColumn, TW11GridColumns, **TW11ColumnHeader** (the header row of the grid and the tree list), **TW11DataGrid** |
| `W11Layout` | TW11SettingsCard, TW11SettingsExpander, TW11ScrollViewer, TW11SplitView, TW11Divider |
| `W11Dialogs` | TW11ContentDialog, `W11MessageDialog`, TW11TeachingTip, TW11HintWindow, `W11UseStyledHints` |
| `W11Flyouts` | TW11FlyoutSurface, TW11FlyoutForm, **TW11Flyout**, TW11NotificationBar, **TW11Notification** |
| `W11Color` | `W11RGBToHSV`, `W11HSVToRGB`, **TW11ColorCore** (the spectrum, sliders and preview without a window), TW11ColorPicker, TW11ColorFlyout, TW11ColorPickerButton, TW11ColorSwatches, `W11ParseColor` |
| `W11Tokens` | TW11TokenizingTextBox |
| `W11Panels` | TW11SurfacePanel, **TW11LayoutPanel** (a panel that places its children), TW11StackPanel, TW11WrapPanel, TW11DockPanel, TW11UniformGrid, TW11Grid, TW11HeaderedContent, TW11Viewbox |
| `W11Media` | TW11Image, TW11ShadowPanel |
| `W11Shell` | TW11TaskbarProgress, TW11ThumbButton(s), TW11ThumbnailButtons, TW11JumpTask(s), TW11JumpCategory(ies), TW11JumpList, TW11TrayIcon, TW11DropArea (files from Explorer through `IDropTarget`), `W11GlyphIcon` |
| `W11Toasts` | TW11ToastButton(s), TW11ToastProgress, **TW11SystemNotification** (Windows' toasts through WinRT's `ToastNotificationManager`, its interfaces declared in the unit and `combase.dll` bound at first use; the program's AppUserModelID registered under `HKCU\Software\Classes\AppUserModelId`) |
| `W11TextInput` | TW11TextArea, TW11TextAreaLines, TW11HotkeyBox |
| `W11DateRange` | TW11RangeCalendarFlyout, TW11DateRangePicker |
| `W11Paging` | TW11Pager, TW11ChipGroup, TW11Stepper |
| `W11StatusBar` | TW11StatusPanel(s), TW11StatusBar |
| `W11Split` | TW11Splitter, TW11ListDetailsView |
| `W11Commands` | `W11FuzzyMatch`, TW11PaletteCommand, TW11CommandPaletteList, **TW11CommandPalette**, TW11CommandTab(s), TW11TabbedCommandBar |
| `W11FontPicker` | `W11InstalledFonts`, `W11FontDrawsName`, TW11FontList, TW11FontPicker |
| `W11Masked` | TW11MaskEdit, TW11MaskedTextBox |
| `W11Duration` | TW11DurationFlyout, TW11DurationPicker |
| `W11TreeList` | TW11TreeListColumns, TW11TreeListRows (a tree view that draws the columns), TW11TreeList |
| `W11Timeline` | TW11TimelineItem(s), TW11Timeline |
| `W11PropertyGrid` | TW11GridProperty, TW11GridProperties, TW11PropertyList (the rows, the editor in place), TW11PropertyGrid |
| `W11Accordion` | TW11Accordion |
| `W11Feedback` | TW11BusyLayer (the cover), TW11BusyOverlay, TW11EmptyState |
| `W11Metrics` | TW11MetricTile, TW11HeatMap |
| `W11Glyphs` | TW11GlyphImageList |
| `W11Adaptive` | TW11AdaptiveSetter(s), TW11AdaptiveState(s), TW11AdaptiveTrigger |
| `W11Compose` | **TW11BackdropComposer** (the VCL's own controls on a backdrop: two passes, opaque layered windows), TW11ComposedControl |
| `W11Window` | TW11Window, TW11TitleBar |
| `W11Reg` | registration, the Icon property editor, the collection editor (one for every component with items, columns, properties, series ...), the expander's verb |

The class tree:

```
TCustomControl
  TW11Control                     painting in layers, parts and states, theme, DPI, fonts
    TW11HeaderedControl           Header above a field
      TW11CustomEditHost          a field with an EDIT inside and glyph buttons
        TW11TextBox, TW11PasswordBox, TW11NumberBox, TW11TextArea, TW11HotkeyBox,
        TW11MaskedTextBox
        TW11CustomAutoSuggestBox  a field with a list that follows the text
          TW11AutoSuggestBox > TW11TokenizingTextBox
          TW11SearchBox
          TW11EditableComboBox
      TW11CustomDropDownField     a field that drops a flyout
        TW11ComboBox, TW11ColorPickerButton, TW11FontPicker
        TW11CalendarDatePicker > TW11DateRangePicker
        TW11CustomTimePicker      segments that drop looping columns
          TW11TimePicker, TW11DurationPicker
    TW11CustomTextBlock > TW11TextBlock
    TW11CustomButton              click by mouse, Space, Enter, accelerator, Default / Cancel
      TW11Button
      TW11CustomMenuButton        drops a TPopupMenu as a Windows 11 menu
        TW11DropDownButton, TW11SplitButton
      TW11CustomCheck             Checked / State, check animation
        TW11ToggleButton
        TW11CustomLabeledCheck    indicator + label
          TW11CheckBox, TW11RadioButton, TW11ToggleSwitch
    TW11CustomRange               Min, Max, Position
      TW11CustomSlider            a track with one or two thumbs, horizontal or vertical
        TW11Slider, TW11RangeSelector
      TW11RatingControl, TW11RadialGauge
      TW11CustomProgress          Indeterminate, ProgressState
        TW11ProgressBar, TW11ProgressRing
    TW11CustomItemsControl        items, selection, pages, keyboard, hints
      TW11NavigationView, TW11TabView, TW11CommandBar, TW11BreadcrumbBar, TW11RadioButtons,
      TW11ChipGroup, TW11Stepper
      TW11CustomSelector          a row with a sliding pill
        TW11SelectorBar, TW11Segmented
    TW11CustomRowList             rows (or cells in columns) that scroll under the overlay bar
      TW11CustomListView          items with pictures
        TW11ListView, TW11GridView
      TW11TreeView > TW11TreeListRows
      TW11CommandPaletteList, TW11PropertyList
    TW11CustomChart               values to the plot; a series as a line, an area or bars
      TW11Chart, TW11Sparkline
    TW11CustomPanel               holds controls, Padding, ContentInsets
      TW11Card                    a rounded surface (PaintCardAt)
        TW11ShadowPanel, TW11TabbedCommandBar, TW11PropertyGrid, TW11MetricTile
        TW11SurfacePanel          a card without a surface by default
          TW11HeaderedContent
          TW11LayoutPanel         places its children (Arrange)
            TW11StackPanel, TW11WrapPanel, TW11DockPanel, TW11UniformGrid, TW11Grid, TW11Viewbox,
            TW11Accordion
      TW11TitleBar, TW11SettingsCard, TW11ScrollViewer, TW11SplitView, TW11FlyoutSurface,
      TW11StatusBar, TW11ListDetailsView
      TW11Expander > TW11SettingsExpander
    TW11InfoBar > TW11NotificationBar
    TW11CalendarView, TW11ColorPicker, TW11FlipView, TW11DataGrid, TW11MenuBar, TW11PipsPager,
    TW11Skeleton, TW11Image, TW11InfoBadge, TW11PersonPicture, TW11Divider, TW11ScrollBar,
    TW11Pager, TW11Splitter, TW11DropArea, TW11ColumnHeader, TW11TreeList, TW11Timeline,
    TW11ColorSwatches, TW11BusyLayer, TW11EmptyState, TW11HeatMap
    TW11SampleChip                the worked example of chapter 8 (W11Sample)
    TW11PopupWindow               a flyout that leaves the focus where it is
      TW11PopupList > TW11MenuList, TW11FontList
      TW11CalendarFlyout > TW11RangeCalendarFlyout
      TW11TimeFlyout > TW11DurationFlyout
      TW11ColorFlyout, TW11TeachingTip's flyout
TForm
  TW11OwnedForm                   owned by a form, rounded, with a shadow; takes the keyboard
    TW11FlyoutForm > TW11CommandPalette's form
    TW11ContentDialog's form
THintWindow > TW11HintWindow
TPopupMenu > TW11PopupMenu
TCustomImageList > TW11GlyphImageList
TComponent
  TW11Window, TW11Theme, TW11Animation, TW11ContentDialog, TW11TeachingTip, TW11Flyout,
  TW11Notification, TW11TaskbarProgress, TW11TrayIcon, TW11CommandPalette, TW11BusyOverlay,
  TW11ThumbnailButtons, TW11JumpList, TW11AdaptiveTrigger, TW11BackdropComposer, TW11SystemNotification
```

Each class does one thing and the classes under it reuse it: a new kind of check needs only its
indicator, a new field only its buttons or its flyout, a new items control only its layout and its
item, a new scrolling list only its rows.

### Drawing engines

Every painter draws through an engine, chosen when it is made:

* **Direct2D** (`TW11D2DEngine`, unit `W11D2D`), the default where Windows has it: DirectWrite lays
  text out as Windows 11's own controls do - every weight of a family (semibold too), the optical
  sizes of Segoe UI Variable, colour emoji on Windows 8.1 and later -, and clips to rounded shapes
  are antialiased. Text is sharp on the pixel grid; a single line centred vertically (`wvCenter`)
  has its capitals in the middle of the box and its baseline on a whole pixel. One render target,
  drawing on the CPU, serves every painter.
* **GDI+** (`TW11GdipEngine`, unit `W11Gdip`), where Direct2D is missing (Windows XP, Vista without
  its Platform Update), or when the program asks for it.

`TW11Theme.RenderEngine` (or `W11ThemeManager.RenderEngine`) chooses it: `reAuto` (the default)
takes Direct2D where it can, `reDirect2D` asks for it and still falls back to GDI+, `reGdiPlus`
keeps GDI+. Changing it while the program runs has every control measure its text again and repaint;
`W11RenderEngineInUse` tells which one draws. W11Demo switches it from its Settings page.

An engine of your own derives from `TW11PaintEngine` (unit `W11Paint`) and overrides every virtual
method: the painter gives it rectangles, `TW11Path`s and text in the bitmap's coordinates (it keeps the
origin, the clips and `Save` / `Restore` itself) and flushes it before anything touches the pixels.
`TextBaseline` says where its `Text` puts the baseline of a text's first line; without it the controls
give D6 Studio's Form Designer no line of text to snap to.
`TW11GdipEngine` is the smallest complete one to read.

### Icons without an icon font

The icons are glyphs of Segoe Fluent Icons (Windows 11) or Segoe MDL2 Assets (Windows 10). Where Windows has
neither (`W11IconFontInstalled` False: Windows before 10), `TW11Painter.Glyph` fills the glyph's shape from
`W11IconPaths` instead, at the font glyph's size and place: Microsoft's Fluent UI System Icons, the design Windows
11's own icons follow, one for each code of `W11IconNames`, the pager's and the notification's, and the codes W11Demo
uses. Both engines fill them. A code not in the table draws nothing there.

## 8. Writing controls of your own

### 8.1 The base class: TW11Control

**A worked example** goes with this chapter: `TW11SampleChip` in `W11Sample.pas`, on the palette's W11 Input page and on W11Demo's page *Your own control*. It is written on `TW11Control` alone, as a program would write a control of its own, and its unit's header says where it does each thing this chapter describes: painting through the painter and the visuals, its shape, its layout, parts and states, an animation, the keyboard, a size it keeps, an automatic size and the `default` of its properties.

Derive from **TW11Control** (or from the `TW11Custom...` class nearest to what you need). It paints
in three layers into a `TW11Painter` and copies the result to the screen in one piece (no
flicker, no erase):

| Override | To draw |
|---|---|
| `PaintBackground(P)` | what lies behind the control. The default paints the parent's ground when the parent is a Windows 11 control, transparency on a backdrop, else the parent's `Color`. Rarely overridden. |
| `PaintSurface(P)` | the control's own ground, which its **children** lie on too (a card's rounded rectangle) |
| `PaintContent(P)` | everything else |
| `PaintFocus(P)` | the focus visual; by default `W11DrawFocus` on `FocusRect` with `CornerRadius`, shown only when the focus came from the keyboard |
| `RedrawOnResize` | `True` by default: a change of size repaints the control whole, and the Windows 11 controls in it (they paint its ground). Return `False` only when nothing the control draws depends on its size |
| `TextLine` | the control's line of text in D6 Studio's Form Designer, whose snap lines align it with other controls' text. By default the first text `PaintTo` draws with `P.Text`: its baseline and, when it is left-aligned, where it begins. Icons do not count, nor a text drawn with `wtAside` - a header above a field (`W11PaintHeader`). Override it only when the text is not drawn through the painter |

The smallest control:

```pascal
type
  TMyBadge = class(TW11Control)
  protected
    procedure PaintContent(P: TW11Painter); override;
  published
    property Caption;
  end;

procedure TMyBadge.PaintContent(P: TW11Painter);
begin
  P.FillRoundRect(ClientRect, ClientHeight / 2, Palette.Accent);
  P.Text(CaptionW, ClientRect, TextFont(txCaption), Palette.TextOnAccent, whCenter, wvCenter);
end;
```

What the base class gives a descendant:

| Member | Use |
|---|---|
| `Palette` | the colours of the theme in use; read them when painting, never keep them |
| `ThemeChanged(ModeChanged)` | called after the theme changed; repaints by default |
| `Scale(96 DPI pixels)`, `ScaleF`, `Dpi` | sizes at the control's DPI; never use fixed pixels |
| `ScaleMetrics(M, D)` | scale the sizes your control keeps in properties (use `ScaleDpiValue`) |
| `TextFont(Style)` | the font of a text style, or of `Font` when `SystemFont` is `False` |
| `CaptionW` | `Caption` as UTF-16, for the painter |
| `OnBackdrop` | `True` when the form shows a backdrop through its client area |
| `GroundColorAt(X, Y)` | the opaque colour under a point - for a GDI child control that needs a colour of its own |
| `InvalidateTree` | repaints the control and the Windows 11 controls inside it (after a change of the surface) |
| `CornerRadius`, `FocusRect` | override for another shape of frame or focus |

### 8.2 Parts and states

A control is made of **parts**: `PartAt(X, Y)` returns which part lies under a point -
`W11BodyPart` (0) for the control itself, `W11NoPart` (-1) for none, and numbers of your own for
the rest. The base class keeps `HotPart` (under the mouse) and `PressedPart` (held down), tells the
state of any part (`PartState`: `wsRest`, `wsHover`, `wsPressed`, `wsDisabled`; `BodyState` for the
body) and calls `PartClick(Part)` when a part was pressed and released over itself (`Click` for the
body). Number parts with `MakePart(Index, Sub)` when they belong to items (`PartIndex`, `PartSub`
read them back); `MakePart(-1, n)` are the control's own small buttons.

```pascal
function TMyChip.PartAt(X, Y: Integer): Integer;
begin
  if PtInRect(CloseRect, Point(X, Y)) then
    Result := MakePart(-1, 1)                 { the close button }
  else
    Result := inherited PartAt(X, Y);         { the body }
end;

procedure TMyChip.PaintContent(P: TW11Painter);
begin
  W11DrawFrame(P, ClientRect, CornerRadius, W11ButtonColors(Palette^, bkStandard, BodyState));
  W11DrawGlyphButton(P, CloseRect, icoCancel, Scale(10), PartState(MakePart(-1, 1)), Palette^, Dpi);
end;
```

### 8.3 The painter

`TW11Painter` draws on a 32-bit premultiplied bitmap, antialiased; every pixel keeps a correct
alpha, so the result composes with a backdrop. Coordinates are the control's client coordinates. The
painter `Paint` hands on covers only what is painted - the clip box of the update region, or of the
part a child asks for as its ground -, its origin moved there: draw in client coordinates
(`ClientRect`), never by `P.Width` / `P.Height`.

| Method | Draws |
|---|---|
| `Clear`, `FillRect` | the whole bitmap / a rectangle |
| `FillRoundRect`, `StrokeRoundRect` | a rounded rectangle, one radius or one per corner; a stroke lies inside the rectangle |
| `FillEllipse`, `FillEllipseF`, `StrokeEllipse`, `StrokeArc` | circles, rings, arcs with round caps |
| `Line`, `Polyline` | lines with round caps |
| `FillPolygon`, `FillSector` | polygons; ring sectors and pie slices |
| `FillPath`, `StrokePath` | a `TW11Path` of your own (lines and elliptic arcs), filled or outlined |
| `Text`, `TextSize` | text in a `TW11FontSpec`, aligned, wrapped or cut with an ellipsis |
| `Glyph` | an icon of the icon font, centred |
| `DrawIcon` | an `HICON` with alpha |
| `Save`, `Restore`, `ClipRect`, `ClipRoundRect`, `SetOrigin`, `MoveOrigin` | the clip and the origin |
| `DC`, `Bits`, `Pixel` | the bitmap itself, for drawing of your own |
| `Flatten`, `TakeAlpha` | the bitmap composed over an opaque colour; the alpha of a GDI drawing made over black (this painter) and over white (another) |

`W11TextExtent` measures text outside painting (for layout). Colours: `Argb`, `HexArgb`,
`ColorToArgb`, `ArgbToColor`, `ArgbFade` (opacity), `ArgbBlend` (between two), `ArgbOver` (one over
another).

Draw only through the painter's methods, never with GDI+ or Direct2D of your own: the engine may be
either. Reading `DC` or `Bits` finishes what the engine has drawn so far, so GDI drawing and pixels
of your own go over it, and what the painter draws afterwards goes over them.

### 8.4 The visuals

Draw the standard pieces with `W11Visuals`, so that your control looks like the others and follows
the theme: `W11ButtonColors` / `W11InputColors` (fill, border, text of a kind in a state),
`W11DrawFrame` (fill and elevation border), `W11DrawFocus`, `W11DrawGlyphButton`,
`W11DrawCheckMark`, `W11TextColor`.

### 8.5 Animations

Own a **TW11Animation** (`TW11Animation.Create(Self)`): `AnimateTo(Target, Milliseconds, Easing)`
moves its `Value` there, `Loop(Period)` runs it from 0 to 1 again and again (indeterminate
progress), `Jump` sets it at once. The control repaints at every step; read `Value` in
`PaintContent`. `OnStep` runs after each step (the navigation view changes its width there). One
timer serves every animation of the program; animations do not run in the designer, and `AnimateTo`
jumps to its target at once while Windows' animation effects are off (Settings > Accessibility >
Visual effects; `Loop` still runs).

### 8.6 Building on the specialized bases

| To make | Derive from | Override |
|---|---|---|
| a new kind of labelled check (a chip with a box) | `TW11CustomLabeledCheck` | `IndicatorSize`, `PaintIndicator`, maybe `NextState`, `LabelText` |
| a check that draws itself whole (a toggle tile) | `TW11CustomCheck` | `PaintContent` or `FrameColors`; read `Checked`, `CheckProgress` |
| a button that drops a menu of its own kind | `TW11CustomMenuButton` | `PartClick` (call `ShowMenu`), `ChevronRect`, `PaintContent` |
| a field that drops a flyout (a colour picker, a font picker) | `TW11CustomDropDownField` | `CreateFlyout`, `PrepareFlyout`, `FlyoutSize`, `PaintFieldContent` (use `PaintFieldText`); maybe `FieldGlyph`, `FlyoutOrigin`, `FlyoutKeyDown`, `FlyoutWheel`, `FieldKeyDown` |
| a flyout of your own (a colour grid, a preview) | `TW11PopupWindow` | `PaintContent`, `PartAt`, `PartClick`; show it with `ShowAt` / `DropDown`, close it with `CloseUp` |
| a calendar with dates that cannot be chosen, or another look | `TW11Calendar`, hosted by a control or a flyout of yours (hand it `Paint`, `PartAt`, `Click`, `KeyDown`, `Wheel`) | `CellEnabled`, `CellText`, `PaintCell`, `PaintHeader`, `TitleText` |
| a list of rows that scrolls (a file list, a log view) | `TW11CustomRowList` | `RowCount`, `RowSelected`, `PaintRow`, `RowClick`; maybe `AutoRowHeight`, `RowEnabled`, `RowShowsPill`, `RowSubPartAt`, `FocusRow`; call `RowsChanged` when the rows change |
| list rows of your own | `TW11ListView` | handle `OnPaintItem` (draw on the row's ground, set `Handled`), or override `PaintItemContent` |
| a scrolling grid of cells of your own (a calendar of thumbnails, a palette) | `TW11CustomRowList` | `Columns`, `ColumnWidth`, `ColumnSpacing`, `RowSpacing` besides the row methods; a "row" is a cell |
| tiles of your own | `TW11GridView` | `OnPaintItem`, or `PaintItemContent` / `PaintRowGround` / `CaptionHeight` |
| a flip view with other pages | `TW11FlipView` | `OnPaintItem` or `PaintItem`; `PipRect` |
| a grid over another store, or cells or headers of your own | `TW11DataGrid` | `GetCellText` / `SetCellText` (or the events), `PaintCell`, `CreateHeader` (a `TW11ColumnHeader` descendant: its `PaintColumn`), `CanEdit`, `Sort` |
| a row ground like the lists' | `W11DrawRowGround(Self, P, R, State, Selected, Pill)` | - |
| anything that scrolls | compose a `TW11Scroller` (unit `W11Scroll`'s header shows how) | paint what scrolls in `PaintSurface` moved up by `Offset`, call `Update` when it changes; the bar shows the control's ground and repaints with it (`Invalidate`), as a child of yours that does the same says by `ShowsParentSurface` |
| a slider of your own (a dual-colour scale, a timeline) | `TW11CustomSlider` | `ThumbCount`, `ThumbValue`, `SetThumbValue`, `AccentRange`; maybe `PaintTrack`, `PaintThumb`, `TrackRect` |
| a chart of another kind (a pie, a gauge) | `TW11CustomChart` | `PaintContent` with `ValueRange`, `ValueToY`, `PointX`, `SeriesColor`; `PaintSeries` for another series look |
| placeholders of your own shape | `TW11Skeleton` | `PaintShapes` (call `PaintShape` for each) |
| a row selector of your own (a pivot, tabs of text) | `TW11CustomSelector` | `PaintItemGround`, `IndicatorRect`, `ItemWidth`, `LayoutItems` |
| a settings row of your own (a link row, a status row) | `TW11SettingsCard` | `PaintContent` (call `W11DrawSettingsHeader`), `RowInsets`, `PaintRow` |
| a scrolling container that measures its content otherwise | `TW11ScrollViewer` | `ContentHeight` |
| a split view with another pane ground | `TW11SplitView` | `PaneColor` |
| another layout of the content dialog | `TW11DialogForm` (return your class from `DialogFormClass` of a `TW11ContentDialog` descendant) | `BuildDialog`, `LayoutDialog` |
| a teaching tip with other content | `TW11TeachingTipWindow` | `LayoutTip` (place the parts relative to the body at 0, 0 and return its size), `PaintTip`, `PaintShadow`; its parts work as any control's (`PartAt` / `PartClick`) |
| a button of another shape | `TW11CustomButton` | `FrameColors`, `PaintContent`, `CornerRadius` |
| a text field with buttons (a search box, a path box) | `TW11CustomEditHost` | `ButtonCount`, `ButtonVisible`, `ButtonIcon`, `ButtonClick`, `EditKeyDown`; `PlaceholderShown` when the field shows something else while its edit is empty |
| a field with a header of your own | `TW11HeaderedControl` | `PaintContent` (call `PaintHeader`), use `FieldRect` |
| a value control (a rating, a gauge) | `TW11CustomRange` / `TW11CustomProgress` | `PaintContent` / `PaintProgress`; read `Fraction` |
| a list of items laid out your way (a ribbon, a gallery) | `TW11CustomItemsControl` | `LayoutItems` (`SetItemRect`), `PaintItem`; maybe `Selectable`, `ControlPartAt` / `ControlPartClick`, `ItemSubPartAt` / `ItemSubClick` |
| a container (a group box, a settings card) | `TW11CustomPanel` | `PaintSurface`, `ContentInsets` |
| a card that draws more round itself (a glow, a badge outside it) | `TW11Card` | `PaintSurface` (draw, then `PaintCardAt` at a smaller rectangle), `ContentInsets` |
| a panel with a layout of its own (a dock panel, a masonry grid) | `TW11LayoutPanel` (`W11Panels`) | `Arrange` (place the children with `PlaceChild` / `PlaceAxes`), maybe `ChildBefore`, `MeasureContent` (for `AutoSize`) |
| a grid that sizes its tracks otherwise | `TW11Grid` | `SolveAxis` |
| a viewbox that scales otherwise | `TW11Viewbox` | `ComputeScale` |
| a header of another look | `TW11HeaderedContent` | `HeaderSize`, `PaintHeader` |
| an image placed otherwise | `TW11Image` | `ImageRect` |
| another shadow | `TW11ShadowPanel` | `PaintShadow`, `EffectiveOpacity`, `ShadowMargin` |
| a colour picker of another layout (a compact strip, a palette beside it) | host a `TW11ColorCore` in your control (hand it `Paint`, `PartAt`, `MouseDown` / `MouseMove` / `MouseUp`, `KeyDown`) | `PaintThumb`, `PaintPreview`; derive `TW11ColorPicker` for other fields (`LayoutFields`, `UpdateFields`, `FieldsHeight`) |
| chips of another look or with checks | `TW11TokenizingTextBox` | `PaintToken`, `TokenWidth`, `AddToken` / `RemoveToken` |
| a flyout with another frame or placement | `TW11Flyout` (return your form class from `FlyoutFormClass`) | `PlaceFlyout`; on the form `ContentPadding`, `FitContent` |
| notices laid out otherwise (a stack at the top, a toast of your own) | `TW11Notification` | `CreateBar` (a `TW11NotificationBar` descendant: its `SlideOffset`), `LayoutBars`, `HostForm` |
| a form owned by another that takes the keyboard (a flyout with edits, a small dialog) | `TW11OwnedForm` (`CreateOwned(OwnerForm)`) | the usual form methods; rounded corners and a shadow come with it |
| a designed control shown in a flyout or dialog for a while | `TW11ContentLoan` | - (`Lend` to the window's surface, `GiveBack` when it closes; freeing the loan gives it back too) |
| a tray icon with another menu or icon | `TW11TrayIcon` | `DoContextMenu`, `IconHandle`, `DoClick` |
| system notifications of another layout (a header, a second group of texts), other reactions, or another way on older Windows | `TW11SystemNotification` | `BuildXml` (the toast schema's XML; keep the ids it documents for the buttons, the input and the progress bar), `DoClick`, `DoButtonClick`, `DoDismissed`, `DoFailed`, `ActivateProgram`, `ShowFallback`, `RegisterApp` |
| a gauge of another look (a half circle, a battery) | `TW11RadialGauge` | `GaugeRect`, `PaintTrack`, `PaintNeedle`, `PaintValue`, `ValueAt`; `StartAngle` / `SweepAngle` for the arc |
| a pie of another kind (a ring per series, labels on the slices) | `TW11CustomChart` | `PaintPie`, `SliceColor`, `SliceCaption`, `SliceAt` |
| a text field whose inner edit is another window (several lines, every key) | `TW11CustomEditHost` | `InnerEditClass` (a `TW11InnerEdit` descendant with its `CreateParams` / `WndProc`) |
| a field with a list under it that follows the text (a path box, a tag box) | `TW11CustomAutoSuggestBox` | `Matches`, `ListWanted`, `ListSelection`, `Submit`; publish what you need |
| a text area of another look (lines, a gutter) | `TW11TextArea` | `TextRect`, `PaintPlaceholder` |
| a shortcut box that records other keys or draws other caps | `TW11HotkeyBox` | `Accepts`, `KeyPressed`, `KeyCaps`, `KeyCapWidth`, `PaintKeyCap` |
| a range picker with another text or range look | `TW11DateRangePicker` (`RangeText`); `TW11RangeCalendarFlyout` from `CreateFlyout` | `PaintRange`, `RangeColors` |
| a palette over other commands (files, symbols) | `TW11CommandPalette` | `GatherCommands` (call `AddCommand` for each), `MatchScore`, `RunCommand`; `PlaceWindow` for another place |
| palette rows of another look | `TW11CommandPaletteList` | `PaintRow`, `PaintMatchedText` |
| fuzzy matching of your own lists | `W11FuzzyMatch(Query, Text, Hits)` | - |
| a tabbed bar laid out otherwise | `TW11TabbedCommandBar` | `TabStripHeight`, `CommandRect`, `LoadCommands`, `CommandClick` |
| a pager of another look (dots and numbers, a compact one) | `TW11Pager` | `PageSlots` (which pages show), `PaintPageButton`, `NavButtonShown` |
| chips of another look (pills, avatars) | `TW11ChipGroup` | `PaintChip`, `ChipWidth`, `ChipHeight`, `ChipIcon` |
| steps of another look (a vertical list, numbers in squares) | `TW11Stepper` | `PaintMarker`, `PaintConnector`, `PaintCaption`, `MarkerSize`, `StepClickable`; `LayoutItems` for another arrangement |
| a status bar with panels of your own kind | `TW11StatusBar` | `PaintPanel`, `PanelContentWidth`, `LayoutPanels`, `PanelClick` |
| a panel that docks otherwise (a dock side of its own property) | `TW11DockPanel` | `DockSide` |
| a splitter that finds or limits its pane otherwise | `TW11Splitter` | `FindControl`, `AcceptSize`, `Moved`, `PaintContent` |
| list / details with rows of your own or another details source | `TW11ListDetailsView` | `CreateList` (a TW11ListView descendant), `CurrentDetails`, `UpdateDetails`, `PaintBackBar` |
| a drop zone of another look or for other files | `TW11DropArea` | `FileMatches`, `FilesDropped`, `LayoutParts`, `PaintFrame`, `PaintParts`, `Browse` |
| a drop-down list of your own | use `TW11PopupList` | fill it with `AddItem` / `AddSeparator` (and `ItemPtr` for checks, shortcuts, images), show it with `Popup`, handle `OnSelect`; pass the keys on (`MoveHot`, `ChooseHot`, `CloseUp`); a descendant's `ItemFont` gives a row a font of its own |
| a menu from code | `W11ShowMenu(Items, Anchor, Owner)` | any `TMenuItem`'s items; returns after the chosen item's `Click` |
| swatches of another arrangement or look | `TW11ColorSwatches` | `CellRect`, `PaintSwatch`, `PaintCustomButton`; `OpenCustom` for another way to pick a colour |
| a font list of another source or sample | `TW11FontPicker` | `FillFonts`, `Matches`, `FontSampleSpec`; its list, `TW11FontList`, draws a row through `ItemFont` |
| a masked box with other slot kinds | `TW11MaskedTextBox` | `Accepts` (the characters a slot kind takes); `Slots` and `PasteText` work on the slots |
| a value in segments that drops looping columns (an angle, a size) | `TW11CustomTimePicker` | `SegmentTexts`, `CreateFlyout` / `PrepareFlyout`; the flyout a `TW11TimeFlyout` (`SetColumns`, `ColumnIndex`, `ValueText`) |
| a duration of other parts or texts | `TW11DurationPicker` | `PartText`, `SegmentTexts`; `TW11DurationFlyout.ValueText` |
| a tree list over data of your own, or cells or headers of another look | `TW11TreeList` | `GetCellText` (or `OnGetCellText`), `PaintCell`, `CreateHeader`; `Sort` / `OnSort` to order the nodes |
| column headers over any columns (a list with columns of your own) | `TW11ColumnHeader` | `PaintColumn`; set `Columns` and `Offset`, handle `OnColumnClick` |
| a property grid of another look, or editors of your own | `TW11PropertyGrid` | `ValueText`, `PaintCategory`, `PaintProperty`, `PaintValue`, `PaintDescription`; `CreateEditor` / `EditorValue` |
| a feed of another look (cards, avatars) | `TW11Timeline` | `ItemHeight`, `PaintItem`, `PaintMarker`, `PaintDay`, `DayText`, `TimeText`, `MarkerColor` |
| an accordion laid out otherwise, or one that refuses a change | `TW11Accordion` | `Arrange`, `ExpandedChanged` |
| a busy cover of another look (a bar instead of the ring, a blur) | `TW11BusyLayer`, returned by a `TW11BusyOverlay` descendant's `CreateLayer` | `CardRect`, `LayoutParts`, `PaintCard`, `TakeSnapshot` |
| an empty view laid out otherwise | `TW11EmptyState` | `LayoutParts`, `PaintAction`, `DoAction` |
| a KPI card arranged otherwise | `TW11MetricTile` | `PaintContent`, `ChangeColor`, `ChangeText`, `LayoutSparkline` |
| a heat map with other shades or cells | `TW11HeatMap` | `Level`, `LevelColor`, `PaintCell`, `CellSize`, `CellGap`, `PaintLabels`, `PaintLegend` |
| thumbnail buttons with icons of your own | `TW11ThumbnailButtons` | `ButtonIcon`, `Click`, `TaskbarWindow` |
| a jump list from another source (recent projects, accounts) | `TW11JumpList` | `BuildList` (append your categories), `CreateLink` |
| glyph images in other colours or of another look (a badge, a second colour) | `TW11GlyphImageList` | `GlyphArgb`, `DrawStrip` |
| a layout that adapts to something else (the height, the aspect) or sets other properties | `TW11AdaptiveTrigger` | `StateForWidth`, `ApplyState` / `RevertState` |
| a component of yours that follows a form's messages (its size, its activation) | `W11ListenWindow(Control, Listener, After)`, `W11UnlistenWindow(Control, Listener)` | - (one hook per window for every listener; one before the window's own procedure may set `Handled`, one after it sees `Msg.Result`) |
| a severity's colours and icon (a status dot, a marker) | `W11SeverityColors(Palette, Severity, Fill, IconColor, Icon)` | - |
| a composer that leaves a control out or composes it otherwise | `TW11BackdropComposer` (return yours from `TW11Window.CreateComposer`) | `Composes`, `Layers`, `PaintsIntoDC`, `RepaintsAfterInput`; `Render`, `PaintComposed`, `FixFrame` |
| a control that paints into a standard control's DC outside `Paint` (its ground) | - | in a composer's pass (`W11GroundPass`) flatten the drawing over `W11GroundPassColor` (`TW11Painter.Flatten`), as `TW11Control.Paint` and its erase do |

A find box, for example, is a text box with a search button (the palette's `TW11SearchBox` does more:
suggestions, a shortcut that reaches it):

```pascal
type
  TMyFindBox = class(TW11CustomEditHost)
  private
    FOnSearch: TNotifyEvent;
  protected
    function ButtonCount: Integer; override;
    function ButtonIcon(I: Integer): TW11Icon; override;
    procedure ButtonClick(I: Integer); override;
    procedure EditKeyDown(var Key: Word; Shift: TShiftState); override;
  published
    property PlaceholderText;
    property Text;
    property OnSearch: TNotifyEvent read FOnSearch write FOnSearch;
  end;

function TMyFindBox.ButtonCount: Integer;
begin
  Result := 1;
end;

function TMyFindBox.ButtonIcon(I: Integer): TW11Icon;
begin
  Result := icoSearch;
end;

procedure TMyFindBox.ButtonClick(I: Integer);
begin
  if Assigned(FOnSearch) then FOnSearch(Self);
end;

procedure TMyFindBox.EditKeyDown(var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    ButtonClick(0);
    Key := 0;
  end;
end;
```

### 8.7 A theme-aware object that is not a control

Any object can follow the theme: register it with `W11ThemeManager.AddClient(Self)` (remove it
with `RemoveClient` before it is freed) and give it a message method:

```pascal
procedure CMW11ThemeChanged(var Msg: TMessage); message CM_W11THEMECHANGED;
```

`Msg.WParam` is 1 when the mode (light / dark) changed. TW11Window does exactly this.

### 8.8 Registering them

Register your controls in a design-time package of your own that requires `W11Components` and
`designide`. Their `TW11Icon` properties get the icon editor and their `TW11CustomItemsControl`
descendants the items editor without further code. Palette bitmaps: a `.dcr` with a 24 x 24
bitmap named after each class in capitals (`W11Reg.dcr`'s are drawn from the icon font, Segoe Fluent
Icons, as the controls draw their glyphs).

Rules the components keep, and yours should too:

* **No fixed pixels**: sizes through `Scale`, kept sizes through `ScaleMetrics`.
* **No colours of your own** unless the user sets them: take them from `Palette`.
* **Paint through the painter**, never with the VCL's `Canvas` (GDI writes no alpha).
* **A property that the constructor sets** to something else than the type's default needs
  `default` with that value (as `Align` of the navigation view), or the form file stores it wrongly.

## 9. Limits

* `TW11ComboBox` is not editable: `TW11EditableComboBox` is (on the suggest box). The text area wraps or not, with no rich text.
* The scroll viewer and the list, grid and tree views scroll vertically only (the data grid and the
  tree list both ways); the tree's nodes made in code are not written back to `Lines`.
* The tree list does not sort: a click on a header calls `OnSort` and shows the column and the
  direction; the program puts its nodes in that order (by making them again: a node cannot move
  among its siblings).
* The data grid's built-in sort compares texts (numbers as numbers) and does not sort a virtual
  grid (`OnGetCellText`): sort its store in `OnSort`. A viewbox does not scale its children in the
  designer.
* High-contrast themes are not followed: the controls keep the light or dark palette.
* Hover and press changes are immediate; checks, toggles, the navigation pane, the expanders, the
  split view's pane, the selector's pill, scrolling and indeterminate progress animate - all but the
  indeterminate progress only while Windows' animation effects are on.
* A collapsed expander's controls stay in the tab order.
* On a backdrop the caret of a text field looks faint where its edit is no layered window
  (`ComposeStandardControls` off, or a program whose manifest does not say Windows 8).
* The VCL's own controls on a backdrop: what stays as GDI draws it is in section 6 (a track bar's
  ticks, Windows' light look); a control that paints into its own window only (an ActiveX control)
  is best left out of the composition (`TW11BackdropComposer.Composes`).
* Before Windows 10 a glyph code that is not in `W11IconPaths` (section 7) draws nothing: the icons of
  `W11IconNames` and the components' own are there, any other code is not.
* In Win64 programs a `TW11GlyphImageList` holds one size, drawn for its form's DPI when it is built: RAD Studio's
  image list has no images for other scales, so on a monitor of another scale its images keep their size in pixels.
* A system notification's events reach the program while it runs: a toast left in Notification Center by a program that
  has ended does nothing when it is clicked (Windows would need a COM server of the program's to start it). Windows
  shows the toasts of a program that is not packaged under its AppUserModelID, which the component registers in the
  user's registry at its first `Show` (`UnregisterApp` takes it away, an uninstaller should too).
* `TW11PopupMenu` shows items' glyphs (`OnGetIcon`) or images (`Images`); an item's own `Bitmap`
  is not drawn.