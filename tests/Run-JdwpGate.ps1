# Run-JdwpGate.ps1
#
# The F7b gate: a real JDWP session against a C++ Android app must report the .cpp line table and local-variable
# table (what a breakpoint, a step and the variable view consume) for a C++ method - proving the debug info the C++
# generator emits is correct at the JDWP boundary, through the same SdDbgJdwp client the IDE debugger uses.
#
# It builds a debug app (TestMixedDebugRun), installs and starts it on the device, forwards its JDWP port, then runs
# TestJdwpTables to query the line/variable tables of LCppUnit.work and asserts "JDWP TABLES OK".
#
# Usage:
#   .\Run-JdwpGate.ps1 -IdeOutDir <folder with the built IDE's .dcu> -Adb <adb.exe> [-Serial <serial>]
# Requires a connected device (the app is installed and started normally; a debuggable app exposes JDWP on its pid).
param(
  [Parameter(Mandatory=$true)][string]$IdeOutDir,
  [Parameter(Mandatory=$true)][string]$Adb,
  [string]$Serial = '',
  [string]$ExtraUnitDirs = '',
  [string]$CompiledDir = ''
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$rtl  = Join-Path $root 'source\android\rtl'
$dcc  = 'C:\Program Files (x86)\Borland\CBuilder6\Bin\dcc32.exe'
if (-not (Test-Path -LiteralPath $dcc)) { throw "dcc32 not found at $dcc" }
if (-not (Test-Path -LiteralPath $Adb)) { throw "adb not found at $Adb" }
. (Join-Path $PSScriptRoot 'IdeUnitPath.ps1')
$ide = Get-IdeUnitPath -IdeOutDir $IdeOutDir -ExtraUnitDirs $ExtraUnitDirs -CompiledDir $CompiledDir -Dcc $dcc
$unitPath = $ide.UnitPath
$pkgArgs = $ide.PackageArgs
$adbArgs = @()
if ($Serial -ne '') { $adbArgs = @('-s', $Serial) }
function Adb { param([string[]]$A) & $Adb @adbArgs @A }

$tmp = Join-Path ([IO.Path]::GetTempPath()) ('jdwpgate_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $tmp | Out-Null
$apk = Join-Path $tmp 'DebugDemo.apk'
try {
  # build the debug app
  Push-Location $tmp
  & $dcc @pkgArgs -Q "-U$unitPath" "-I$unitPath" "-R$($ide.ResPath)" "-E$tmp" (Join-Path $root 'tests\android\mixed\TestMixedDebugRun.dpr') 2>&1 | Out-Null
  if (-not (Test-Path (Join-Path $tmp 'TestMixedDebugRun.exe'))) { throw 'TestMixedDebugRun did not build' }
  & (Join-Path $tmp 'TestMixedDebugRun.exe') $rtl $apk (Join-Path $tmp 'k.key') 2>&1 | Out-Null
  if (-not (Test-Path $apk)) { throw 'debug APK did not build' }
  # build the JDWP table tool
  & $dcc @pkgArgs -Q "-U$unitPath" "-I$unitPath" "-R$($ide.ResPath)" "-E$tmp" (Join-Path $root 'tests\android\mixed\TestJdwpTables.dpr') 2>&1 | Out-Null
  if (-not (Test-Path (Join-Path $tmp 'TestJdwpTables.exe'))) { throw 'TestJdwpTables did not build' }
  Pop-Location

  Adb @('shell','am','clear-debug-app') | Out-Null
  Adb @('shell','am','force-stop','org.rad6studio.mixdebug') | Out-Null
  Adb @('uninstall','org.rad6studio.mixdebug') | Out-Null
  $inst = Adb @('install','-r',$apk) 2>&1
  if (($inst -join "`n") -notmatch 'Success') { throw "install failed: $inst" }
  Adb @('shell','am','start','-n','org.rad6studio.mixdebug/.Main') | Out-Null
  Start-Sleep -Milliseconds 3500
  $appPid = (Adb @('shell','pidof','org.rad6studio.mixdebug') | Out-String).Trim()
  if (-not $appPid) { throw 'app process not running' }
  Adb @('forward','--remove','tcp:8701') 2>&1 | Out-Null
  Adb @('forward','tcp:8701',"jdwp:$appPid") 2>&1 | Out-Null
  $out = & (Join-Path $tmp 'TestJdwpTables.exe') 8701 'LCppUnit;' work 2>&1
  $out | ForEach-Object { Write-Host $_ }
  Adb @('forward','--remove','tcp:8701') 2>&1 | Out-Null
  if (($out -join "`n") -notmatch 'JDWP TABLES OK') { throw 'JDWP tables gate failed' }
  Write-Host 'JDWP gate: OK' -ForegroundColor Green
}
finally {
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
