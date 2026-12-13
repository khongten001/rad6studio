# Run-CppDemoGate.ps1
#
# The F8f gate: the C++ Android demo (demos\androidcpp\AndroidDemoCpp.cpp) builds with RAD Studio's C++ front end and
# runs on the device showing what each C++ feature did. It runs the demo's own build.ps1 -Run (IDE headless build +
# adb install + start) against a built RAD6Studio.exe, then reads the screen and checks the labels are there.
#
# Usage:
#   .\Run-CppDemoGate.ps1 -IdeOutDir <folder with the built RAD6Studio.exe> -Adb <adb.exe> [-Serial <serial>]
param(
  [Parameter(Mandatory=$true)][string]$IdeOutDir,
  [Parameter(Mandatory=$true)][string]$Adb,
  [string]$Serial = ''
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$demo = Join-Path $root 'demos\androidcpp'
$ide  = Join-Path $IdeOutDir 'RAD6Studio.exe'
if (-not (Test-Path -LiteralPath $ide)) { throw "RAD6Studio.exe not found in $IdeOutDir" }
if (-not (Test-Path -LiteralPath $Adb)) { throw "adb not found at $Adb" }
$adbArgs = @()
if ($Serial -ne '') { $adbArgs = @('-s', $Serial) }

$apk = Join-Path ([IO.Path]::GetTempPath()) 'cppdemogate\AndroidDemoCpp.apk'
New-Item -ItemType Directory -Force (Split-Path $apk) | Out-Null

& pwsh -NoProfile -File (Join-Path $demo 'build.ps1') -Run -Ide $ide -Adb $Adb -Apk $apk
if (-not (Test-Path -LiteralPath $apk)) { throw 'the demo did not build' }

Start-Sleep -Seconds 3
$texts = ''
for ($try = 0; $try -lt 6; $try++) {
  & $Adb @adbArgs shell uiautomator dump /sdcard/cppdemo.xml 2>&1 | Out-Null
  $xml = (& $Adb @adbArgs shell cat /sdcard/cppdemo.xml 2>&1 | Out-String)
  $texts = ([regex]::Matches($xml, 'text="([^"]*)"') | ForEach-Object { $_.Groups[1].Value }) -join ' | '
  if ($texts -like '*C++ on Android*') { break }
  Start-Sleep -Seconds 2
}
Write-Host "on-device texts: $texts"

$want = @(
  'C++ on Android',
  'Inheritance + pure virtual',
  'String: Hello, C++ on Android!',
  'Enum: the chosen colour is Green',
  'Operators: Vec(3) == Vec(3) and Vec(3) + Vec(3) == 6',
  'Pointers: objects made with new and freed with delete'
)
$missing = @($want | Where-Object { $texts -notlike "*$_*" })
& $Adb @adbArgs shell am force-stop org.rad6studio.androidcppdemo 2>&1 | Out-Null
if ($missing.Count -gt 0) { throw "the demo's labels were not all shown missing: $($missing -join '; ')" }
Write-Host 'CppDemo gate: OK' -ForegroundColor Green
