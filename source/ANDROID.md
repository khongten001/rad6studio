# Android programs with D6 Studio

## Android programs

D6 Studio builds Android programs from Delphi 6 Pascal and Delphi 6's forms by itself: its own compiler turns the program and its units into Android's bytecode (DEX), and D6 Studio writes and signs the package (`.apk`), installs it on a device and debugs it there. It needs neither RAD Studio, nor Free Pascal, nor Android's SDK. Choose Help|Android Programs to read the same text as one page, `ANDROID.md`, on its Preview tab.

**Note:** Android programs are experimental: what D6 Studio builds may change from one version to the next, and its compiler does not take all of Delphi 6's Pascal (see The language on Android).

D6 Studio also builds Android programs from C++Builder 6's C++ (a first version, a subset) - see
[C++ programs](#c-programs).

### What you need

- D6 Studio, installed by its Setup into your Delphi 6. The Android runtime comes with it, as sources in Delphi 6's `Source\Android`.
- To run and debug: an Android device with Android 7.0 or later and *USB debugging* on (Settings|Developer options on the device), or an Android emulator, and Android's platform tools. D6 Studio finds `adb.exe` on the PATH or in the Android SDK's `platform-tools`. Building the package needs none of them.

### The topics of this book

- Your first Android program: making, building and running a program.
- Applying form changes to a running program: a running program's forms changed without building it again.
- Android General page (Project Options) and Android Appearance page (Project Options): the package's options and the program's look.
- Forms and controls on Android and Several forms, drawing and input on Android: the controls on the device; several forms, dialogs, the application's events, drawing, touch and keys.
- The language on Android: Delphi 6's Pascal on Android - what is there, what is not, what differs.
- The Android runtime's units, Sockets on Android, HTTP and HTTPS on Android, Databases on Android, XML on Android and The device's features: the runtime's units.
- Android libraries: `.aar` files of your exports for the apps Android Studio makes.
- Debugging Android programs and Logcat window: the debugger and the device's log.
- Releasing an Android program: a release, on a build server too, and on Google Play.

Setup installs that file in Delphi 6's `Bin`, with an entry in the Start menu.

## Your first Android program

To make an Android program:

1. Choose File|New|Android Application, or Android Application in File|New|Other... (New Items). The new project has a phone-sized form (360 x 640) whose target platform is Android.
2. Design the form with Delphi 6's components. While the page shown belongs to an Android project, the Components view and the palette offer only the components the Android runtime has (Forms and controls on Android).
3. Choose Run|Run (F9). D6 Studio compiles the program, writes `<project>.apk` into the output folder, installs it on the device `adb` reaches and starts it under the debugger. The first time, the device asks you to allow USB debugging from this computer.

Any program becomes an Android program when *Target platform* on the Application page of Project Options is Android. Its options are on the General and Appearance pages under Android in Project Options.

### Compile, Build and Run

Compile, Build and Run compile the sources as the editor and the designer have them, saved or not. Compile and Build write the project's `.apk` into its output folder. Run, and Run Without Debugging, build the package, install it on the device and start it; what `adb` writes appears in Messages. Run starts it under the integrated debugger (Debugging Android programs); Run Without Debugging starts it alone. Run|Android Device chooses the device when several are attached (Logcat window). While the program runs, Run|Apply Form Changes gives it what you changed on its forms, without building and installing it again (Applying form changes to a running program).

A console program's `Writeln` lines show on the device's screen and in Android's log under the tag `D7` (`adb logcat -s D7`, or the Logcat window).

## Applying form changes to a running program (Run|Apply Form Changes)

While your Android program runs on the device - started by Run or Run Without Debugging -, you can change its forms in the Form Designer and see the changes in the program at once, without building and installing it again: choose Run|Apply Form Changes (Shift+Alt+F10). The program keeps its state - what was typed, checked or chosen stays -, and its forms change where they are.

D6 Studio compares the forms, as the designer and the editor have them, saved or not, with the forms the running program was built with. It compiles only the properties that changed into a small part of the program, puts it into the program's files on the device and tells the program to load it. Every form the program has made, and every frame on them, takes the new values and is laid out again. The status bar says how many forms changed, or *No form changes to apply.*

Some changes need a new package. D6 Studio then says which and offers to run the program again:

- a component added, removed, renamed, moved into another parent or of another class;
- a property set back to its default value (the form's text no longer gives it);
- another picture, glyph or image list;
- an event given another method;
- a form or frame that the running program does not have.

Under the debugger the program takes the changes too; to see a change that needs a new package, reset the program and run it again.

**Note:** Apply Form Changes changes the forms only: changes to the code take effect at the next Run. A property's new value replaces the one the program gave it: a changed Caption replaces the text the program wrote there, changed Items replace the list's items.

**Note:** The program must be debuggable (Debuggable on the Android General page, the default): only such a program lets D6 Studio write into its files.

## Android General page (Project Options) (Project|Options)

Use the General page under Android in Project Options to describe the package of an Android program; its look is on the Appearance page beside it. Choose Android in the tree to open it at this page. The pages can be set whatever *Target platform* on the Application page says, so a project's Android options can be ready before it is switched to Android. For the default options (Project|Options with no project open) they set what a new Android program starts with - all but its package name and label, which are greyed there.

### Package

| Option | Description |
|---|---|
| Package name | The program's name on Android, such as `com.example.hello`: a device keeps one program of each name. A new project's is `org.d6studio.` and the project's name. |
| Label | The name under the program's icon. Empty: the project's name. |
| Version code | A whole number that a newer version of the program must raise: Android installs a package over another only with a code at least as high. |
| Version name | The version users see, such as `1.0`. |
| Minimum SDK | The oldest Android the program installs on, as its API level: 24 (Android 7.0) by default, the lowest D6 Studio's packages support. |
| Target SDK | The Android version the program is made for, as its API level: 35 by default. |
| Debuggable | The package allows a debugger to attach. On by default; turn it off for a release. |

### Permissions

What the program asks Android for, one a line, such as `android.permission.INTERNET` or `android.permission.VIBRATE`.

### Signing

| Option | Description |
|---|---|
| Keystore (PKCS #12) | The keystore whose key signs a release: a `.p12` or `.pfx` file, or a keystore of Android's tools in that format. Browse... chooses it; a file below the project's folder is kept as a relative path. Empty: D6 Studio's debug key, one for all your copies of D6 Studio and kept when you install it again (`%LOCALAPPDATA%\D6Studio\Android\debug.key`, made the first time), so that a program built anywhere updates the one installed on a device. |
| Also write an App Bundle (.aab) for Google Play | Each build writes the program's App Bundle beside its `.apk`, signed by the same key: the package Google Play takes, from which it makes the packages it installs. Sign it with a keystore of your own - your upload key - and turn *Debuggable* off: the build warns when either is not so. |

D6 Studio asks for the keystore's password at the first build of a session and keeps it in memory only; the environment variable `D6BUILD_KEYSTORE_PASSWORD` gives it without asking, as for d6build. A key must be RSA.

The program's launcher icon is its icon on the Application page.

## Android Appearance page (Project Options) (Project|Options)

Use the Appearance page under Android in Project Options to choose how an Android program looks: its theme, its controls' look and its top app bar, the bar at the top of the screen that shows the form's caption. The page can be set whatever *Target platform* on the Application page says; its options take effect when the platform is Android.

### Look

| Option | Description |
|---|---|
| Theme | *Follow the device* (the default): the program is light or dark as the device's theme is, and switches with it while it runs. *Light* or *Dark*: always that one. In the dark theme Delphi's system colours (`clBtnFace`, `clWindow`, `clWindowText` ...) are dark and the controls' frames and marks take Material 3's dark colours; a colour of the program's own stays as it is. |
| Controls | *As designed* (the default): the controls look as in the Form Designer, at its places and sizes, drawn in Material 3's look. *The device's*: buttons, edits, memos, check boxes, radio buttons, combo boxes and date and time pickers are Android's own, as the device's theme draws them - the system's look on a Pixel, One UI's on a Samsung -, with their padding and touch size: each grows to the height its widget needs and the controls below it in the same parent move down, a control beside it staying centred on it; the group or panel around them and the form grow as much, and the form scrolls when it gets taller than the screen. The other controls keep the designed look. See Forms and controls on Android. |

### Top app bar

| Option | Description |
|---|---|
| Background | *The theme's* (the default): the bar as Android's theme draws it. *The primary colour*: the theme's primary colour - the device's own on Android 12 and later -, light or dark with the theme. *This colour*: the colour in the box beside it. *None*: the program has no top app bar, and its forms have the whole screen. |
| Title colour | *The background's* (the default): the colour that reads on the bar - on the primary colour its on-primary colour, on a colour of your own black or white, whichever stands out. *This colour*: the colour in the box beside it. |
| Subtitle | A second, smaller line under the title, in the title's colour, on every form. Empty: none. |
| Elevation (dp) | The shadow under the bar, in density-independent pixels; 0 draws none. Empty: the theme's shadow. |

The title is the caption of the form shown, and changes when the form's Caption does. A form shown over the main one gets a back arrow at the left of the bar: a tap closes the form, as the Back key does. A TAppBar on a form (the palette page Material Controls, Material controls) gives the bar its own title, subtitle, menu or back icon and actions while that form is shown.

## Forms and controls on Android

On the device the controls are Android's own views at the form's places, at their designed sizes, drawn in Material 3's look (or in the device's own: below) - filled rounded buttons, outlined fields, Material's check boxes, radio buttons and drop-down arrows - in the phone's own colours (Android 12 and later), their texts in the form's font. A disabled control is drawn faint, as Material draws it. Each control's text, check mark and frame lies where the Form Designer draws it. Events and OnCreate work as in Delphi; properties Android's views do not have are left out. An & in a caption marks its shortcut and is not shown, as in Delphi. Save forms as text, not binary.

### The form on the screen

The designed form is what the device shows: the form and its controls, with their fonts, are scaled together so that the form's width is the screen's on every phone, larger or smaller than the design. A taller screen gives the form more height, which Align and Anchors use, and a form taller than the screen scrolls. With AutoScroll on (Delphi's default) it scrolls far enough for every control, as on Windows: controls below the form's client area, and those aligned to its bottom under them. The form's own controls aligned to its top or bottom - a tool bar, a status bar - stay at the screen's edges while the rest scrolls between them, as long as they take no more than half the screen's height. Turned sideways, the form fills the wider screen. Switching to another app and back keeps the form as it was, and the program's block runs once, as on Windows, also when Android makes the program's window again.

A new form of an Android project has AutoScroll off, so that its file keeps the size of its client area (ClientWidth, ClientHeight), the width the device fills; a form made in Delphi 6, which keeps only the window's size, is given the client area Windows leaves inside its frame. A label sized to its text (AutoSize) is as wide as its text in the phone's font, which is wider than the designer's.

### The device's look

With *Controls* The device's on the Appearance page, buttons, edits, memos, check boxes, radio buttons, combo boxes and date and time pickers keep the look the device's theme gives Android's widgets, with their padding and touch size, in place of the Form Designer's. Each is made as tall as its widget needs - a memo as its widget's minimum - when the form is created, and the controls below it in its parent move down by as much: a row of controls by the most any of them grew, a stack of them by their sum, and a control beside one that grew more - a label beside an edit - stays centred on it. A group box, panel or frame holding them grows too, and so does the form, which scrolls when it is taller than the screen. Aligned and anchored controls keep their alignment. The other controls - list boxes, panels, page controls, grids, tree views and those the runtime draws - keep the designed look. Only the controls of the form's file grow: a control made in code keeps the size it is given.

### Light and dark

A program follows the phone's theme (*Theme* on the Appearance page). In the dark theme Delphi's system colours are dark - clBtnFace and clWindow Material's dark surfaces, clWindowText and clBtnText light -, and the frames, marks and buttons take Material's dark colours, as do the title bar, the message boxes and the menus. A colour of your own (clWhite, $00E0FFFF) stays as it is, so a form with colours of its own may want *Theme* Light. A switch while the program runs keeps everything as it was - the forms, a dialog form, a message box waiting for its answer - in the new colours, and tells OnSettingChange (Several forms, drawing and input on Android).

### The controls

- TLabel, TButton, TEdit and TMemo (OnChange), TCheckBox and TRadioButton (one checked among those of its parent);
- TListBox (OnClick on a tap) and TComboBox (Android's drop-down list: OnChange; it always shows an item, the first while none is chosen, and takes no text of its own);
- TGroupBox, TRadioGroup (its Items as radio buttons in its Columns: OnClick), TPanel and TBevel;
- TImage (its picture goes into the package: BMP, PNG, JPEG, GIF or icon, stretched, centred or at its size as in Delphi; Picture.LoadFromFile loads another, and its Canvas draws on its bitmap), TPaintBox (its OnPaint draws on its Canvas), TTimer and TApplicationEvents;
- TMainMenu (the menu of the screen's title bar; its items with items are submenus, and a menu of one top item, such as File, shows that item's items there) and TPopupMenu (shown by a long press on its control);
- TScrollBar (its arrows step SmallChange, its track LargeChange, its thumb drags - OnScroll with Delphi's scroll codes, OnChange -; PageSize sizes the thumb), TStaticText (BorderStyle's frame), ExtCtrls' TLabeledEdit (EditLabel beside it, LabelPosition, LabelSpacing) and TColorBox (Delphi 6's colours in its Style's groups and names, a swatch each; Selected); a label's Alignment and Layout; Hint with ShowHint as Android's tooltip, shown by a long press;
- ActnList's TActionList and TAction: a control's or a menu item's Action gives it the action's Caption, Enabled, Visible, Hint and Checked, and a tap runs OnExecute (the list's OnExecute first); OnUpdate runs while the program is idle (Application.OnIdle and TApplicationEvents' OnIdle too), an action without OnExecute is disabled then, as in Delphi 6, and AutoCheck and GroupIndex check them. Not available: shortcuts, the standard actions;
- ComCtrls' TPageControl with its TTabSheets (a tap on a tab: OnChanging, OnChange), TProgressBar, TTrackBar (a drag of its thumb: OnChange), TStatusBar (its Panels, or SimplePanel's SimpleText) and TListView in its report view (Columns and Items; a tap on a row: OnChange, OnSelectItem, OnClick) - Material's tabs, linear progress and slider, drawn where the designer has Windows' parts;
- TShape (in its Pen and Brush, as Delphi draws it), TSplitter (a drag sizes the control before it: OnCanResize, OnMoved) and TScrollBox (its controls scroll when they reach past it);
- Buttons' TSpeedButton (Material's outlined button; Down, GroupIndex and AllowAllUp as in Delphi; Flat) and TBitBtn (a Kind's caption, ModalResult and Material icon, or its Glyph - the colour of its bottom left pixel transparent);
- ComCtrls' TUpDown (a tap on a half steps Position, held it repeats; its Associate edit shows it), TDateTimePicker (a tap opens Android's date or time dialog: OnChange; its Format in Windows' codes, else the short date or the time) and TTreeView (its Items from the form or added in code; a tap on a node's arrow expands or collapses it, on its row selects it; a drag scrolls it; Images);
- CheckLst's TCheckListBox (a tap on an item's check box changes it - OnClickCheck -, on its text chooses it; Checked, State with AllowGrayed), Grids' TStringGrid and TDrawGrid (a drag scrolls the cells past the fixed ones, a tap selects one - OnSelectCell -; with goEditing a tap on the selected cell edits it in an input box; OnDrawCell) and TImageList (its images taken from the form; Draw, GetBitmap - a speed button's Glyph -, AddMasked);
- ComCtrls' TToolBar and its TToolButtons (ButtonWidth x ButtonHeight each, a drop-down 15 pixels wider; Images, ShowCaptions and List; tbsCheck and Grouped stay down; a tap on a drop-down's arrow opens its DropdownMenu, on a MenuItem's button that item's items), TTabControl (Tabs and TabIndex; a tap on a tab: OnChanging, OnChange; its controls lie under the tabs), THeaderControl (its Sections' texts; a tap is OnSectionClick, a drag of a section's right edge sizes it - OnSectionTrack, OnSectionResize), TMonthCalendar (a tap on a day sets Date and calls OnClick, the arrows turn the month; FirstDayOfWeek, ShowToday) and TRichEdit (a memo whose SelAttributes - Color, Name, Size, Style - colour, size and style the selected text; DefAttributes the whole text; Paragraph's Alignment; FindText). A rich edit's Lines are its text: formatting is not kept when they are read or set, and no file of rich text format is read;
- Mask's TMaskEdit (EditMask as Delphi 6's: what is typed goes into the mask's places, its literals stay; Text without them when the mask says so, EditText with them, ValidateEdit) and MaskUtils' FormatMaskText; ValEdit's TValueListEditor (its Strings' Name=Value lines in a grid under TitleCaptions; Keys, Values, FindRow, InsertRow, DeleteRow; a value edited in its cell changes its line);
- Dialogs' TOpenDialog and TSaveDialog (Android's document picker, for the types of the Filter's masks at FilterIndex; ofAllowMultiSelect picks several), TColorDialog (Windows' basic colours and the 16 of CustomColors), TFontDialog (face, style, size and - with fdEffects - strikeout, underline and colour, a sample), TFindDialog and TReplaceDialog (modeless: OnFind, OnReplace with frFindNext, frReplace or frReplaceAll in Options, the form beneath still in use); a colour box's Custom... opens the colour dialog;
- the controls of the palette page Material Controls - switch, slider, text field, search bar, card, chips, segmented button, floating action button, progress circle, list, badges, bottom navigation, tab bar, snackbar, navigation drawer, bottom sheet, and date and time pickers: see Material controls;
- MPlayer's TMediaPlayer: FileName - a file, or an http:// or https:// address - opened, played, paused, stopped, moved through (Position and Length in milliseconds; Step and Back by Frames, a tenth of the length unless set), Notify and OnNotify, a video shown in Display (DisplayRect, else fitted in its proportions), its buttons with AutoEnable's states. Recording, Eject and Save are not available.

