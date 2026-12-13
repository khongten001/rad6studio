# AndroidDemoCpp

An Android program written in C++Builder 6's C++, built by RAD Studio's own C++ front end - no .dfm and no Delphi: the
program is a single hand-written `.cpp` whose `main()` builds its form and labels in code. It is a small tour of the C++
that RAD Studio's Android front end takes, and it is also a real, runnable app: on the device each label says what a
feature did.

## What it shows

- **single inheritance and a pure-virtual method** - `class Shape { virtual int area() = 0; }` with `Rect` and `Circle`
  overriding `area()`, called through a `Shape *` (virtual dispatch);
- **pointers, `new`, `delete`** - the shapes are made with `new` and freed with `delete` (the destructor runs, then the
  garbage collector reclaims the memory; a class pointer is the object's reference);
- **`String`** - joined with `+`;
- **an `enum`** - compared to choose a text;
- **fixed member operator overloads** - `Vec::operator==` and `Vec::operator+`, both returning a basic type.

## Build and run

- It needs RAD Studio with its Android support, and - to run - Android's platform tools (`adb`) and a device with USB
  debugging on (or an emulator).
- RAD Studio's Setup installs it into C++Builder 6's `Demos\AndroidDemoCpp`.
- `.\build.ps1 -Run` builds `AndroidDemoCpp.apk` with RAD Studio (its C++ front end, through the IDE's build) and, with
  `-Run`, installs it on the device `adb` reaches and starts it. Without `-Run` it only builds the package.
- `-Ide <RAD6Studio.exe>` and `-Adb <adb.exe>` choose the two programs when they are not found on the `PATH` (or in
  `…\Android\Sdk\platform-tools`).

The program is the source of the demo: read `AndroidDemoCpp.cpp`. [ANDROID.md](../../source/ANDROID.md#c-programs) (also
installed as *Help ▸ Android Programs*, and in the Start menu) lists the whole C++ subset it may use.
