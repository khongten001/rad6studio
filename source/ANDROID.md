# Android programs with D6 Studio

D6 Studio builds Android programs from Delphi 6 Pascal and Delphi 6's forms by itself: its own compiler turns the
program and its units into Android's bytecode, and D6 Studio writes and signs the package (`.apk`), installs it on a
device and debugs it there. It needs neither RAD Studio, nor Free Pascal, nor Android's SDK. D6 Studio's Setup installs
this file into Delphi 6's `Bin`; *Help ▸ Android Programs with D6 Studio* opens it.

> **Experimental.** This is a first version: what it builds may change from one version to the next, and the
> compiler does not take all of Delphi 6's Pascal (see [What is not available](#what-is-not-available)).

What D6 Studio is and how Setup installs it: [README.md](README.md). What its IDE adds to Delphi 6's:
[FEATURES.md](FEATURES.md). Building on a build server: [D6BUILD.md](D6BUILD.md).

D6 Studio also builds Android programs from C++Builder 6's C++ (a first version, a subset) - see
[C++ programs](#c-programs).

## What you need

- D6 Studio, installed by its Setup into your Delphi 6 (the Android runtime comes with it, as sources in Delphi 6's
  `Source\Android`).
- To run and debug: an Android device with Android 7.0 or later and *USB debugging* on (*Settings ▸ Developer
  options*), or an Android emulator, and Android's platform tools - `adb.exe` on the PATH or in the Android SDK's
  `platform-tools`. Building the package needs none of them.

## Your first program

1. *File ▸ New ▸ Other... ▸ Android Application*: a project with a form, phone-sized (360 x 640), whose target platform
   is Android.
2. Design the form with Delphi 6's components. The Components view and the palette offer only those the Android
   runtime has (below).
3. *Run* (F9): D6 Studio compiles the program, writes `<project>.apk` into the output folder, installs it on the device
   `adb` reaches and starts it under the debugger. The first time, the device asks you to allow USB debugging from this
   computer. *Run Without Debugging* starts it alone; *Compile* and *Build* only write the package.

Any program becomes an Android program when *Project ▸ Options ▸ Application ▸ Target platform* is Android. A console
program's `Writeln` lines show on the device's screen and in Android's log under the tag `D7`
(`adb logcat -s D7`).

## The project's options

*Project ▸ Options ▸ Android*:

| Option | What it is |
|---|---|
| Package name | The program's name on Android, such as `com.example.hello`: a device keeps one program of each name. |
| Label | The name under the program's icon (empty: the project's name). |
| Version code, Version name | The number a newer version must raise, and the version users see. |
| Minimum SDK, Target SDK | The oldest Android it installs on (24, Android 7.0, by default) and the one it is made for (35). |
| Debuggable | Lets a debugger attach: on by default, off for a release. |
| Permissions | What the program asks Android for, one a line: `android.permission.INTERNET` ... |
| Keystore | A PKCS #12 keystore (`.p12`, `.pfx`) whose RSA key signs a release; empty: D6 Studio's debug key. |

The launcher icon is the project's icon (*Project ▸ Options ▸ Application*). D6 Studio asks for the keystore's
password at the first build of a session and keeps it in memory only.

## Forms and controls

On the device the controls are Android's own views at the form's places, at their designed sizes, drawn in Material 3's
look - filled rounded buttons, outlined fields, Material's check boxes, radio buttons and drop-down arrows - in the
phone's own colours (Android 12 and later), their texts in the form's font.

- TLabel, TButton, TEdit, TMemo, TCheckBox, TRadioButton;
- TListBox (OnClick on a tap), TComboBox (Android's drop-down list: OnChange);
- TGroupBox, TRadioGroup, TPanel, TBevel;
- TImage (its picture goes into the package: BMP, PNG, JPEG, GIF, icon), TTimer;
- TMainMenu (the menu of the screen's title bar) and TPopupMenu (shown by a long press on its control).

The designed form is what the device shows: the form and its controls are scaled together so that its width is the
screen's on every phone; a taller screen gives the form more height, which Align and Anchors use, and a form taller
than the screen scrolls. Turned sideways, the form fills the wider screen. Events, OnCreate and ShowMessage work as in
Delphi; properties Android's views do not have are left out. Save forms as text, not binary. A new Android form keeps
the size of its client area (AutoScroll off), the width the device fills.

## The language

Delphi 6 Pascal: units, classes with virtual methods, properties and class references, interfaces, records, static
and dynamic arrays, open arrays and `array of const`, sets, strings, `Int64` and `Double`, exceptions, `with`, `case`,
overloads and default parameters, nested routines, events, `goto`, `SizeOf` with Delphi 6's sizes, and:

- **pointers** - `New`, `Dispose`, `P^`, `Pointer`, `@` of a variable, a parameter, an array's element, a field (`@R.X`,
  `@Obj.FCount`) or a property that reads one, `Inc` / `Dec`
  of a typed pointer, `@` of a routine for a procedural variable, an object kept as an `Integer` (`Integer(Obj)`,
  `TObject(I)`), `@S[I]` (a `PChar` over a copy of the string), System's `PInteger`, `PByte`, `PWord` and the rest;
- **memory read as another type** - a pointer to one type taken as a pointer to another (`PByte(@I)^`,
  `PInteger(@Bytes[0])^`, `PPair(@I)^.Hi := 7`, a `PChar` over bytes, an untyped `Pointer` as any typed pointer), and
  `absolute` over a variable of another type (`var DB: array[0..7] of Byte absolute D;`) or of one object type over
  another (`var Btn: TButton absolute Sender;`): read and written through Delphi 6's bytes, low byte first;
- **`PChar`**, indexed, added to, subtracted and compared, and SysUtils' `StrLen`, `StrCopy`, `StrPCopy`, `StrComp`,
  `StrPos` and the rest;
- **memory** - `GetMem`, `ReallocMem`, `AllocMem` and `FreeMem` for a typed pointer (a block of its type; a pointer to
  an array type gets that array), `FillChar`, `Move` and `CompareMem` on whole variables and ranges of arrays, between
  values of different types too, through Delphi 6's bytes (an `Integer` moved into a `Byte` array gives its four bytes,
  low byte first);