A document the open dialog picks is copied into the program's cache folder: FileName and Files are the copies' paths, so `LoadFromFile` and `TFileStream` read them as on Windows. FileName of the save dialog is a file in that folder too, and each time the program has written and closed it - `SaveToFile`, a `TFileStream` freed - its bytes go to the document the user chose. InitialDir and Title are kept but not shown: the picker remembers the folder used last.

An edit and a memo have SelStart, SelLength, SelText, SelectAll, ClearSelection, Clear and the clipboard's CopyToClipboard, CutToClipboard and PasteFromClipboard, and HideSelection (off: the selection stays visible while a dialog is in front - Android shows it only in the focused edit otherwise); every control has SetFocus, Focused and CanFocus. A form made in code is `TForm.CreateNew(Owner)`, as in Delphi 6.

### Frames

A `TFrame` of your project works as in Delphi 6: put it on a form from the palette's *Frames* - the form's text holds it `inline`, with what you changed on that form (a caption, an event of the form's) over the frame's own -, or make it in code: `F := TMyFrame.Create(Self); F.Parent := Self;`. Its controls are the frame's components, made from its own form file with it, and its event handlers are the frame's methods unless the form gives one of its own.

## Material controls

The palette page *Material Controls* holds controls that Android programs have and Delphi 6 has not, drawn as Material 3 draws them in the phone's colours, light or dark. They are units of the Android runtime, `MaterialCtrls` and `MaterialRoles`, compiled with the program like the others. Setup installs them for Windows too - the packages that put them on the palette, their units on the library path -, so the Form Designer shows each as the device does, and a Windows program can use them as well, at any scale of the screen. Their texts take the form's font; on Windows a form's MS Sans Serif is drawn in Roboto, Android's typeface, which Setup installs with them.

### The controls

- TSwitch: an on / off switch at the right with its Caption at the left (Alignment taRightJustify: the switch first); a tap turns Checked and calls OnClick;
- TSlider: a value between Min and Max (Position), dragged or tapped; Frequency steps it, ShowValue shows it over the thumb while it is dragged; OnChange;
- TTextField: an outlined text field whose Caption is its label - inside the field while it is empty, small on its frame once it has the focus or a text -; Text and OnChange, Edit the edit inside;
- TSearchBar: a rounded bar for a query - its LeadingIcon (the magnifier by default; a tap calls OnLeadingClick), Caption as the hint while it is empty, an x that clears the query once it has one; Text and OnChange, and OnSearch when Enter or the keyboard's search key is pressed;
- TCard: a rounded surface that holds controls - Kind ckElevated (a shadow under it), ckFilled or ckOutlined;
- TChip: a compact choice - Kind chAssist (an action with an Icon), chFilter (Checked, a check mark while on), chInput (its x calls OnRemove) or chSuggestion; OnClick;
- TChipGroup: a row of filter chips, one per line of Items - ItemIndex the one chosen, or with MultiSelect any of them, Checked[Index]; OnChange;
- TSegmentedButton: two to five choices side by side in one outlined button, its Items each a caption and an Icon (or ImageIndex of Images) - ItemIndex the one chosen, a check mark in front of it, or with MultiSelect any of them, Checked[Index]; OnChange;
- TFloatingActionButton: the round button of a screen's main action, its Icon (miAdd by default) or an image of Images, with a Caption beside it when it has one; OnClick;
- TCircularProgress: a progress circle - Position of Max -, or turning while Indeterminate;
- TMaterialList: a list of Items, each a headline (Caption), a supporting Text under it, an Icon (or ImageIndex of Images) at its left and a Trailing text or Badge at its right; Dividers draws lines between them. A drag scrolls the list when its rows are taller than it; a tap sets ItemIndex and calls OnItemClick with the item's index;
- TBadge: a small red badge to lie over another control's corner - Value 0 a dot, else the number (999+ above 999);
- TBottomNavigation: the bar of a program's destinations at the form's foot, its Items each a caption and an Icon (or ImageIndex of Images); a tap sets ItemIndex, shows the page of that index of its PageControl and calls OnChange;
- TTabBar: Material's tabs, one per line of Tabs; a tap sets TabIndex, shows that page of its PageControl and calls OnChange;
- TAppBar: the top app bar of the form it is on (below);
- TSnackbar: a short message at the foot of the form - Show shows its Text, ShowText another - with ActionCaption's action (OnAction), gone after Duration milliseconds;
- TNavigationDrawer: the sheet of destinations at the form's left (below);
- TBottomSheet: a sheet of controls that slides up from the form's foot (below);
- TMaterialDatePicker and TMaterialTimePicker: Execute shows the phone's own date or time picker and waits for the answer - True when one was chosen, Date or Time -; MinDate and MaxDate limit the days, Clock gives the time picker 12 or 24 hours (pcDevice: the phone's setting). In a Windows program they show Windows' calendar and time picker.

