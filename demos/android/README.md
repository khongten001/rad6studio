# Android demos

Sixteen Android projects - fifteen programs and a library - made with RAD Studio, one feature each, in the project group `AndroidDemos.bpg`. Their forms are
designed in RAD Studio's form designer with Delphi 6's components and compiled by RAD Studio's own Android compiler - no
RAD Studio, Free Pascal or Android SDK. On the device each control lies where the designer draws it, in Material 3's
look and the phone's own colours, light or dark as the phone's theme is.

| Folder | Program | What it shows |
| --- | --- | --- |
| `Controls` | ControlsDemo | The standard controls, the menus and a timer |
| `ComCtrls` | ComCtrlsDemo | The page control, list view, track bar, progress bar and status bar |
| `Canvas` | CanvasDemo | Drawing on a canvas, touches as mouse events, keys as key events |
| `Threads` | ThreadsDemo | TThread with Synchronize, a critical section and an event |
| `Forms` | FormsDemo | Several forms, a dialog form shown modally, the message and input boxes, the application's events, a frame |
| `Scrolling` | ScrollingDemo | A form taller than the screen scrolling between its tool bar and status bar |
| `MoreControls` | MoreControlsDemo | Speed and bitmap buttons, a check list box, a tree view with an image list, date and time pickers, an up-down control, a string grid, a splitter, shapes in a scroll box |
| `Sockets` | SocketsDemo | A chat over ScktComp's TServerSocket and TClientSocket, a web page fetched over http:// or https:// with Indy's TIdHTTP |
| `Device` | DeviceDemo | The clipboard, a web page opened, a text shared, a vibration, a notification, the text spoken, work in the background, the motion, compass and light sensors, the location, a photo taken or picked, the paired Bluetooth devices, NFC tags read |
| `Database` | DatabaseDemo | A contact list on a database: ADO's components on Android's SQLite, a grid and a navigator, data-aware edits, a lookup combo box, a search by a filter, the contacts exported as XML |
| `Actions` | ActionsDemo | An action list shared by buttons, a check box and the menu, a scroll bar, a colour box, a static text and labeled edits |
| `Notes` | NotesDemo | A tool bar over a rich edit, a tab control, a masked edit and a month calendar, a value list editor, a header control, the find, replace, font, colour, open and save dialogs |
| `Media` | MediaDemo | TMediaPlayer: a sound or a video chosen in the open dialog, or a tone the program writes, a track bar following it |
| `Library` | LibraryDemo | An Android library (.aar) for the apps Android Studio makes: Roman numerals, a word count, temperatures, title case, leap years |
| `Web` | WebDemo | A web browser - TWebBrowser with an address box, Back, Forward, Reload and Stop -, and a share target: what other apps share opens in it |
| `Material` | MaterialDemo | The Material controls of the palette page Material Controls as a task list: an app bar, a bottom navigation and a drawer, a tab bar, a text field, a floating action button, a snackbar, chips, switches, a slider and progress circles |

## Build and run

- They need RAD Studio with its Android support. To run them from RAD Studio, Android's platform tools (`adb`) and a
  device: a phone with USB debugging on, or an emulator.
- RAD Studio's Setup installs them into C++Builder 6's `Demos\RAD6Studio\AndroidDemo`.
- Open `AndroidDemos.bpg` in RAD Studio, make a program the active project (double-click it in the Project Manager) and
  choose *Run ▸ Run* (F9): RAD Studio builds its `.apk`, installs it on the device and starts it under the debugger - set
  a breakpoint in its form's unit first to stop there. *Run ▸ Run Without Debugging* (Shift+Ctrl+F9) just starts it.
  *Project ▸ Build All Projects* builds them all.
- Or `.\build.ps1`: RAD Studio's command-line build, `cb6build.exe`, builds the group; `.\build.ps1 -Run Canvas` then
  installs and starts one of them through `adb`.
- Each program's `.dof` makes it an Android program (*Project ▸ Options ▸ Application ▸ Target platform*) and names its
  package, `org.rad6studio.demos.<folder>` (*Project ▸ Options ▸ Android*).

## What to try

**ControlsDemo.** *Say hello* shows a message with the name typed under *Text*; *Count* counts its taps; the third
button is locked until *Unlock the third button* is ticked. The name field and the notes take the phone's keyboard,
and the name field's OnChange reports each change. *Show the notes* hides and shows the notes, the radio buttons make
their text small, normal or large; *Always on* is a disabled check box. Tap a colour or choose a fruit: the label
beside them says which. The radio group makes the timer's clock tick every second or every five seconds, and the panel
counts the taps on it. The title bar's menu has *About* and *Reset* - *Reset* asks first, in a MessageDlg -; a long
press on the title opens its popup menu.

