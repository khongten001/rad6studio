# Merge-D6ToBCB6.ps1
#
# Builds a BCB6 source tree with d6studio's modernisation applied:
#   base   = d6studio\work\orig\Source        (Delphi 6 original)
#   ours   = CBuilder6\Source\vcl            (BCB6 U4 source)
#   theirs = d6studio\work\src\Source         (d6studio's modernised D6 source)
#
# For every unit the D6 patch changes, git merge-file does a 3-way merge into
# <OutDir>\<unit>. For the new units it copies d6studio's source. A conflict is
# reported in merge-report.csv and left in the file with conflict markers.
#
# This is a Phase 0/1 tool: it does not touch any installed file.

param(
  [Parameter(Mandatory = $true)][string]$OutDir,
  [string]$RepoRoot = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),
  [string]$D6Work = 'D:\Soft\DevTools\Cpp\Merge\d6studio\work',
  [string]$BcbSource = 'C:\Program Files (x86)\Borland\CBuilder6\Source\vcl',
  # The d6studio patch's source list: the units it changes and the files it
  # adds. Default to this repository's own (frozen 1.5-era) copy; a newer
  # d6studio passes its patch\Update2 directories here.
  [string]$DeltaDir,
  [string]$NewDir,
  [string]$NewLibDir
)

$ErrorActionPreference = 'Stop'
if (-not $DeltaDir) { $DeltaDir = Join-Path $RepoRoot 'patch\Update2\Delta\Source' }
if (-not $NewDir) { $NewDir = Join-Path $RepoRoot 'patch\Update2\New\Source' }
if (-not $NewLibDir) { $NewLibDir = Join-Path $RepoRoot 'patch\Update2\New\Lib' }
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
$OutDir = (Resolve-Path -LiteralPath $OutDir).Path

$baseRoot = Join-Path $D6Work 'orig\Source'
$theirRoot = Join-Path $D6Work 'src\Source'
if (-not (Test-Path $baseRoot)) { throw "Missing $baseRoot" }
if (-not (Test-Path $theirRoot)) { throw "Missing $theirRoot" }

# index both source trees by file name (case-insensitive)
function Index-Tree([string]$root) {
  $h = @{}
  Get-ChildItem -LiteralPath $root -Recurse -File | ForEach-Object {
    $k = $_.Name.ToLowerInvariant()
    if (-not $h.ContainsKey($k)) { $h[$k] = $_.FullName }
  }
  return $h
}
$baseIndex = Index-Tree $baseRoot
$theirIndex = Index-Tree $theirRoot
$oursIndex = Index-Tree $BcbSource

$report = New-Object System.Collections.Generic.List[object]

# --- changed units: 3-way merge ------------------------------------------
$deltas = Get-ChildItem -LiteralPath $DeltaDir -Recurse -File -Filter '*.delta'
foreach ($d in $deltas) {
  $name = $d.Name.Substring(0, $d.Name.Length - '.delta'.Length)   # e.g. Classes.pas
  $key = $name.ToLowerInvariant()
  $outFile = Join-Path $OutDir $name
  if ($key -eq 'getmem.inc') {
    if ($theirIndex.ContainsKey($key)) {
      Copy-Item $theirIndex[$key] $outFile -Force
      $report.Add([pscustomobject]@{ Unit = $name; Kind = 'copy'; Conflicts = 0 })
    } else {
      $report.Add([pscustomobject]@{ Unit = $name; Kind = 'missing-theirs'; Conflicts = -1 })
    }
    continue
  }
  if (-not $baseIndex.ContainsKey($key) -or -not $theirIndex.ContainsKey($key) -or -not $oursIndex.ContainsKey($key)) {
    $report.Add([pscustomobject]@{ Unit = $name; Kind = 'missing'; Conflicts = -1 })
    continue
  }
  Copy-Item $oursIndex[$key] $outFile -Force
  if ($name -ieq 'ActiveX.pas') {
    # its $HPPEMIT block is the same text in both trees (BCB6's and the
    # modernisation's): Delphi 6's original has one `#include <oleauto.h>` less,
    # so the three-way merge splits the block into two conflicts that have no
    # difference to resolve - keep C++Builder 6's own lines
    & git merge-file --ours $outFile $baseIndex[$key] $theirIndex[$key]
    $report.Add([pscustomobject]@{ Unit = $name; Kind = 'merge-ours'; Conflicts = 0 })
    continue
  }
  & git merge-file --diff3 $outFile $baseIndex[$key] $theirIndex[$key]
  $conflicts = $LASTEXITCODE
  $report.Add([pscustomobject]@{ Unit = $name; Kind = 'merge'; Conflicts = $conflicts })
}