- **untyped `var` and `const` parameters** (`procedure Swap(var X, Y; Size: Integer)`), read by a typecast (`Integer(X)`)
  or `@X` - a dynamic array is passed as its variable, as in Delphi 6 (`SetLength(TIntArr(Arr), N)` reaches the
  caller's) -, and `TStream`'s `Read`, `Write`, `ReadBuffer` and `WriteBuffer` with Delphi 6's untyped buffers;
- **files** - text, typed and untyped files with Delphi 6's routines, `IOResult` under `{$I-}`, `EInOutError` under
  `{$I+}`; a typed file's records are laid out as Delphi 6 lays them out, so a data file written by a Windows program
  reads on the device;
- **variant records**, their variant part's fields overlaying one another at Delphi 6's offsets;
- **`Variant`** and `OleVariant` with Delphi 6's operators and conversions, `Null`, `Unassigned`, a `TDateTime` as
  `varDate`, variant arrays of one or more dimensions, and the `Variants` unit;
- **old-style `object` types** with an ancestor, methods, virtual methods and `inherited`, `TypeOf`, `New(P, Init)` and
  `Dispose(P, Done)`, laid out as Delphi 6 lays them out (`SizeOf`, typed files).

A `string` is Android's: its characters are UTF-16. Memory is the garbage collector's: `Free` runs the destructor (your
code in it), the memory goes when nothing refers to it.

### What is not available

- `asm` (Android runs on ARM processors, Delphi 6's assembler is x86 code): keep a unit's assembler under
  `{$IFNDEF ANDROID}` with Pascal beside it;
- `exports`;
- the Windows API and the units over it (`Windows`' window, GDI and file functions, `Messages`, `ComObj` ...);
- arithmetic on a pointer turned into an integer (`Pointer(Integer(P) + 4)`): `Inc(P)` and `PChar` arithmetic do it.

`array of const` is a parameter's type only, as in Delphi 6.

The compiler stops at what it does not take, with the reason, at its place. While the active project is an Android
program the code editor warns of `asm` and `exports` as you type (*Tools ▸ Editor Options ▸
Inspections ▸ Android*).

### Unlike Delphi 6

- `PChar(S)` and `@S[I]` are copies of the string's characters: writing through them leaves the string as it was.
- A constant put into a Variant is a `varInteger` (Delphi 6 takes the smallest type that holds it).
- An `object` copied into a variable that was never constructed can call its virtual methods.
- An `Extended` field takes 8 bytes in a record's layout; `Readln` from the console reads the end of the file.
- A value read through a pointer to another type's memory is read when the pointer is dereferenced: kept, it is a copy.

## The runtime's units

A program uses D6 Studio's Android runtime, compiled with it from Delphi 6's `Source\Android`: `System`, `SysUtils`,
`Types`, `Classes`, `Contnrs`, `Math`, `StrUtils`, `DateUtils`, `IniFiles`, `Variants`, `Graphics`, `Controls`, `StdCtrls`,
`ExtCtrls`, `Menus`, `Forms`, `Dialogs`, `AndroidApi` and `Windows` - `Sleep`, `MulDiv`, `InterlockedIncrement` and the
other `Interlocked` routines, `RGB` / `GetRValue`, `MakeLong` / `LoWord` / `HiWord`, `ZeroMemory` / `FillMemory` /
`CopyMemory` / `MoveMemory`, `QueryPerformanceCounter`, `OutputDebugString` (into Android's log, tag
`D7`) and Types' `TPoint` and `TRect`; `Messages` is empty, so that the uses clause the form designer writes compiles. A file name without a folder is in the program's own files folder. Code insight
reads these units for an Android project, not Delphi 6's.

A class of Android's own is declared with the directive `$JAVA` right before its type, its methods as Android names
them, and is then used as any class:

```pascal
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

`AndroidApi.pas` declares those the runtime uses; code insight completes their members.

## Debugging

With *Integrated debugging* on (*Tools ▸ Debugger Options*), Run starts the program waiting for the debugger and
D6 Studio attaches through `adb`. Breakpoints with conditions, pass counts and actions, the steps, Pause, the call
stack, Local Variables, the Watch List, value tips and Evaluate/Modify work as for a Windows program (a pointer shows
as `->` and the value it points at, a variant record the fields of its variant part); with *Stop on
Delphi Exceptions* the debugger stops at each `raise` with Delphi's message; the Event Log shows the program's
`Writeln` lines; Program Reset ends it on the device. The CPU and FPU views, the Threads and Modules views, data and
address breakpoints and Edit and Continue are for Windows programs only.

## Building on a build server

```
d6build MyApp.dpr -platform Android
```

builds the package as the IDE does. A release keystore's password comes from the environment variable
`D6BUILD_KEYSTORE_PASSWORD`. See [D6BUILD.md](D6BUILD.md).

## Releasing a program

1. Raise *Version code* (and *Version name*) on *Project ▸ Options ▸ Android*.
2. Turn *Debuggable* off.
3. Choose your *Keystore*: the debug key is for testing; a package you publish is signed by a key of your own, and
   every update must be signed by the same key as the version it replaces.
4. *Project ▸ Build*: `<project>.apk` in the output folder is the package to publish.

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