**ComCtrlsDemo.** The page control's *List* page has a list view of fruit in columns, its rows added in code - tap a
row; its *Slider* page a track bar that the progress bar and the label under it follow. *Start* runs a download a timer
moves on with StepIt. The status bar's first panel tells what happened last, its second the page shown.

**CanvasDemo.** Draw on the white pad with a finger: OnMouseDown, OnMouseMove and OnMouseUp add the points, and OnPaint
paints every stroke again in the pen it was drawn with - black, red or blue, thin or thick; *Clear* starts again. The
paint box under the pen draws the canvas' shapes and text. With a keyboard attached (or the emulator's), the form's
KeyPreview shows every key's code and the shift keys held; the edit refuses digits in its OnKeyPress.

**ThreadsDemo.** *Start* sets two worker threads counting the prime numbers below 1 000 000, half each. They show their
progress through Synchronize and add what they find to one total under a critical section; *Pause* closes an event they
wait at, *Go on* opens it again, *Stop* terminates them. The ticks of a timer show that the form stays free meanwhile;
the list tells what happened, each worker's end through its OnTerminate.

**FormsDemo.** *Show a form* puts a second form over the main one - Close or Back closes it. *Ask a name* shows a dialog
form floating over the main form with ShowModal; its OnCloseQuery keeps it open while OK has no name. ShowMessage,
MessageDlg and InputQuery wait for their answer; *Raise an error* raises an exception that Application shows while the
program goes on. The list shows what happened, the forms' OnActivate, OnShow and OnClose among it, and the application's
events of a TApplicationEvents: switch to another app and back, or press Home and open the demo again, and turn the
phone's dark theme on or off - the form follows it. Under the
buttons a frame - a title, a count, *+1* and *Reset* - lies on the form twice: each counts its own taps, and the second has
a title of its own, the form's change of the frame's label.

**ScrollingDemo.** A list of 24 tasks, taller than the screen: scroll it, and the tool bar - a panel aligned to the top
- and the status bar aligned to the bottom stay at the screen's edges. Tick tasks, or *Check all* and *Clear*; the tool
bar counts them and the status bar tells the last one. Run as a Windows program, the form scrolls as Delphi 6's
AutoScroll makes it.

**MoreControlsDemo.** The speed buttons make the sample text bold and italic and align it - the alignment buttons are a
group, one down at a time. Tick the to-do list: the line under the buttons counts what is done. The tree's folders
open with a tap on their arrow, their images drawn into an image list when the form is made. The date and the time
open Android's dialogs; the arrows beside the quantity step it from 1 to 99. Tap a cell of the order twice to type
into it, and the total follows. Drag the line between the two panels, and scroll the shapes sideways in their scroll
box. *Reset* puts everything back, *Help* tells what to try.

**SocketsDemo.** The *Chat* page shows the device's address. *Listen* opens a TServerSocket on the port; on another
device of the same network type the first one's address under *Host* and *Connect* - or connect to 127.0.0.1 on the
same device -, then send messages both ways: the client's go to the server, the server's to everyone connected. The
events (OnClientConnect, OnClientRead, OnConnect, OnRead, OnError) come as on Windows. The *Web* page fetches the page at the address typed with Indy's TIdHTTP - http:// or https://, redirects followed - and
shows its status line, its headers and the start of its text; the call waits while the screen goes on. The program
asks Android for the network by itself: its units name the permission.

**DeviceDemo.** On the *Device* page *Copy* and *Paste* use the clipboard (Clipbrd), *Open a web page* calls
ShellExecute, *Share* offers the text to the apps that take text, *Vibrate* vibrates, *Notify* shows a notification -
the first time Android asks whether the program may -, *Speak the text* says the text in the device's voice (AndroidSpeech), *Work in the background* counts the seconds -
in its notification too - while the program is in the background or the screen is off (AndroidService). On *Sensors*, *Start the sensors* shows the acceleration, the
compass's direction and the light, *Where am I?* the location once Android has the user's leave. On *Photo*, *Take a
photo* opens the camera app and *Pick a photo* the photo picker; the photo shows under them, turned upright. On
*Connect*, *Paired Bluetooth devices* lists them (AndroidBluetooth), *Read NFC tags* shows each tag held to the phone -
its id and its texts and addresses - with a short vibration (AndroidNfc). In the
emulator the sensors, the location and the camera are the emulator's (its extended controls).

