# Build-IdeBCB6.ps1
#
# Builds the IDE (source\D6Studio.dpr) with C++Builder 6's dcc32 against the
# rebuilt packages of Phase 1.
#
# What it takes from where:
#
#   <CompiledDir>\{rtl,vcl,dbrtl,vcldb,vclx}\<pkg>.dcp   the rebuilt compile-time
#                                                       packages (Build-RtlPackages.ps1)
#   <BcbRoot>\Lib\Obj\designide.dcp                          Borland's design packages
#   <ExtraDir>\<unit>.dcu                                the units no package holds
#                                                       (Build-ExtraUnits.ps1)
#
# dcc32 (BCB6, Delphi 6 level) prefers a unit's .dcu over a package when both
# are on the unit path, so the unit path holds only the .dcp files and the
# .dcu files that belong to no package: Lib itself stays off it.
#
# The program must use run-time packages: designide60.bpl is loaded at start-up
# and shares the RTL/VCL with the program - a program that linked them
# statically would have its own System besides designide's.
#
# Example:
#   .\Build-IdeBCB6.ps1
#   .\Build-IdeBCB6.ps1 -OutDir ..\..\work\p2\ide -SkipResources

param(
  [string]$BcbRoot = 'C:\Program Files (x86)\Borland\CBuilder6',
  [string]$CompiledDir,
  [string]$ExtraDir,
  [string]$OutDir,
  [string]$SourceDir,
  [string]$Project,
  [string[]]$ExtraUnits = @('ShLwApi', 'BCrypt', 'PowrProf', 'UserEnv', 'WinSock2',
    'WtsApi32', 'FastMM4', 'FastMM4Messages', 'ModernMan', 'ModernManUtf8',
    'ActnMan', 'dblookup'),
  [string[]]$Packages = @('rtl', 'vcl', 'dbrtl', 'vcldb', 'vclx'),
  [switch]$SkipResources
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $CompiledDir) { $CompiledDir = Join-Path $repoRoot 'work\p1\build' }
if (-not $ExtraDir) { $ExtraDir = Join-Path $repoRoot 'work\p1\extra' }
if (-not $OutDir) { $OutDir = Join-Path $repoRoot 'work\p2\ide' }
if (-not $SourceDir) { $SourceDir = Join-Path $repoRoot 'source' }
if (-not $Project) { $Project = Join-Path $SourceDir 'D6Studio.dpr' }

$bin = Join-Path $BcbRoot 'Bin'
$dcc = Join-Path $bin 'dcc32.exe'
$brcc = Join-Path $bin 'brcc32.exe'
foreach ($p in @($dcc, $brcc, $Project)) {
  if (-not (Test-Path -LiteralPath $p)) { throw "Missing: $p" }
}

if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
$OutDir = (Resolve-Path -LiteralPath $OutDir).Path

# 1. the package and unit folders the compiler searches
$pkgDir = Join-Path $OutDir '_pkgs'
$unitDir = Join-Path $OutDir '_units'
foreach ($d in $pkgDir, $unitDir) {
  if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
  New-Item -ItemType Directory -Path $d | Out-Null
}
foreach ($pkg in $Packages) {
  $dcp = Join-Path (Join-Path $CompiledDir $pkg) "$pkg.dcp"
  if (-not (Test-Path -LiteralPath $dcp)) { throw "Missing package: $dcp" }
  Copy-Item -LiteralPath $dcp -Destination $pkgDir
}
$designide = Join-Path $BcbRoot 'Lib\Obj\designide.dcp'
if (-not (Test-Path -LiteralPath $designide)) { throw "Missing: $designide" }
Copy-Item -LiteralPath $designide -Destination $pkgDir
foreach ($u in $ExtraUnits) {
  $dcu = Join-Path $ExtraDir "$u.dcu"
  if (-not (Test-Path -LiteralPath $dcu)) { throw "Missing extra unit: $dcu" }
  Copy-Item -LiteralPath $dcu -Destination $unitDir
}

# 1b. RAD Studio's own program icon and version information: D6Studio.res with
# RAD_Logo.ico as MAINICON; D6Studio.dpr links it under RAD6. It goes to the
# project's folder, where dcc32's {$R RAD6Studio.res} finds it before the -R
# folders (a stale copy there would otherwise hide the one built here).
$iconRes = Join-Path $SourceDir 'RAD6Studio.res'
& (Join-Path $PSScriptRoot 'New-Rad6IconRes.ps1') `
  -SourceRes (Join-Path $SourceDir 'D6Studio.res') `
  -Icon (Join-Path $SourceDir 'RAD_Logo.ico') `
  -OutRes $iconRes `
  -OriginalFilename 'RAD6Studio.exe' | Out-Null