# --- new units: copy ------------------------------------------------------
foreach ($f in (Get-ChildItem -LiteralPath $NewDir -Recurse -File)) {
  $key = $f.Name.ToLowerInvariant()
  $outFile = Join-Path $OutDir $f.Name
  if ($f.Extension -in '.res', '.RES') { Copy-Item $f.FullName $outFile -Force; continue }
  if ($theirIndex.ContainsKey($key)) {
    Copy-Item $theirIndex[$key] $outFile -Force
    $report.Add([pscustomobject]@{ Unit = $f.Name; Kind = 'new'; Conflicts = 0 })
  } else {
    Copy-Item $f.FullName $outFile -Force
    $report.Add([pscustomobject]@{ Unit = $f.Name; Kind = 'new-from-patch'; Conflicts = 0 })
  }
}
# the .res files the new .pas units link (ModernMan.res, ModernManUtf8.res)
if (Test-Path $NewLibDir) {
  foreach ($r in Get-ChildItem $NewLibDir -Filter '*.res' -File) {
    Copy-Item $r.FullName (Join-Path $OutDir $r.Name) -Force
  }
}

# --- SysInit: whose DCU the patch rebuilds, but not its source ------------
# The patch replaces Lib\SysInit.dcu (recompiled against the new System, which
# `uses SysInit` to reach its TLS routines) and ships no source for it: the
# unit's text is Delphi 6's and C++Builder 6's alike. System.pas cannot compile
# without it on the unit path, so the tree carries the installation's own copy.
$sysInit = Get-ChildItem -LiteralPath $BcbSource -Filter 'sysinit.pas' -File |
  Where-Object { $_.Name -ieq 'sysinit.pas' } | Select-Object -First 1
if ($sysInit) { Copy-Item $sysInit.FullName (Join-Path $OutDir 'SysInit.pas') -Force }
else { throw "SysInit.pas not found in $BcbSource" }

# --- BCB6 fixup: Borland's export ordinals in borlndmm.dll -----------------
# cgdide60.bpl imports BORLNDMM.DLL by ordinal - ordinal 2 is GetAllocMemCount -
# where Delphi 6's modules import by name only, so for BCB6 the names alone are
# not enough. The Delphi linker gives the exports their ordinals in the reverse
# order of the exports clause, so Borland's twelve appear in reverse and the
# three exports FastMM4's borlndmm.dll adds come first, above Borland's 1..12.
$mmDpr = Join-Path $OutDir 'borlndmm.dpr'
if (Test-Path -LiteralPath $mmDpr) {
  $exports = @'
{ The exports are in Borland's ordinals, and by name as well: cgdide60.bpl,
  for one, imports BORLNDMM.DLL by ordinal (ordinal 2 is GetAllocMemCount), so
  the names alone are not enough. The Delphi linker gives the exports the
  ordinals in the reverse order of this list, so Borland's twelve exports are
  listed in reverse - HeapAddRef is 12 ... GetAllocMemSize is 1 - and the three
  exports FastMM4's borlndmm.dll adds come first, above Borland's 12. }
exports
  SysAllocMem name '@Borlndmm@SysAllocMem$qqri',
  SysRegisterExpectedMemoryLeak name '@Borlndmm@SysRegisterExpectedMemoryLeak$qqrpi',
  SysUnregisterExpectedMemoryLeak name '@Borlndmm@SysUnregisterExpectedMemoryLeak$qqrpi',
  HeapAddRef name '@Borlndmm@HeapAddRef$qqrv',
  HeapRelease name '@Borlndmm@HeapRelease$qqrv',
  SysGetMem name '@Borlndmm@SysGetMem$qqri',
  SysFreeMem name '@Borlndmm@SysFreeMem$qqrpv',
  SysReallocMem name '@Borlndmm@SysReallocMem$qqrpvi',
  GetMemory,
  FreeMemory,
  ReallocMemory,
  DumpBlocks,
  GetHeapStatus,
  GetAllocMemCount,
  GetAllocMemSize;
'@
  $text = Get-Content -LiteralPath $mmDpr -Raw
  # keep the file's line endings and its end: Set-Content would add a final
  # newline and the here-string has LF where the source has CRLF
  $nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
  $block = $exports.TrimEnd() -replace "`r?`n", $nl
  $fixed = [regex]::Replace($text, '(?s)exports\r?\n.*?;', $block)
  if ($fixed -eq $text) { throw "borlndmm.dpr: no exports clause to fix" }
  [IO.File]::WriteAllText($mmDpr, $fixed, [Text.Encoding]::ASCII)
}

