# Run-CppExcGate.ps1
#
# The F7h gate: a C++ program's CAUGHT exception stops the debugger. It builds a C++ app whose work() throws a user
# exception (class MyErr, made to extend Throwable) inside try/catch in a loop, installs and starts it, forwards its
# JDWP port, then TestCppExcSession locates MyErr among the program's own classes, confirms it extends Throwable, sets
# the per-class exception request (caught+uncaught) the session uses, and checks the throw stops the VM flagged caught.
# Asserts "CPP EXC SESSION OK".
#
# Usage:
#   .\Run-CppExcGate.ps1 -IdeOutDir <folder with the built IDE's .dcu> -Adb <adb.exe> [-Serial <serial>] [-ExtraUnitDirs <dirs>]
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
$resPath = (Resolve-Path (Join-Path (Split-Path $dcc) '..\Lib\Obj') -ErrorAction SilentlyContinue)
if (-not $resPath) { $resPath = '' }
$adbArgs = @()
if ($Serial -ne '') { $adbArgs = @('-s', $Serial) }
function Adb { param([string[]]$A) & $Adb @adbArgs @A }

$tmp = Join-Path ([IO.Path]::GetTempPath()) ('cppexcgate_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $tmp | Out-Null
$apk = Join-Path $tmp 'ExcLive.apk'
$pkg = 'org.rad6studio.cppexclive'
try {
  Push-Location $tmp
  foreach ($p in 'TestCppExcLive', 'TestCppExcSession') {
    & $dcc @pkgArgs -Q "-U$unitPath" "-I$unitPath" "-R$resPath" "-E$tmp" (Join-Path $root "tests\android\mixed\$p.dpr") 2>&1 | Out-Null
    if (-not (Test-Path (Join-Path $tmp "$p.exe"))) { throw "$p did not build" }
  }
  & (Join-Path $tmp 'TestCppExcLive.exe') $rtl $apk (Join-Path $tmp 'debug.key') 2>&1 | Out-Null
  if (-not (Test-Path $apk)) { throw 'exc APK did not build' }
  Pop-Location

  Adb @('shell','am','force-stop',$pkg) | Out-Null
  Adb @('uninstall',$pkg) | Out-Null
  $inst = Adb @('install','-r',$apk) 2>&1
  if (($inst -join "`n") -notmatch 'Success') { throw "install failed: $inst" }
  Adb @('shell','am','start','-n',"$pkg/.Main") | Out-Null
  Start-Sleep -Milliseconds 3000
  $appPid = (Adb @('shell','pidof',$pkg) | Out-String).Trim()
  if (-not $appPid) { throw 'app process not running' }
  Adb @('forward','--remove','tcp:8706') 2>&1 | Out-Null
  Adb @('forward','tcp:8706',"jdwp:$appPid") 2>&1 | Out-Null
  $out = & (Join-Path $tmp 'TestCppExcSession.exe') 8706 2>&1
  $out | ForEach-Object { Write-Host $_ }
  Adb @('forward','--remove','tcp:8706') 2>&1 | Out-Null
  Adb @('shell','am','force-stop',$pkg) | Out-Null
  if (($out -join "`n") -notmatch 'CPP EXC SESSION OK') { throw 'C++ caught-exception gate failed' }
  Write-Host 'CppExc gate: OK' -ForegroundColor Green
}
finally {
  Adb @('forward','--remove','tcp:8706') 2>&1 | Out-Null
  Adb @('shell','am','force-stop',$pkg) 2>&1 | Out-Null
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