# 2. the resource script -> .res, which the compiler links
if (-not $SkipResources) {
  $rc = Join-Path $SourceDir 'D6StudioRes.rc'
  if (-not (Test-Path -LiteralPath $rc)) { throw "Missing: $rc" }
  Push-Location (Split-Path -Parent $rc)
  try {
    $r = & $brcc '-dRAD6' $rc 2>&1
    if ($LASTEXITCODE -ne 0) { throw ("brcc32 failed: " + ($r -join ' ')) }
  }
  finally { Pop-Location }
}

# 3. compile and link
$dirs = New-Object System.Collections.Generic.List[string]
$dirs.Add($OutDir)
$dirs.Add($SourceDir)
foreach ($d in (Get-ChildItem -LiteralPath $SourceDir -Recurse -Directory)) {
  # android\rtl is the Android compiler's input, not the IDE's: its units shadow
  # SysUtils and the rest with Android's own, and `{$JAVA}` is no dcc32 directive
  if ($d.FullName -like '*\android\rtl') { continue }
  $dirs.Add($d.FullName)
}
$dirs.Add($pkgDir)
$dirs.Add($unitDir)
$unitPath = ($dirs | Select-Object -Unique) -join ';'

# BCB6's dcc32 reads its own dcc32.cfg, whose -u puts the *installed* Lib and
# Lib\Obj on the unit path; their .dcu would win over the packages. A cfg in
# the current folder is read as well, so one is written there for the build and
# removed afterwards. The program's `in 'ide\...pas'` paths are relative to the
# current folder, so the compiler runs in the source folder.
$cfg = Join-Path $SourceDir 'dcc32.cfg'
Set-Content -LiteralPath $cfg -Value ('-u"' + (Join-Path $OutDir '_none') + '"') -Encoding ASCII

$resPath = $OutDir + ';' + (Join-Path $SourceDir '..') + ';' + (Join-Path $BcbRoot 'Lib')
$pkgList = ($Packages + 'designide') -join ';'
$dccArgs = @('-B', '-Q', '-GD', '-DRAD6', "-LU$pkgList",
  "-N$OutDir", "-E$OutDir", "-U$unitPath", "-I$unitPath", "-R$resPath", $Project)

Push-Location $SourceDir
try {
  $log = & $dcc @dccArgs 2>&1 | ForEach-Object { "$_" }
  $code = $LASTEXITCODE
}
finally { Pop-Location; Remove-Item -LiteralPath $cfg -Force -ErrorAction SilentlyContinue }

$errors = @($log | Select-String -Pattern 'Fatal:|Error:' | ForEach-Object { $_.Line })
$built = Join-Path $OutDir ([IO.Path]::GetFileNameWithoutExtension($Project) + '.exe')
if ($code -ne 0 -or $errors.Count -gt 0 -or -not (Test-Path -LiteralPath $built)) {
  $errors | Select-Object -First 25 | ForEach-Object { Write-Output $_ }
  throw ("IDE build failed (exit {0}, {1} errors)" -f $code, $errors.Count)
}

# the IDE's own name, distinct from D6 Studio's D6Studio.exe (which it shares the source with)
$exe = Join-Path $OutDir 'RAD6Studio.exe'
Move-Item -LiteralPath $built -Destination $exe -Force
$builtMap = Join-Path $OutDir ([IO.Path]::GetFileNameWithoutExtension($Project) + '.map')
if (Test-Path -LiteralPath $builtMap) {
  Move-Item -LiteralPath $builtMap -Destination (Join-Path $OutDir 'RAD6Studio.map') -Force
}

Write-Output ("IDE built: {0} ({1:N0} bytes)" -f $exe, (Get-Item -LiteralPath $exe).Length)

# 4. the files the program needs beside it
$copied = @()
foreach ($pkg in $Packages) {
  $bpl = Join-Path (Join-Path $CompiledDir $pkg) ($pkg + '60.bpl')
  if (-not (Test-Path -LiteralPath $bpl)) { throw "Missing run-time package: $bpl" }
  Copy-Item -LiteralPath $bpl -Destination $OutDir -Force
  $copied += (Split-Path -Leaf $bpl)
}
foreach ($name in 'designide60.bpl', 'coreide60.bpl', 'designdgm60.bpl') {
  $src = Join-Path $bin $name
  if (-not (Test-Path -LiteralPath $src)) { throw "Missing: $src" }
  Copy-Item -LiteralPath $src -Destination $OutDir -Force
  $copied += $name
}
foreach ($name in 'Scintilla.dll', 'Lexilla.dll') {
  $src = Join-Path (Join-Path $repoRoot 'scintilla') $name
  if (Test-Path -LiteralPath $src) {
    Copy-Item -LiteralPath $src -Destination $OutDir -Force
    $copied += $name
  }
}
# the memory manager the extra units (FastMM4) were built against
$extraMm = Join-Path $ExtraDir 'borlndmm.dll'
if (Test-Path -LiteralPath $extraMm) {
  Copy-Item -LiteralPath $extraMm -Destination $OutDir -Force
  $copied += 'borlndmm.dll'
}

Write-Output ("  beside it: " + ($copied -join ', '))