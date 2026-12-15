# Run-CppEvalGate.ps1
#
# The F7f gate: the C++ expression evaluator (SdDroidCppExpr) computing over REAL JDWP values of a live device frame -
# the engine of the C++ debugger's Evaluate/Modify. It builds a C++ app whose main() calls work(3) and then spins inside
# work(), installs and starts it, forwards its JDWP port, then TestCppEvalQuery suspends the VM, finds the LCppUnit.work
# frame, reads its live locals (x=3, a=4, b=8) and evaluates C++ expressions over them (a+b=12 ...). Asserts
# "CPP EVAL LIVE OK".
#
# Usage:
#   .\Run-CppEvalGate.ps1 -IdeOutDir <folder with the built IDE's .dcu> -Adb <adb.exe> [-Serial <serial>] [-ExtraUnitDirs <dirs>]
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
$resPath = (Resolve-Path (Join-Path (Split-Path $dcc) '..\Lib\Obj') -ErrorAction SilentlyContinue)
if (-not $resPath) { $resPath = '' }
$adbArgs = @()
if ($Serial -ne '') { $adbArgs = @('-s', $Serial) }
function Adb { param([string[]]$A) & $Adb @adbArgs @A }

$tmp = Join-Path ([IO.Path]::GetTempPath()) ('cppevalgate_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $tmp | Out-Null
$apk = Join-Path $tmp 'EvalLive.apk'
$pkg = 'org.rad6studio.cppevallive'
try {
  Push-Location $tmp
  foreach ($p in 'TestCppEvalLive', 'TestCppEvalQuery') {
    & $dcc @pkgArgs -Q "-U$unitPath" "-I$unitPath" "-R$resPath" "-E$tmp" (Join-Path $root "tests\android\mixed\$p.dpr") 2>&1 | Out-Null
    if (-not (Test-Path (Join-Path $tmp "$p.exe"))) { throw "$p did not build" }
  }
  & (Join-Path $tmp 'TestCppEvalLive.exe') $rtl $apk (Join-Path $tmp 'debug.key') 2>&1 | Out-Null
  if (-not (Test-Path $apk)) { throw 'eval APK did not build' }
  Pop-Location

  Adb @('shell','am','force-stop',$pkg) | Out-Null
  Adb @('uninstall',$pkg) | Out-Null
  $inst = Adb @('install','-r',$apk) 2>&1
  if (($inst -join "`n") -notmatch 'Success') { throw "install failed: $inst" }
  Adb @('shell','am','start','-n',"$pkg/.Main") | Out-Null
  Start-Sleep -Milliseconds 2500
  $appPid = (Adb @('shell','pidof',$pkg) | Out-String).Trim()
  if (-not $appPid) { throw 'app process not running' }
  Adb @('forward','--remove','tcp:8702') 2>&1 | Out-Null
  Adb @('forward','tcp:8702',"jdwp:$appPid") 2>&1 | Out-Null
  $out = & (Join-Path $tmp 'TestCppEvalQuery.exe') 8702 2>&1
  $out | ForEach-Object { Write-Host $_ }
  Adb @('forward','--remove','tcp:8702') 2>&1 | Out-Null
  Adb @('shell','am','force-stop',$pkg) | Out-Null
  if (($out -join "`n") -notmatch 'CPP EVAL LIVE OK') { throw 'C++ eval gate failed' }
  Write-Host 'CppEval gate: OK' -ForegroundColor Green
}
finally {
  Adb @('forward','--remove','tcp:8702') 2>&1 | Out-Null
  Adb @('shell','am','force-stop',$pkg) 2>&1 | Out-Null
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