# --- BCB6 fixup: the locks of UxTheme -------------------------------------
# A package that links UxTheme implicitly (it is not in the unit's 'contains'
# list) gets the code but not its initialization section, so Lock can still be
# nil when the first theme call arrives. Create it on first use as well.
$uxDpr = Join-Path $OutDir 'UxTheme.pas'
if (Test-Path -LiteralPath $uxDpr) {
  $text = [IO.File]::ReadAllText($uxDpr)
  $before = @'
var
  ThemeLibrary: THandle;
  ReferenceCount: Integer;
  Lock: TCriticalSection;

procedure FreeThemeLibrary;
begin
  Lock.Enter;
'@
  $after = @'
var
  ThemeLibrary: THandle;
  ReferenceCount: Integer;
  Lock: TCriticalSection;

{ A package that links this unit implicitly (not in its 'contains' list) gets
  the code but not the initialization section, so Lock can still be nil when
  the first theme call arrives. Create it lazily as well. }
procedure EnsureLock;
begin
  if Lock = nil then
    Lock := TCriticalSection.Create;
end;

procedure FreeThemeLibrary;
begin
  EnsureLock;
  Lock.Enter;
'@
  if ($text -notmatch 'Lock: TCriticalSection;') { throw 'UxTheme.pas: Lock not found' }
  $nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
  $norm = { param($s) ($s -replace "`r`n", "`n") -replace "`n", $nl }
  $before = & $norm $before
  $after = & $norm $after
  if (-not $text.Contains($before)) { throw 'UxTheme.pas: FreeThemeLibrary not found' }
  $text = $text.Replace($before, $after)
  $initBefore = "function InitThemeLibrary: Boolean;`nbegin`n  Lock.Enter;" -replace "`r?`n", $nl
  $initAfter = "function InitThemeLibrary: Boolean;`nbegin`n  EnsureLock;`n  Lock.Enter;" -replace "`r?`n", $nl
  if (-not $text.Contains($initBefore)) { throw 'UxTheme.pas: InitThemeLibrary not found' }
  $text = $text.Replace($initBefore, $initAfter)
  [IO.File]::WriteAllText($uxDpr, $text)
}

# --- BCB6 fixup: UxTheme's C++ header does not include a C header -----------
# UxTheme.pas carries {$HPPEMIT '#include "uxtheme.h"'} for the C++ header to
# find THEMESIZE, PROPERTYORIGIN, HTHEME and the MARGINS/BP_*/DTTOPTS records.
# C++Builder 6's own uxtheme.h does not compile with its own compiler (its
# "typedef enum THEMESIZE { ... , };" has the trailing comma bcc32 5.6 refuses),
# so the unit's declarations are emitted instead (see the $sdkTypes list) and
# the include goes.
$hppEmit = Join-Path $OutDir 'UxTheme.pas'
if (Test-Path -LiteralPath $hppEmit) {
  $text = [IO.File]::ReadAllText($hppEmit)
  $needle = '{$HPPEMIT ''#include "uxtheme.h"''}'
  if (-not $text.Contains($needle)) { throw 'UxTheme.pas: no uxtheme.h HPPEMIT' }
  $text = $text.Replace($needle, '')
  [IO.File]::WriteAllText($hppEmit, $text)
}

