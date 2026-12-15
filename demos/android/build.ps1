<#
  Builds the Android demos of AndroidDemos.bpg with RAD Studio's command-line build (cb6build.exe, which RAD Studio's
  Setup installs into C++Builder 6's Bin): each program's .dof names Android as its target platform, so RAD Studio's own
  compiler makes its package, signed by RAD Studio's debug key. With -Run <folder> one of them is installed on the device
  adb reaches - a phone with USB debugging on, or an emulator - and started.

  Usage:  .\build.ps1 [-Run Controls|ComCtrls|Canvas|Threads|Forms|Scrolling|MoreControls|Sockets|Device|Database|Actions|Notes|Media|Web|Material]
#>
param([ValidateSet('', 'Controls', 'ComCtrls', 'Canvas', 'Threads', 'Forms', 'Scrolling', 'MoreControls', 'Sockets', 'Device', 'Database', 'Actions', 'Notes', 'Media', 'Web', 'Material')][string]$Run = '')
$ErrorActionPreference = 'Stop'
$cb6build = (Get-Command cb6build.exe -ErrorAction SilentlyContinue).Source
if (-not $cb6build) {
  foreach ($key in 'HKCU:\Software\Borland\C++Builder\6.0', 'HKLM:\SOFTWARE\WOW6432Node\Borland\C++Builder\6.0',
                   'HKLM:\SOFTWARE\Borland\C++Builder\6.0') {
    $p = Get-ItemProperty $key -ErrorAction SilentlyContinue
    if ($p -and $p.RootDir -and (Test-Path (Join-Path $p.RootDir 'Bin\cb6build.exe'))) { $cb6build = Join-Path $p.RootDir 'Bin\cb6build.exe'; break }
  }
}
if (-not $cb6build) { throw 'no cb6build.exe (RAD Studio installs it into C++Builder 6''s Bin)' }
& $cb6build (Join-Path $PSScriptRoot 'AndroidDemos.bpg')
if ($LASTEXITCODE -ne 0) { throw "cb6build failed ($LASTEXITCODE)" }
if ($Run) {
  $apk = Join-Path $PSScriptRoot "$Run\${Run}Demo.apk"
  $adb = (Get-Command adb.exe -ErrorAction SilentlyContinue).Source
  if (-not $adb) { $adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe' }
  if (-not (Test-Path $adb)) { throw 'no adb.exe: install Android''s platform tools' }
  & $adb install -r $apk
  if ($LASTEXITCODE -ne 0) { throw "adb install failed ($LASTEXITCODE)" }
  & $adb shell am start -n "org.rad6studio.demos.$($Run.ToLower())/.Main"
}
