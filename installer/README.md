# D6 Studio's Setup

`D6Studio.iss` is Setup's source (Inno Setup 6). It installs D6 Studio into an installed Delphi 6
with Update 2 and patches that Delphi 6's RTL and VCL in place; [source/README.md](../source/README.md)
describes what it changes and what uninstalling gives back.

## Building it

`tools\release\Make-Installer.ps1` assembles `payload\` and `payload-files.iss` and, with
`-Compile`, runs Inno Setup 6's `ISCC.exe`:

```powershell
.\tools\release\Make-Installer.ps1 -Compile
```

It takes the IDE from `C:\build\ide-161` (or `-IdeDir`), `bugreport.exe` from
`C:\build\bugreport` (or `-BugReportExe`) and the Windows 11 units from `C:\build\w11` (or
`-W11DcuDir`) - builds of `tools\port\Build-Ide.ps1`, `source\bugreport.dpr` and
`components\W11\W11Components.dpk` - and the experts, packages, demos, documents and patch from
this repository. The resulting Setup is `dist\D6Studio-<version>-setup.exe`.

## Testing it on a copy of Delphi 6

Setup finds Delphi 6 through `RootDir` of its registry key. For a test, it also takes:

- `/Delphi=<folder>` - the Delphi 6 folder to install into;
- `/SystemFolder=<folder>` - the 32-bit system folder whose run-time packages `patch.ps1` and
  `inuse.ps1` read (a copy of `SysWOW64`);
- `/WinHelp=no` - do not touch Microsoft's WinHelp viewer.

For example:

```powershell
.\dist\D6Studio-1.6.2.0-setup.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART `
  /Delphi=C:\build\d6-applied /SystemFolder=C:\build\sys-applied /WinHelp=no
```

The uninstaller is `<Delphi 6>\D6Studio\unins000.exe`.

## What runs while it installs

- `patch\patch.ps1` (the patch's own script): `-Check`, then the patch; on uninstall
  `-Restore -Setup` (`-Setup` lets it run before the uninstaller's own files are gone);
- `inuse.ps1` - the programs that use Delphi 6's run-time packages, so Setup asks to close them;
- `winhelp.ps1` - writes the WinHelp viewer's Resource-Protected files: takes their ownership,
  copies, gives the owner back to TrustedInstaller.

`redist\winhelp` is Microsoft's WinHelp viewer from KB917607 (Windows 8.1), the same files
Microsoft lets a program redistribute.

# RAD Studio's Setup (C++Builder 6)

`RAD6Studio.iss` is the Setup of **RAD Studio** - the same Pascal IDE built with C++Builder 6's
`dcc32` - for an installed **C++Builder 6 with Update 4** (Enterprise or Professional). It installs the IDE into
`<BCB6>\Bin\RAD6Studio.exe` and patches that C++Builder 6 in place: `patch\Update4` - applied by
`tools\pkg\Apply-PatchBCB6.ps1` - replaces rtl60/vcl60/dbrtl60/vcldb60/vclx60 (in the 32-bit
system folder), the units and static libraries under `Lib`, the C++ headers under `Include` and
the VCL sources under `Source`.

`tools\release\Make-InstallerBCB6.ps1` assembles `payload-bcb6\` (the IDE from
`work\p2\ide`, built by `tools\port\Build-IdeBCB6.ps1`, and `cb6build.exe` from `work\cb6build`,
built by `tools\port\Build-CB6Build.ps1`) and `payload-files-bcb6.iss`, then runs Inno Setup 6's
`ISCC.exe`:

```powershell
.\tools\release\Make-InstallerBCB6.ps1 -Compile
```

The resulting Setup is `dist\RADStudio-<version>-setup.exe` (currently
`RADStudio-1.6.6.1-setup.exe`). It finds C++Builder 6 through
`RootDir` of `HKEY_CURRENT_USER` or `HKEY_LOCAL_MACHINE\Software\Borland\C++Builder\6.0`; for a
test on a copy it takes `/BcbRoot=<folder>` and `/SystemFolder=<folder>` (the 32-bit system
folder whose packages are patched). The patch's applier and payload stay in
`<BCB6>\RAD6Studio\`, so the uninstaller puts C++Builder 6's own files back. Setup also creates a
**RAD Studio** shortcut on the desktop and removes it at uninstall.

The Setup installs the IDE, the document set and the C++Builder 6 patch. The exception-report and
DUnit runner sources are compiled into the IDE's resources; the Delphi 6 help file and the remote
debugger are not installed yet.

The Setup was tested on empty folders and on a copy of the 311 real files the patch replaces:
install and uninstall, with `/BcbRoot=` and `/SystemFolder=`. The IDE arrived in `Bin`, the patch's
files under `Lib` and the system folder, the shortcut was created, and the uninstall restored the
original files' SHA-256 values. Close `bcb.exe` before installing (the applier refuses to run while
it is open).

