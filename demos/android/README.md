# Android demos

Nine Android programs made with RAD Studio, one feature each, in the project group `AndroidDemos.bpg`. Their forms are
designed in RAD Studio's form designer with Delphi 6's components and compiled by RAD Studio's own Android compiler - no
RAD Studio, Free Pascal or Android SDK. On the device each control lies where the designer draws it, in Material 3's
look and the phone's own colours, light or dark as the phone's theme is.

| Folder | Program | What it shows |
| --- | --- | --- |
| `Controls` | ControlsDemo | The standard controls, the menus and a timer |
| `ComCtrls` | ComCtrlsDemo | The page control, list view, track bar, progress bar and status bar |
| `Canvas` | CanvasDemo | Drawing on a canvas, touches as mouse events, keys as key events |
| `Threads` | ThreadsDemo | TThread with Synchronize, a critical section and an event |
| `Forms` | FormsDemo | Several forms, a dialog form shown modally, the message and input boxes, the application's events |
| `Scrolling` | ScrollingDemo | A form taller than the screen scrolling between its tool bar and status bar |
| `MoreControls` | MoreControlsDemo | Speed and bitmap buttons, a check list box, a tree view with an image list, date and time pickers, an up-down control, a string grid, a splitter, shapes in a scroll box |
| `Sockets` | SocketsDemo | A chat over ScktComp's TServerSocket and TClientSocket, a web page's headers read with Indy's TIdTCPClient |
| `Device` | DeviceDemo | The clipboard, a web page opened, a text shared, a vibration, a notification, the motion, compass and light sensors, the location, a photo taken or picked |

## Build and run

- They need RAD Studio with its Android support. To run them from RAD Studio, Android's platform tools (`adb`) and a
  device: a phone with USB debugging on, or an emulator.
- RAD Studio's Setup installs them into C++Builder 6's `Demos\AndroidDemos`.
- Open `AndroidDemos.bpg` in RAD Studio, make a program the active project (double-click it in the Project Manager) and
  choose *Run ▸ Run* (F9): RAD Studio builds its `.apk`, installs it on the device and starts it under the debugger - set
  a breakpoint in its form's unit first to stop there. *Run ▸ Run Without Debugging* (Shift+Ctrl+F9) just starts it.
  *Project ▸ Build All Projects* builds all nine.
- Or `.\build.ps1`: RAD Studio's command-line build, `cb6build.exe`, builds the group; `.\build.ps1 -Run Canvas` then
  installs and starts one of them through `adb`.
- Each program's `.dof` makes it an Android program (*Project ▸ Options ▸ Application ▸ Target platform*) and names its
  package, `org.d6studio.demos.<folder>` (*Project ▸ Options ▸ Android*).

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
phone's dark theme on or off - the form follows it.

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
events (OnClientConnect, OnClientRead, OnConnect, OnRead, OnError) come as on Windows. The *Web* page asks a web server
for its headers with Indy's TIdTCPClient - HTTP written by hand, line by line -; Connect and ReadLn wait while the
screen goes on. Its *Host* takes a name or an address (`example.com`, `https://cnn.com/news`); the headers come over
plain HTTP, without SSL, so an https site answers with a redirect to its https address. The program asks Android for
the network by itself: its units name the permission.

**DeviceDemo.** On the *Device* page *Copy* and *Paste* use the clipboard (Clipbrd), *Open a web page* calls
ShellExecute, *Share* offers the text to the apps that take text, *Vibrate* vibrates, *Notify* shows a notification -
the first time Android asks whether the program may. On *Sensors*, *Start the sensors* shows the acceleration, the
compass's direction and the light, *Where am I?* the location once Android has the user's leave. On *Photo*, *Take a
photo* opens the camera app and *Pick a photo* the photo picker; the photo shows under them, turned upright. In the
emulator the sensors, the location and the camera are the emulator's (its extended controls).