**DatabaseDemo.** A contact list in `contacts.db`, a database file in the program's own folder that the program makes
and fills with three contacts the first time it runs. The grid and the navigator move through the contacts; the edits
under them show the chosen one - typing into one puts the record into edit, the navigator's tick posts it, its cross
cancels it, its plus adds a contact and its minus deletes the chosen one. *Group* is a lookup combo box of the
`groups` table, *Favourite* a data-aware check box. *Search* filters the contacts by the beginning of their names.
*Export XML* writes the contacts as an XML document - a TXMLDocument on the form, indented - into `contacts.xml`
beside the database and shows it below. The
same form runs on Windows with an SQLite ODBC driver under the same connection string.

**ActionsDemo.** Notes kept in a list: *Title* and *Note* are labeled edits, *Add* and *Clear* buttons of an action list's
actions - the menu's *Notes* has the same actions, and each action's OnUpdate enables it only when it can work (Add with
a title, Clear with notes) while the program is idle. *Bold* is an action that checks itself (AutoCheck): its check box and
its menu item follow it. The scroll bar sets the size of the static text's font, the colour box its colour.

**NotesDemo.** Three notes in a rich edit, one per tab of the tab control. Select a word and tap *Bold* or *Italic* on the tool
bar, *Font* for the font dialog, or *Colour*: its arrow opens a menu of colours - *More Colours...* the colour dialog -,
the button itself gives the colour last chosen. *Find* opens the find dialog, which stays open while the note is searched,
the found word highlighted; the menu has *Replace...*, and *Open...* and *Save As...*, which read and write the note
through Android's document picker. Each note's due date can be typed into the masked edit or tapped on the month calendar;
the value list editor counts the note's words, characters and lines. The list under the header sums the notes up - tap
the header's *Note*, *Words* or *Due* to sort it.

**MediaDemo.** *Open a file...* picks a sound or a video in Android's document picker and plays it with TMediaPlayer - a
video shows in the black panel, in its proportions -; *Play a tone* plays two seconds the program writes as a WAV file. The
player's buttons pause, stop, step and go to the start or the end; the track bar follows the position and moves it, the
status line tells the player's mode and, at the end, its notification.

**WebDemo.** A web browser: TWebBrowser (SHDocVw) under an address box - type an address and tap *Go* -, *Back* and *Forward*,
which OnCommandStateChange enables, *Reload* and *Stop*; a thin progress bar while a page loads, its title in the status
line. The program is a share target (AndroidShare): in another app - the browser, a message - choose *Share* and *Web Demo*,
and a link in what was shared opens in the browser, any other text is shown as a page.

**MaterialDemo.** A task list made of the controls of the palette page *Material Controls* (MaterialCtrls). The app bar (TAppBar) shows how
many tasks are done under its title; its menu icon opens the navigation drawer, its actions clear the tasks done and show
the settings. The bottom navigation turns the pages of a page control whose tabs are hidden, and so do the drawer's items;
a badge on its *Tasks* counts the open tasks. Type a task into the text field - its label moves onto its frame - and tap
the floating action button: the snackbar says it was added, and its *Undo* takes it back. The tasks are a Material list:
the tab bar shows all of them, the open ones or those done, and the search bar those whose text has what you type; tap a
task and a bottom sheet comes up to mark it done or open, or to delete it - drag it down or tap beside it to close it. On
*Labels* the segmented button sets the priority of the tasks added, the filter chip hides the tasks done, the input chips
go with their x, *Clear tasks done* asks first while *Ask before clearing* is on, and *Pick a due date* gives the tasks
added a due date from the date and time pickers. *Settings* has switches, a slider and the progress circles - the share
of tasks done with a badge of the open ones, and one turning while *Sync with the cloud* is on -; *Your colours* gives
the app bar and the floating action button colours of the program's own. The bar's title is centred by the app bar's own
*Style*, `asCenterAligned`. Drag the drawer to close it, swipe from the middle of the left edge to pull it out, and Back closes it.


**LibraryDemo.** An Android library, not a program: *Project ▸ Build* makes `LibraryDemo.aar`, which an app made with
Android Studio uses. Copy it into the app's `libs` folder, add it to the app's `build.gradle.kts` and call the routines
its `exports` clause names as static methods of `org.rad6studio.demos.library.LibraryDemo`:

```kotlin
dependencies {
    implementation(files("libs/LibraryDemo.aar"))
}

// in the app's code
val numeral = org.rad6studio.demos.library.LibraryDemo.ToRoman(2026)   // "MMXXVI"
```

The library needs Android 8.0 or later. *Run* builds it and says that a library does not run by itself.