The items of a bottom navigation, a navigation drawer, a list and an app bar's actions have a Badge as well: -1 (the default) none, 0 a dot, else the number - on the item's icon, at the right of a drawer's or a list's item.

TSwitch, TChip and TFloatingActionButton take an Action, as Delphi's controls do: the action's Caption, Enabled, Hint and Visible become the control's, a switch and a filter chip follow its Checked - an AutoCheck action turns with them -, the button its ImageIndex, and a tap runs it.

The icons are TMaterialIcon's: miAdd, miClose, miCheck, miMenu, miSearch, miHome, miEdit, miDelete, miShare, miSettings, miFavorite, miPerson, miBack, miForward and miRefresh.

A page control whose sheets all have TabVisible off shows no tabs, as on Windows: a TBottomNavigation or TTabBar then turns its pages. The MaterialDemo in `Demos\D6Studio\AndroidDemo\Material` is a task list made of them.

### Colours

Each control and component takes its colours from Material 3's roles - the phone's own palette, light or dark - unless you give it colours of its own. Its *Colors* property (TMaterialColors) has two: *Accent*, in place of the primary colour - a switch's track, a slider, a progress circle, a focused field's frame, the chosen tab, and, faint, a checked chip, the chosen item's pill and the floating action button -, and *Surface*, in place of its own ground - a card, a chip, a field, a bar or a sheet. clDefault, the default, keeps the role. Its texts take Font.Color when it is not clWindowText. A colour of your own stays in the dark theme.