# --- BCB6 fixup: C++ headers of the units that declare newer SDK types -----
# C++Builder 6's headers stop at the Windows XP/2003 SDK. The merged units
# declare the later records, callbacks and unions themselves, but mark them
# {$EXTERNALSYM}: that tells dcc32's header generator the C++ header already
# has them, so it writes only the typedefs and the generated .hpp does not
# compile. Dropping the directive makes dcc32 emit the type. Only the types
# C++Builder 6 lacks are listed - the ones whose C headers it has keep theirs.
$sdkTypes = [ordered]@{
  'commctrl.pas' = @(
    '_TTGETTITLE', 'BUTTON_IMAGELIST', 'tagNMBCHOTITEM', 'tagBUTTON_SPLITINFO',
    'tagNMBCDROPDOWN', '_tagEDITBALLOONTIP', 'TASKDIALOG_BUTTON', 'TASKDIALOGCONFIG',
    'PFTASKDIALOGCALLBACK')
  'DwmApi.pas' = @('_DWM_BLURBEHIND', '_DWM_THUMBNAIL_PROPERTIES', '_UNSIGNED_RATIO', '_DWM_TIMING_INFO')
  'shellapi.pas' = @('_NOTIFYICONIDENTIFIER', '_SHSTOCKICONINFO')
  'shlobj.pas' = @('_SHSTOCKICONINFO', '_tagpropertykey', '_COMDLG_FILTERSPEC', 'THUMBBUTTON', '_openasinfo')
  'UxTheme.pas' = @('_WTA_OPTIONS', '_DTTOPTS', '_BP_ANIMATIONPARAMS', '_BP_PAINTPARAMS', 'HTHEME', 'THEMESIZE', 'PROPERTYORIGIN', '_MARGINS', '_INTLIST', 'DTT_CALLBACK_PROC')
  'WindowsEx.pas' = @(
    '_RTL_SRWLOCK', '_RTL_CONDITION_VARIABLE', 'tagCHANGEFILTERSTRUCT', 'tagTOUCHINPUT',
    'tagGESTUREINFO', 'tagGESTURENOTIFYSTRUCT', 'tagGESTURECONFIG', 'tagPOINTER_INFO',
    'tagPOINTER_TOUCH_INFO', 'tagPOINTER_PEN_INFO', '_REASON_CONTEXT', '_RTL_RUN_ONCE',
    '_PROCESSOR_NUMBER', '_MEMORY_PRIORITY_INFORMATION', '_THREAD_POWER_THROTTLING_STATE',
    '_PROCESS_POWER_THROTTLING_STATE', '_STARTUPINFOEXA', '_STARTUPINFOEXW',
    '_FILE_BASIC_INFO', '_FILE_STANDARD_INFO', '_FILE_NAME_INFO', '_FILE_RENAME_INFO',
    '_FILE_DISPOSITION_INFO', '_FILE_DISPOSITION_INFO_EX', '_FILE_ALLOCATION_INFO',
    '_FILE_END_OF_FILE_INFO', '_FILE_STREAM_INFO', '_FILE_COMPRESSION_INFO',
    '_FILE_ATTRIBUTE_TAG_INFO', '_FILE_ID_BOTH_DIR_INFO', '_FILE_IO_PRIORITY_HINT_INFO',
    '_FILE_STORAGE_INFO', '_FILE_ID_128', '_FILE_ID_INFO', 'FILE_ID_DESCRIPTOR',
    '_WIN32_FIND_STREAM_DATA', 'COPYFILE2_MESSAGE', 'COPYFILE2_EXTENDED_PARAMETERS',
    '_OVERLAPPED_ENTRY', '_CACHE_DESCRIPTOR', '_SYSTEM_LOGICAL_PROCESSOR_INFORMATION',
    '_GROUP_AFFINITY', '_PROCESSOR_RELATIONSHIP', '_NUMA_NODE_RELATIONSHIP',
    '_CACHE_RELATIONSHIP', '_PROCESSOR_GROUP_INFO', '_GROUP_RELATIONSHIP',
    '_SYSTEM_LOGICAL_PROCESSOR_INFORMATION_EX', '_TIME_DYNAMIC_ZONE_INFORMATION',
    'POWERBROADCAST_SETTING', 'tagRAWINPUTHEADER', 'tagRAWMOUSE', 'tagRAWKEYBOARD',
    'tagRAWHID', 'tagRAWINPUT', 'tagRAWINPUTDEVICE', 'tagRAWINPUTDEVICELIST',
    'tagRID_DEVICE_INFO_MOUSE', 'tagRID_DEVICE_INFO_KEYBOARD', 'tagRID_DEVICE_INFO_HID',
    'tagRID_DEVICE_INFO', 'tagUPDATELAYEREDWINDOWINFO', '_ICONINFOEXA', '_ICONINFOEXW',
    'DISPLAYCONFIG_RATIONAL', 'DISPLAYCONFIG_2DREGION', 'DISPLAYCONFIG_VIDEO_SIGNAL_INFO',
    'DISPLAYCONFIG_SOURCE_MODE', 'DISPLAYCONFIG_TARGET_MODE',
    'DISPLAYCONFIG_DESKTOP_IMAGE_INFO', 'DISPLAYCONFIG_MODE_INFO',
    'DISPLAYCONFIG_PATH_SOURCE_INFO', 'DISPLAYCONFIG_PATH_TARGET_INFO',
    'DISPLAYCONFIG_PATH_INFO', 'DISPLAYCONFIG_DEVICE_INFO_HEADER',
    'DISPLAYCONFIG_SOURCE_DEVICE_NAME', 'DISPLAYCONFIG_TARGET_DEVICE_NAME',
    'DISPLAYCONFIG_TARGET_PREFERRED_MODE', 'DISPLAYCONFIG_ADAPTER_NAME',
    '_DISPLAYCONFIG_GET_ADVANCED_COLOR_INFO', '_DISPLAYCONFIG_SDR_WHITE_LEVEL',
    '_TOKEN_ELEVATION', '_TOKEN_LINKED_TOKEN', '_TOKEN_MANDATORY_LABEL',
    '_CREDENTIAL_ATTRIBUTEA', '_CREDENTIAL_ATTRIBUTEW', '_CREDENTIALA', '_CREDENTIALW',
    'PCOPYFILE2_PROGRESS_ROUTINE', 'PRAWINPUT')
  'winsvc.pas' = @(
    '_SERVICE_DELAYED_AUTO_START_INFO', '_SERVICE_FAILURE_ACTIONS_FLAG', '_SERVICE_SID_INFO',
    '_SERVICE_REQUIRED_PRIVILEGES_INFOA', '_SERVICE_REQUIRED_PRIVILEGES_INFOW',
    '_SERVICE_PRESHUTDOWN_INFO', '_SERVICE_TIMECHANGE_INFO', '_SERVICE_NOTIFY_2A',
    '_SERVICE_NOTIFY_2W', '_SERVICE_CONTROL_STATUS_REASON_PARAMSA',
    '_SERVICE_CONTROL_STATUS_REASON_PARAMSW', 'PFN_SC_NOTIFY_CALLBACK')
}
foreach ($unit in $sdkTypes.Keys) {
  $path = Join-Path $OutDir $unit
  if (-not (Test-Path -LiteralPath $path)) { throw "missing $unit" }
  $names = $sdkTypes[$unit]
  $lines = [IO.File]::ReadAllLines($path)
  $out = New-Object System.Collections.Generic.List[string]
  $removed = 0
  foreach ($line in $lines) {
    if ($line -match '^\s*\{\$EXTERNALSYM\s+(\w+)\}\s*$' -and $names -contains $matches[1]) {
      $removed++
      continue
    }
    $out.Add($line)
  }
  if ($removed -eq 0) {
    # nothing to drop: the D6 modernization declares these types without the
    # directive already (its own text of the unit won the merge), so dcc32
    # emits them and the header is what C++Builder 6 needs
    Write-Output "  $unit : nothing to drop"
  }
  [IO.File]::WriteAllLines($path, $out)
}

# System.hpp has no PPointer, so the generated WindowsEx.hpp would name a type
# that C++ does not have; the callback takes a plain Pointer instead
$wePas = Join-Path $OutDir 'WindowsEx.pas'
if (Test-Path -LiteralPath $wePas) {
  $text = [IO.File]::ReadAllText($wePas)
  $before = '    Context: PPointer): BOOL; stdcall;'
  if (-not $text.Contains($before)) { throw 'WindowsEx.pas: PINIT_ONCE_FN not found' }
  [IO.File]::WriteAllText($wePas, $text.Replace($before, '    Context: Pointer): BOOL; stdcall;'))
}

$report | Export-Csv -LiteralPath (Join-Path $OutDir 'merge-report.csv') -Encoding UTF8
$conflicted = @($report | Where-Object { $_.Conflicts -gt 0 })
Write-Output ("merged {0} files; conflicts in {1}" -f $report.Count, $conflicted.Count)
$report | Group-Object Kind | Select-Object Count, Name | Format-Table -AutoSize
if ($conflicted.Count -gt 0) {
  Write-Output 'conflicts:'
  $conflicted | ForEach-Object { "  $($_.Unit): $($_.Conflicts)" }
}