### The top app bar

A TAppBar gives the bar Android shows above the form it is on, while that form is shown, the form's own look. The bar takes the colours of the Appearance page unless Colors.Surface gives its ground and Colors.Accent its title and icons; Elevation is its shadow in dp (-1: the page's); Style asCenterAligned puts the title and subtitle in its middle. Title (empty: the form's Caption) and Subtitle are its texts. Navigation is its icon at the left: anAuto the back arrow on a form shown over the main one, anBack always, anMenu the menu icon, which opens its Drawer, anNone none; a tap calls OnNavigate, and the back arrow without it closes the form, as Back does. Its Actions each have a Caption and an Icon (or an image of Images): ShowAs saIfRoom puts one on the bar while there is room, saAlways always, saNever in its overflow menu; Enabled, Visible; a tap calls OnActionClick with the action. A TMainMenu's items come after them. On Windows it shows nothing.

### The navigation drawer

Open slides a TNavigationDrawer's sheet over its form from the left - Header at its top, then Items, the chosen one on a pill - and dims the rest; Close takes it away (OnOpen, OnClose). A tap on an item sets ItemIndex, closes it and calls OnChange; a tap beside it closes it. Its sheet follows a drag: let go past half its width, or flung to the left, it closes, else it stays open. With SwipeOpen (the default) a swipe from the middle of the form's left edge pulls it out - Android keeps that part of the edge from its own Back gesture -, and Back closes an open drawer before it closes the form.

### The bottom sheet

A TBottomSheet is designed on the form like a panel - put its controls on it - and is hidden while the program runs until Open slides it up at the form's foot, as wide as the form and as tall as designed, over the dimmed form; Close takes it away (OnOpen, OnClose). Its drag handle (DragHandle) shows it can be dragged: a drag down past half its height, or flung down, closes it, else it goes back up. A tap on the dimmed form closes it, and Back closes it before it closes the form.

## Writing a Material control of your own

A control of your own for Android forms - one the Form Designer shows as the phone does - derives from TMaterialControl of `MaterialCtrls`, the base of every Material control; a component that shows nothing on the form itself derives from TMaterialComponent. One unit serves both: the Android compiler compiles it with your program, and Delphi 6 compiles it into your own package for the Form Designer.

### The control

Override Paint and draw on Canvas in the control's pixels. The base gives what Material's drawing needs:

- Colors (TMaterialColors): AccentOr(trPrimary) - your Colors.Accent, else the primary colour -, OnAccentOr(trOnPrimary) for what lies on it, Container and OnContainer for a faint fill of the accent and what lies on that, SurfaceOr for your own ground; RoleColor(Role) for any other of Material's roles;
- Ground, the colour behind the control; Faded(Color, Percent) for the disabled state - 38 for texts and marks, 12 for frames and fills; TextColorOf(Role), a text's colour, Font.Color when it is set;
- FillBox (a box with round corners, a fill and a frame), FillShadow (an elevated box's shadow), WriteText and WriteTextCentred, DrawIcon (a TMaterialIcon); DrawBadge and DrawIconBadge for a badge, BadgeSize its size.

Three bases serve common kinds of control: TMaterialEditControl holds an edit - its Text, OnChange, EditFocused; you place the edit in PlaceEdit - as the text field and the search bar do; TMaterialChoice keeps which of its items are checked - ItemIndex, MultiSelect, Checked, OnChange; you give ItemCount and call Toggle on a tap - as the chip group and the segmented button do; and TSheetMotion moves a sheet with the finger - drags, flings, the dimmed form under it and Back - for the navigation drawer and the bottom sheet.

The first text your Paint writes is the control's line of text in the Form Designer: another control snaps onto its baseline and, unless you wrote it with WriteTextCentred, onto where it begins. A control whose text lies in a window of its own, as TMaterialEditControl's edit, returns that control from TextLineControl.

Call Redraw from the setters of the properties that change the picture, and override MouseDown, MouseMove and MouseUp for the touches - on Android a touch keeps coming to the control until the finger is lifted, and a tap is its Click. Use the units of the Android runtime only (The Android runtime's units); `{$IFDEF ANDROID}` marks what differs.

### On the palette

Register the class in a design package of your own that requires MaterialControls, and install it. For an Android project the palette offers only the runtime's components, and besides them the classes derived from TMaterialControl and TMaterialComponent - yours. Put the unit's folder on the project's search path (*Project | Options | Directories/Conditionals*), so that the Android compiler finds its source.

## Several forms, drawing and input on Android

### Several forms and dialogs

`Show` puts a form over the one before it, filling the screen at its own designed width; a form whose `BorderStyle` is `bsDialog` floats instead, in a window of its own over the form beneath - its caption above its client area, at the main form's scale, in its colour with round corners. A form shown over the main one gets a back arrow in the top app bar (Android Appearance page (Project Options)). Back closes the top form (`Close`: `OnCloseQuery`, `OnClose`, then hidden or freed as its action says); Back on the main form ends the program.

`ShowModal` waits until `ModalResult` is set - by the form or by a button's `ModalResult` - and the form lets itself close, and returns it; Back on a modal form answers `mrCancel`. A button's `Default` and `Cancel` take Enter and Esc of a keyboard. `OnShow`, `OnHide`, `OnActivate` and `OnDeactivate` come as in Delphi 6. `MessageDlg`, `ShowMessage`, `InputQuery`, `InputBox` and `Application.MessageBox` are Material alerts that wait for their answer, as Delphi 6's (more than three buttons one under the other); Back answers Cancel, else No, else OK. `Application.Run` keeps the program going after an exception an event lets out: `Application.OnException`, else its message in an error box, as Delphi 6's. A modal form or dialog shown from `OnCreate` of the main form does not show: show it once the form is up (a button, a timer).

### The application's events

As a Windows program's: `Application.OnActivate` and `OnDeactivate` when the program comes to the front and leaves it (another app, the home screen, the recent apps over it), `OnMinimize` and `OnRestore` when it goes to the background and comes back, and `OnSettingChange` with `Section` `'ImmersiveColorSet'` when the phone's theme switches between light and dark, as Windows sends it. Save your data in `OnDeactivate` or `OnMinimize`: Android may end a program in the background. `Application.Active` tells whether the program is in front. Drop a `TApplicationEvents` (`AppEvnts`) on a form to have them there, as many as you like, as in Delphi 6.

### Drawing

A paint box's and a form's `OnPaint` draw on their `Canvas` (the form's under its controls), an image's `Canvas` on its picture's bitmap, a `TBitmap`'s on itself: Delphi 6's `TCanvas` - `Pen`, `Brush`, `Font` (with its `Style`), `MoveTo` and `LineTo`, `Rectangle`, `Ellipse`, `RoundRect`, `Polygon`, `Polyline`, `Arc`, `Pie`, `Chord`, `FillRect`, `FrameRect`, `TextOut`, `TextRect`, `TextWidth`, `TextHeight`, `TextExtent`, `Draw`, `StretchDraw`, `CopyRect`, `Pixels` and `ClipRect`. A control's canvas draws in the form's pixels, scaled with the form, smoothed (anti-aliased); `Invalidate` or `Repaint` has the control painted again. Outside its `OnPaint` a paint box's canvas draws nothing, and its `Pixels` read -1 (a bitmap's read its colours). A hatched brush fills as a solid one; `Pen.Mode` is not available. `TBitmap.Handle` is Android's bitmap.

### Touch and keys

A touch is the left mouse button: `OnMouseDown`, `OnMouseMove` and `OnMouseUp` of the control touched, in its pixels, with `ssLeft` held while the finger is down. A control without taps of its own keeps the touch to its end, as a Windows control keeps the mouse captured - its moves come to it past its edges, and the form does not scroll under it -; a button's or a panel's taps still come as `OnClick`, after `OnMouseUp`.

The keys of a keyboard attached to the device are `OnKeyDown`, `OnKeyPress` and `OnKeyUp` of the control that has the focus - the form's own when none has it -, with Windows' virtual keys (`VK_RETURN`, `VK_LEFT`, `Ord('A')` ...; `Windows` declares them), the shift state and the characters Windows gives (Enter `#13`, Backspace `#8`, Ctrl+A `#1`); with `KeyPreview` the form has them first. Setting `Key` to 0 or `#0` takes the key or the character, as in Delphi; a character changed in `OnKeyPress` is typed changed. The characters typed into an edit or a memo with the soft keyboard come as `OnKeyPress` (a pasted text's too), without `OnKeyDown` and `OnKeyUp`; `OnChange` follows every change of the text, typed or set. Enter stays in an edit, as in Windows. Android's own keys - Back, the volume - are not passed to the program.

Any of these events may show a box that waits for its answer (`ShowMessage`, `MessageDlg`, `ShowModal`): they run once Android has handed the touch or the key over, so Android does not take the program for one that no longer responds.

## The language on Android

Delphi 6 Pascal: units, classes with virtual methods, properties and class references, interfaces (IInterface, TInterfacedObject, `as`, Supports, an interface type for a TGUID), records (copied as values), static and dynamic arrays, open arrays and `array of const`, array properties and default properties, typed constants of arrays and records, sets (`set of Char` too), strings, `Int64` and `Double`, exceptions, `with`, `case` with ranges, overloads and default parameters, nested routines, events (method pointers), `goto` and labels, `SizeOf` with Delphi 6's sizes, and:

- **Java's errors as Delphi 6's exceptions** - `on E: Exception` catches them too: a method called on `nil` raises `EAccessViolation`, an integer divided by zero `EDivByZero`, an index outside an array or a string `ERangeError`, a failed `as` `EInvalidCast`, the memory or the stack gone `EOutOfMemory` or `EStackOverflow`, any other an `Exception` of Java's text; `on E: JThrowable` (AndroidApi) still takes the Java object itself;
- **pointers** - `New`, `Dispose`, `P^`, `Pointer`, `@` of a variable, a parameter, an array's element, a field (`@R.X`, `@Obj.FCount`) or a property that reads one, `Inc` and `Dec` of a typed pointer, `@` of a routine for a procedural variable, an object kept as an `Integer` (`Integer(Obj)`, `TObject(I)`), `@S[I]` (a `PChar` over a copy of the string), System's `PInteger`, `PByte`, `PWord` and the rest;
- **memory read as another type** - a pointer to one type taken as a pointer to another (`PByte(@I)^`, `PInteger(@Bytes[0])^`, `PPair(@I)^.Hi := 7`, a `PChar` over bytes, an untyped `Pointer` as any typed pointer), and `absolute` over a variable of another type (`var DB: array[0..7] of Byte absolute D;`) or of one object type over another (`var Btn: TButton absolute Sender;`): read and written through Delphi 6's bytes, low byte first;
- **`PChar`**, indexed, added to, subtracted and compared, and SysUtils' `StrLen`, `StrCopy`, `StrPCopy`, `StrComp`, `StrPos` and the rest;
- **memory** - `GetMem`, `ReallocMem`, `AllocMem` and `FreeMem` for a typed pointer (a block of its type; a pointer to an array type gets that array), `FillChar`, `Move` and `CompareMem` on whole variables and ranges of arrays, between values of different types too, through Delphi 6's bytes (an `Integer` moved into a `Byte` array gives its four bytes, low byte first);
- **untyped `var` and `const` parameters** (`procedure Swap(var X, Y; Size: Integer)`), read by a typecast (`Integer(X)`) or `@X` - a dynamic array is passed as its variable, as in Delphi 6 (`SetLength(TIntArr(Arr), N)` reaches the caller's) -, and `TStream`'s `Read`, `Write`, `ReadBuffer` and `WriteBuffer` with Delphi 6's untyped buffers;
- **files** - text, typed and untyped files with Delphi 6's routines, `IOResult` under `{$I-}`, `EInOutError` under `{$I+}`; a typed file's records are laid out as Delphi 6 lays them out, so a data file written by a Windows program reads on the device. A file name without a folder is in the program's own files folder;
- **variant records**, their variant part's fields overlaying one another at Delphi 6's offsets;
- **`Variant`** and `OleVariant` with Delphi 6's operators and conversions, `Null`, `Unassigned`, a `TDateTime` as `varDate`, variant arrays of one or more dimensions, and the `Variants` unit;
- **old-style `object` types** with an ancestor, methods, virtual methods and `inherited`, `TypeOf`, `New(P, Init)` and `Dispose(P, Done)`, laid out as Delphi 6 lays them out (`SizeOf`, typed files);
- **threads** - `TThread` (`Classes`) with `Execute`, `Terminate` and `Terminated`, `WaitFor`, `ReturnValue`, `Priority`, `OnTerminate`, `FreeOnTerminate`, `FatalException` and `Synchronize` - its method run on the main thread, by the main thread's message loop, or by `WaitFor` and `CheckSynchronize` while the main thread waits -, `threadvar`s (each thread its own, starting at 0, `''` or `nil`), `SyncObjs`' `TCriticalSection`, `TEvent` and `TSimpleEvent`, the `Interlocked` routines (atomic), `MainThreadID` and `GetCurrentThreadId`; a thread starts after its constructor (`AfterConstruction`), as in Delphi 6. A form's controls are used on the main thread only, through `Synchronize` from another one, as Delphi 6 asks: Android stops a program that touches its views from another thread;
- **Android's own classes** - a class may derive from one of Android's Java classes, with constructors of its own that call `inherited Create(...)`, or none, taking its ancestor's (The Android runtime's units).

A `string` is Android's: its characters are UTF-16. An `array of Byte` is Android's `byte[]`. Memory is the garbage collector's: `Free` runs the destructor (your code in it), the memory goes when nothing refers to it.

### What is not available

- `asm` (Android runs on ARM processors, Delphi 6's assembler is x86 code): keep a unit's assembler under `{$IFNDEF ANDROID}` with Pascal beside it;
- `exports` outside a library (an Android library's exports are its Java class's methods: Android libraries);
- the Windows API and the units over it (`Windows`' window, GDI and file functions, `Messages`, `ComObj` ...);
- arithmetic on a pointer turned into an integer (`Pointer(Integer(P) + 4)`): `Inc(P)` and `PChar` arithmetic do it;
- a virtual class method called through a class reference (`C.Kind` where `C: TShapeClass`): call it on the class (`TCircle.Kind`) or through an object; a virtual constructor through a class reference (`C.Create`) works.

`array of const` is a parameter's type only, as in Delphi 6.

The compiler stops at what it does not take, with the reason, at its place. While the active project is an Android program the code editor warns of `asm` and of `exports` outside a library as you type (Android Inspections).

### Unlike Delphi 6

- The operands of an expression are evaluated from the left; Delphi 6 evaluates first the one that takes more work (in `F - F * 10` the product). A call's arguments are evaluated in Delphi 6's order: those that call something from the last, then the variables and constants.
- `TThread.Suspend` cannot stop a running thread: it raises `EThread` (a thread created suspended starts with `Resume`).
- `PChar(S)` and `@S[I]` are copies of the string's characters: writing through them leaves the string as it was.
- A constant put into a Variant is a `varInteger` (Delphi 6 takes the smallest type that holds it).
- An `object` copied into a variable that was never constructed can call its virtual methods.
- An `Extended` field takes 8 bytes in a record's layout; `Readln` from the console reads the end of the file.
- A value read through a pointer to another type's memory is read when the pointer is dereferenced: kept, it is a copy.
- An interface counts no references: an object lives while anything refers to it, and `_AddRef` and `_Release` are not called. A class supports the ancestors of the interfaces it names (Delphi 6 answers `as` and Supports only for those it lists).
- An index outside a dynamic array or a string raises `ERangeError` without `{$R+}`: Java checks every index.

## Android Inspections (Tools|Editor Options|Inspections)

Use the Android tab of Editor Options' Inspections page to choose the warnings of code that D6 Studio's Android compiler refuses. Each warning says what the compiler's error would say, so you see it as you type rather than at the next build. They are looked for while the active project's Target platform (Win64) is Android, and only in the code an Android build compiles: a part under `{$IFNDEF ANDROID}` is left alone. *Code inspections* above the tabs turns them off with the others.

| Check box | When checked |
|---|---|
| asm and exports | Warns of `asm` blocks and routines and of an `exports` clause. |

## The Android runtime's units

A program uses D6 Studio's Android runtime, which Setup installs as sources into Delphi 6's `Source\Android`, beside its RTL and VCL sources, and which is compiled with each program:

- the RTL: `System`, `SysUtils` (`Format`, `FormatFloat`, `StringReplace`, dates and times, files ...), `Types` (`TPoint`, `TRect`), `Classes` (`TList`, `TStringList`, `TStrings` with Names, Values, CommaText and files, the streams, `TThread`), `Contnrs`, `Math`, `StrUtils`, `DateUtils`, `IniFiles` (`TIniFile`, `TMemIniFile`), `Variants` and `SyncObjs`;
- the VCL's names on Android's views: `Graphics`, `Controls`, `StdCtrls`, `ExtCtrls`, `ComCtrls`, `Menus`, `Forms`, `Dialogs`, `AppEvnts`, `ActnList`, `Buttons`, `CheckLst`, `Grids`, `ValEdit`, `Mask`, `ImgList`, `MPlayer` and `Clipbrd` (Forms and controls on Android);
- the network: `ScktComp` and Indy's `Id*` units (Sockets on Android, HTTP and HTTPS on Android);
- the databases: `DB`, `ADODB`, `DBCtrls` and `DBGrids` (Databases on Android); XML: `XMLIntf` and `XMLDoc` (XML on Android);
- the device: `ShellAPI` and the `Android*` units (The device's features), and `AndroidApi`, Android's classes the runtime uses;
- `Windows`: the virtual keys (`VK_RETURN` ...), `Sleep`, `MulDiv`, `InterlockedIncrement` and the other `Interlocked` routines, `RGB` and `GetRValue` ..., `MakeLong`, `LoWord` and `HiWord`, `ZeroMemory`, `FillMemory`, `CopyMemory` and `MoveMemory`, `QueryPerformanceCounter` and `OutputDebugString` (into Android's log, tag `D7`); `Messages` is empty, so that the uses clause the Form Designer writes compiles.

A file name without a folder is in the program's own files folder. `SysUtils`' `UpperCase`, `LowerCase`, `CompareText` and `SameText` change and compare ASCII's letters only, as Delphi 6's; its `Ansi` routines (`AnsiCompareText`, `AnsiCompareStr`, `AnsiUpperCase`, `AnsiSameText`, `AnsiQuotedStr`, `AnsiPos` ...) go by the device's language, as by Windows', and a `TStringList` sorts and finds by them. Code insight reads these units for an Android project, not Delphi 6's.

### Android's own classes

A class of Android's own is declared with the directive `{$JAVA 'package/Class'}` right before its type, its methods and fields as Android names them, and is then used as any class:

```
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

`AndroidApi.pas` declares those the runtime uses; code insight completes their members. A method's parameters and result must be Java's exactly: a wrong one is found only when its line runs.

## Sockets on Android

Delphi 6's socket components and Indy 9's TCP and UDP components work as on Windows, on Android's sockets; text goes over the network in UTF-8.

- **ScktComp**: `TClientSocket` and `TServerSocket`. Non-blocking (the default), their events come as on Windows, in the same order - OnLookup, OnConnecting, OnConnect, OnWrite, OnRead whenever bytes came, OnDisconnect, OnError with WinSock's code (10061: refused, 10060: timed out, 11001: host not found) - and a server's OnClientConnect, OnAccept, OnClientRead and OnClientDisconnect; `Socket.SendText`, `ReceiveText`, `SendBuf`, `ReceiveBuf`, `SendStream`. Blocking, a client waits in `Open` and reads through a `TWinSocketStream`; a thread-blocking server serves each connection in a `TServerClientThread`, its OnClientRead synchronized, or in a thread class of the program's own (OnGetThread, `ClientExecute`). Delphi 6 does not put them on the palette by itself: install its `dclsockets70.bpl` (Component|Install Packages, Add, Delphi 6's `Bin`), as for a Windows program.
- **Indy**: `TIdTCPClient` (`Connect`, `ReadLn` with its time limit and `ReadLnTimedOut`, `WriteLn`, `ReadInteger` and `WriteInteger`, `ReadString`, `ReadStream` and `WriteStream`, `AllData`, `Disconnect`), `TIdTCPServer` (OnConnect, OnExecute again and again while a connection lasts and OnDisconnect, each connection in a thread of its own - `TIdPeerThread`, `ThreadClass` -; `Bindings`, `DefaultPort`, `Threads`, `MaxConnections`, OnException), `TIdUDPClient` (`Send`, `ReceiveString`) and `TIdUDPServer` (OnUDPRead; `ABinding.SendTo` answers), `GStack`'s `LocalAddress`, and the exceptions `EIdSocketError` (`LastError`), `EIdConnClosedGracefully`, `EIdReadTimeout`.
- A call that waits on the network - `Connect`, a blocking read, `ReadLn` - waits while the screen, the timers and other threads' `Synchronize` go on, as a `TIdAntiFreeze` makes it on Windows; a `TIdAntiFreeze` on a form is kept and has nothing to do. Writes are made at once.
- A host's addresses are tried in turn, its IPv4 ones first, as Windows does: a network without IPv6 still reaches a host that has both.
- The program asks Android for the network by itself: the units name the permission, and the build adds it; http:// addresses work as on Windows.
- **TLS over TCP**: give a `TIdTCPClient` a `TIdSSLIOHandlerSocket` (`IdSSLOpenSSL`) as its `IOHandler` and turn its `PassThrough` off - before `Connect`, or later for a protocol's STARTTLS. Android's own TLS checks the server's certificate and host name; no OpenSSL DLLs. A failed negotiation raises `EIdOSSLConnectError`.
- Not available: a server's TLS, Indy's protocol components other than HTTP (FTP, SMTP ...), command handlers, intercepts.

## HTTP and HTTPS on Android

Indy's `TIdHTTP` (`IdHTTP`) works on Android's own HTTP client: https:// addresses need no SSL handler - Android's TLS and certificates serve them.

```
Memo1.Text := IdHTTP1.Get('https://example.com/');
Label1.Caption := IdHTTP1.ResponseText;          // HTTP/1.1 200 OK
```

- `Get`, `Post` (a `TStrings` of `Name=Value` fields - escaped, sent as a form -, a stream, or a `TIdMultiPartFormDataStream` with fields and files), `Put`, `Head`, `Options`, `Trace`; into a stream or as text, the text decoded by the charset the server names, UTF-8 without one.
- `Request`'s headers (`ContentType`, `Accept`, `UserAgent`, `CustomHeaders`, `Username` and `Password` with `BasicAuthentication`) and `Response`'s (`ContentType`, `ContentLength`, `LastModified`, `Location`, `RawHeaders`), `ResponseCode` and `ResponseText`.
- Redirects as Indy 9 follows them: off by default; with `HandleRedirects` up to `RedirectMaximum`, `OnRedirect` told of each.
- An error's response (404, 500 ...) raises `EIdHTTPProtocolException`: `ReplyErrorCode`, the status line as its `Message`, the response's body as `ErrorMessage`. A network error raises `EIdSocketError`, a refused certificate `EIdOSSLConnectError`.
- `OnWorkBegin`, `OnWork` and `OnWorkEnd` while a body goes or comes (a progress bar), `ReadTimeout`, `ProxyParams`, cookies kept while the program runs (`AllowCookies`).
- A call waits with the screen and the timers going on, as the socket components' calls.
- `IdURI`'s `TIdURI` takes an address apart and escapes it, `IdCoderMIME`'s `TIdEncoderMIME` and `TIdDecoderMIME` encode Base64 - a text as its UTF-8 bytes.

An emulator reaches the PC at 10.0.2.2; a phone on USB reaches a server on the PC at 127.0.0.1 after `adb reverse tcp:<port> tcp:<port>`.

## Databases on Android

Delphi 6's ADO components work on Android's own SQLite: drop a TADOConnection, TADOTable or TADOQuery, a TDataSource and the data-aware controls on the form as for a Windows program.

```
ADOConnection1.ConnectionString := 'Provider=MSDASQL.1;Data Source=contacts.db';
ADOConnection1.Execute('CREATE TABLE IF NOT EXISTS contacts (id INTEGER PRIMARY KEY, name VARCHAR(40))');
ADOTable1.TableName := 'contacts';
ADOTable1.Open;
ADOTable1.AppendRecord([nil, 'Ann']);
```

- The connection string's *Data Source* names the database file: a name without a folder is in the program's own folder, made the first time. The rest - *Provider* ... - is left alone, so the program's Windows build can keep the same string with an SQLite ODBC driver.
- TADOTable (TableName, ReadOnly, MasterSource, MasterFields, IndexFieldNames), TADOQuery (SQL with `:name` parameters in Parameters, Open, ExecSQL, a DataSource for master-detail), TADODataSet and TADOCommand; TADOConnection's Execute, BeginTrans, CommitTrans, RollbackTrans, GetTableNames and GetFieldNames.
- A table's records can be edited, inserted and deleted; so can a query's when it reads one table. A query that joins tables or groups its rows is read only.
- The types the columns declare become Delphi's fields: INTEGER an Integer field (INTEGER PRIMARY KEY an AutoInc, given its value at Post), BIGINT a Largeint, REAL, FLOAT and DOUBLE a Float, MONEY a Currency, BOOLEAN a Boolean, DATE, TIME and DATETIME the date fields, VARCHAR(n) a String of n, TEXT a String of 255, MEMO and CLOB a Memo, BLOB a Blob, IMAGE a Graphic. Dates are kept as SQLite's texts (`1990-05-17 08:30:00`), Booleans as 1 and 0.
- The datasets as Delphi 6's: First, Next, Prior, Last, MoveBy, RecNo, Locate, Lookup, Filter (Delphi's expressions: `score > 10 and name = 'B*'`) and OnFilterRecord, bookmarks, Edit, Insert, Append, Post, Cancel, Delete, Refresh, AppendRecord, FieldValues, persistent fields with DisplayFormat and DisplayLabel, calculated fields (OnCalcFields), lookup fields, required fields, the Before... and After... events, DisableControls.
- The data-aware controls: TDBEdit, TDBText, TDBMemo, TDBCheckBox, TDBComboBox, TDBListBox, TDBRadioGroup, TDBImage (a blob's picture), TDBLookupComboBox, TDBNavigator - its buttons with Material's icons - and TDBGrid: a row for each record, its titles and indicator column, a tap on a row moving to its record, a tap on the current record's cell editing it (dgEditing). Each looks as its plain control does. Typing into a control puts the record into edit; the navigator's tick, or moving to another record, posts it.
- A dataset reads its records when it opens and keeps them, so moving, filtering and counting ask the database nothing; each record posted or deleted is written at once. Requery or Refresh reads them again.

## XML on Android

Delphi 6's XMLIntf and XMLDoc work as they do with the MSXML vendor: drop a TXMLDocument on the form (Delphi 6 adds `xmldom`, `XMLIntf`, `msxmldom` and `XMLDoc` to the uses clause) or call LoadXMLDocument, LoadXMLData or NewXMLDocument.

```
Doc := LoadXMLData('<contacts><person id="1"><name>Ann</name></person></contacts>');
Person := Doc.DocumentElement.ChildNodes['person'];
Caption := Person.ChildNodes['name'].Text + ' ' + Person.Attributes['id'];
Person.AddChild('phone').Text := '555-0101';
Doc.SaveToFile('contacts.xml');
```

- Nodes, attributes and values as Delphi 6's: ChildNodes by index or name, Attributes, ChildValues, Text, NodeValue, IsTextElement, AddChild, Insert, Delete, Remove, FindNode, NextSibling, PreviousSibling, CloneNode, namespaces and their prefixes; a node asked for by name and not there made (doNodeAutoCreate), Null for a missing attribute (doAttrNull), the line breaks and indents of doNodeAutoIndent and FormatXMLData.
- The text is written as MSXML writes it, so a program's Windows and Android builds save the same files: the prolog's version, encoding and standalone (Version, Encoding, StandAlone), attributes in double quotes, an empty element as `<name/>`; the whitespace between a document's elements is not kept as nodes when it is read (poPreserveWhiteSpace keeps it) and is written again as a line break and tabs.
- A file is read and written in UTF-8, or in the encoding its prolog names; XML, LoadFromStream and SaveToStream too.
- Not available: XSLT (TransformNode), the classes of the XML Data Binding wizard, another DOM vendor; DOMNode is nil.

## The device's features

Delphi 6's own units where it has them, the runtime's `Android*` units for the rest. Each unit asks Android for the permissions it needs, so a program asks only for what it uses.

| Unit | What it gives |
|---|---|
| Clipbrd | `Clipboard.AsText`, `HasFormat(CF_TEXT)`, `Clear`: text only. |
| ShellAPI | `ShellExecute(Handle, 'open', 'https://...', nil, nil, SW_SHOWNORMAL)` opens an address with the app that takes it - a web page, `mailto:`, `tel:`, `geo:`; above 32 when one did. |
| Forms | `RequestPermission` and `RequestPermissions`: Android's prompt for the permissions the program lacks, the user's answer waited for (True: granted); `PermissionGranted`; `StartActivityAndWait(Intent, Data)`: another app's activity and its answer. |
| AndroidDevice | `OpenURL`; `ShareText(Text, Title)` (the share sheet); `Vibrate(Milliseconds)`; `ApiLevel`. |
| AndroidNotify | `ShowNotification(Id, Title, Text)`: in the notification shade, a tap brings the program to the front; `CancelNotification`. On Android 13 and later the first one asks the user. |
| AndroidLocation | `TLocationSensor` (RAD Studio's name): `Active` asks for the location first, `OnLocationChanged(Sender, OldLocation, NewLocation)`, `Latitude`, `Longitude`, `Accuracy`, `Altitude`, `Speed`, `Bearing`, `Distance`. |
| AndroidSensors | `TMotionSensor` (`AccelerationX`, `Y`, `Z` in g), `TOrientationSensor` (`Azimuth`, `Pitch`, `Roll` in degrees), `TLightSensor` (`Lux`): `Active`, `Available`, `OnDataChanged`. |
| AndroidCamera | `TakePhoto(Bitmap)` (the camera app; the photo also stays in the device's pictures) and `PickPhoto(Bitmap)` (the photo picker, one photo at a tap): False when the user cancelled; the photo upright, at most `PhotoMaxSize` (2048) pixels on its longer side. |
| AndroidShare | The program in Android's share sheet, for text and files: `HasShared`, `SharedText`, `SharedSubject`, `SharedFiles` (copies in the program's cache folder), `ClearShared`; `OnShareReceived` when a share comes while it runs - at the start the program finds it in `HasShared`. |
| AndroidBluetooth | `BluetoothAvailable`, `BluetoothEnabled`, `EnableBluetooth` (Android asks the user to switch it on), `PairedDevices(Strings)` (`Name=Address` lines); `TBluetoothClient`: `Connect(Address)` - the Serial Port Profile, or another service's UUID - waiting off the main thread, `Read`, `Write`, `SendText`, `ReceiveText`, `Available`, `Disconnect`; an error raises `EBluetoothError`. On Android 12 and later the first call asks the user's leave. |
| AndroidNfc | `TNfcReader`: `Active` reads the tags held to the phone while the program is in front, `OnTag(Sender, TagId, Records)` on the main thread - the id in hexadecimal, each NDEF record a line (a text, an address, else its MIME type); `Available`, `Enabled`. |
| AndroidService | `StartBackgroundWork(Title, Text)`: a foreground service with a notification of its own, so that Android neither freezes nor ends the program while it is in the background - its threads, timers and sockets go on; `UpdateBackgroundWork(Text)`, `StopBackgroundWork`, `BackgroundWorkRunning`. Android 15 and later allow it six hours a day. |
| AndroidSpeech | `Speak(Text)` in the device's voice; `TTextToSpeech` with `Language` (`'en-US'`, `'el'` ...), `Rate`, `Pitch`, `Speak(Text, Queue)`, `Stop`, `Speaking`, `OnDone`, `Ready` and `Failed` (no speech engine). |
| SHDocVw | `TWebBrowser`, on the form as in Delphi 6 (*Internet* page): `Navigate`, `GoBack`, `GoForward`, `Refresh`, `Stop`, `LocationURL`, `LocationName`, `Busy`; `OnBeforeNavigate2` (`Cancel` keeps the page), `OnNavigateComplete2`, `OnDocumentComplete`, `OnTitleChange`, `OnProgressChange`, `OnCommandStateChange`; `LoadHTML(HTML, BaseURL)` shows HTML of the program's own. Pages run JavaScript; its `Document` is not available. |

The sensors and the location are objects you make, as any class: `TLocationSensor.Create(Self)`, then `Active := True`. While a prompt or another app is in front, the call waits for the answer and the program's screen and timers go on. A program that names `android.permission.CAMERA` itself must ask for it before `TakePhoto`; without it the camera app needs no permission. In the emulator its extended controls set the location, the sensors and the camera's scene.

## Android libraries

A `library` whose target platform is Android builds an Android library, `<project>.aar`, for the apps Android Studio makes: Android Library in File|New|Other... starts one. The routines its `exports` clause names are the static methods of the Java class `<package>.<library>` - the package of the General page, the library's name as its source names it -, and `exports Twice name 'twice'` gives one another name:

```
library MathLib;

function Add(A, B: Integer): Integer;
begin
  Result := A + B;
end;

exports
  Add;

begin
end.
```

In the app (Kotlin): `implementation(files("libs/MathLib.aar"))` in its `build.gradle.kts`, then `org.example.mathlib.MathLib.Add(2, 3)`.

- Java passes `Integer` and the smaller whole numbers (`int`), `Int64` (`long`), `Boolean`, `Char`, `Double` and the other reals (`double`), `Single` (`float`) and `string` (`String`), as values or `const`; an export of another parameter or result - a `var` parameter, a record, an object, an array - is refused when the library is built, and so is an overloaded routine.
- The library's block (`begin ... end.`) and its units' initialization run once, before the first call.
- An exception an export raises reaches the app as Java's `RuntimeException`, its message the Pascal exception's class and message (`Exception: boom`).
- It needs Android 8.0 or later: the app's first call loads the library's code with Android's `InMemoryDexClassLoader`. Forms and the units that need the program's own activity (`Forms`, `Dialogs`, the device's units) are for programs, not libraries.
- Run builds the library and says that it does not run by itself; `d6build` builds it as any project.

## Debugging Android programs

With *Integrated debugging* on (Tools|Debugger Options), Run starts the program on the device waiting for the debugger - Android shows *Waiting For Debugger* for a moment - and D6 Studio attaches to it through `adb`. Then the debugger works as for a Windows program:

- source breakpoints, set before Run or while the program runs, with their condition (a comparison - `I = 5`, `Name <> 'x'` - or a Boolean), pass count and actions (a message or an expression in the Event Log, no stop);
- Step Over, Trace Into, Run Until Return, Run to Cursor and Pause; a step goes over the runtime's units and Android's code, as it goes over the VCL without its debug units;
- the Call Stack, with Android's frames among the program's; View Source of a frame shows its variables;
- Local Variables, the Watch List, the editor's value tips and Evaluate/Modify, for variables, `Result`, the fields of Self and the global variables of the unit, with their fields and elements (`Edit1.Text`, `Items[2]`), a pointer as `->` and the value it points at, and a variant record with the fields of its variant part - not for expressions or calls; Modify takes a number (an enumeration's ordinal), a character, True or False, a quoted string, or nil for an object;
- with *Stop on Delphi Exceptions* (Debugger Options), a stop at every `raise` with Delphi's message, at the line of the `raise`; an exception of Android's own that nothing catches stops too;
- the Event Log shows the program's `Writeln` lines and Android's runtime errors as output messages;
- Program Reset ends the program on the device.

### Threads

View|Debug Windows|Threads lists the program's threads while it stands - Java's names (`main`, a thread's `Thread-2` ...), what each does (*Running*, *Sleeping*, *Waiting* ...) and its place in your sources. Double-click one to inspect it: its call stack, its locals, its place in the editor. The debugger stops in a thread's code and shows a `threadvar` of the thread it stopped in.

### Data breakpoints

A watch's Break When Changed (the Watch List's context menu), or Run|Add Breakpoint|Data Breakpoint with the variable's name, stops the program where a global variable or an object's field is about to change - at the line that writes it -, with its condition and pass count. Java watches fields: a local variable cannot be watched. As in Delphi 6, data breakpoints are switched off when the program ends.

The CPU, FPU and Modules views, address breakpoints and Edit and Continue are for Windows programs only.

### The device

Run|Android Device lists the devices `adb` reaches - phones by their model, emulators by their device's name -: a Run installs and starts the program on the one checked, *Automatic* on the one device attached. With several attached, choose one, or name it in the environment variable `ANDROID_SERIAL`, as for `adb`. The Logcat window shows that device's log.

## Logcat window

Choose View|Debug Windows|Logcat to display the Logcat window. It shows the log of the Android device a Run goes to, as Android's `adb logcat` gives it: each line's time, process number (PID), level (V verbose, D debug, I information, W warning, E error, F fatal), tag and text, the newest at the bottom. While the last line is in view, new lines bring it along; scroll up to read, and it stays where it is.

The window takes the device's log while it is shown, from the last 500 lines on, and stops when it is hidden. **Program Only** (on at first) keeps the lines of the active project's program - found by its package on the device, again when it is run -; **Errors and Warnings** keeps the levels W, E and F alone. **Pause** stops taking lines for now, **Clear** empties the window, **Copy** puts the lines chosen on the clipboard. The window's status line names the device, or says why there is none.

The device is the one chosen in Run|Android Device: **Automatic**, the device the environment variable `ANDROID_SERIAL` names, else the one device attached (an error when there are several), or one of the devices `adb` reaches - phones by their model, emulators by their device's name. A Run installs and starts the program there, and the Logcat window and the debugger follow it.

### Context menu

| Command | Description |
|---|---|
| Pause | Stops taking the device's log; choose it again to go on. |
| Clear | Empties the window. |
| Program Only | Shows the lines of the active project's program alone. |
| Errors and Warnings | Shows the lines of the levels W, E and F alone. |
| Copy | Copies the lines chosen. |

The context menu ends with the dock's commands (Docking views).

## Releasing an Android program

To release an Android program:

1. Raise *Version code* (and *Version name*) on the Android General page of Project Options.
2. Turn *Debuggable* off.
3. Choose your *Keystore*: the debug key is for testing; a package you publish is signed by a key of your own, and every update must be signed by the same key as the version it replaces.
4. Choose Project|Build: `<project>.apk` in the output folder is the package to install or publish yourself.

### On Google Play

Google Play takes an App Bundle, not an `.apk`: check *Also write an App Bundle (.aab) for Google Play* on
*Project ▸ Options ▸ Android ▸ General*, and *Project ▸ Build* writes `<project>.aab` beside the `.apk`. Sign it with a keystore of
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
