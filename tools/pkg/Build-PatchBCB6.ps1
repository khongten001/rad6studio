# Build-PatchBCB6.ps1
#
# Assembles the C++Builder 6 update payload from the Phase 1 build outputs:
#
#   <OutDir>\Files\System\*.bpl            rtl60, vcl60, dbrtl60, vcldb60, vclx60
#   <OutDir>\Files\Bin\borlndmm.dll        the FastMM4 memory manager of ShareMem
#   <OutDir>\Files\Bin\FastMM_FullDebugMode.dll
#   <OutDir>\Files\Lib\Obj\*.dcu, *.dcp     the units the modernisation compiles
#   <OutDir>\Files\Lib\Release\*.lib,*.bpi  the static libraries and import libs
#   <OutDir>\Files\Include\vcl\*.hpp        the generated C++ headers
#   <OutDir>\Files\Source\vcl\*             the merged and the new sources
#   <OutDir>\manifest.txt                  sha256|size|<target path> per file
#
# Every file is stored whole. (The Delphi 6 payload stores binary deltas to
# avoid shipping Borland's files; that is a packaging step for later, the
# layout here is the same either way.)
#
# C++Builder 6 keeps the five run-time packages in the 32-bit system folder,
# not in Bin, which is why they are under SysWOW64.
#
# Example:
#   .\Build-PatchBCB6.ps1
#   .\Build-PatchBCB6.ps1 -Check     # compare the payload with the build

param(
  [string]$OutDir,
  [string]$CompiledDir,
  [string]$LibDir,
  [string]$ExtraDir,
  [string]$SourceTree,
  [switch]$Check
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $OutDir) { $OutDir = Join-Path $repoRoot 'patch\Update4' }
if (-not $CompiledDir) { $CompiledDir = Join-Path $repoRoot 'work\p1\build' }
if (-not $LibDir) { $LibDir = Join-Path $repoRoot 'work\p1\libs' }
if (-not $ExtraDir) { $ExtraDir = Join-Path $repoRoot 'work\p1\extra' }
if (-not $SourceTree) { $SourceTree = Join-Path $repoRoot 'work\p1\src-bcb6' }
foreach ($p in @($CompiledDir, $LibDir, $ExtraDir, $SourceTree)) {
  if (-not (Test-Path -LiteralPath $p)) { throw "Missing $p" }
}

$runtimePackages = @('rtl', 'vcl', 'dbrtl', 'vcldb', 'vclx')
$extraUnits = @('BCrypt', 'PowrProf', 'ShLwApi', 'UserEnv', 'WinSock2', 'WtsApi32',
  'FastMM4', 'FastMM4Messages', 'ModernMan', 'ModernManUtf8', 'ActnMan', 'dblookup')

# target path -> source path
$files = [ordered]@{}

# the five run-time packages
foreach ($pkg in $runtimePackages) {
  $bpl = Get-ChildItem -LiteralPath (Join-Path $CompiledDir $pkg) -Filter "${pkg}60.bpl" -File -ErrorAction SilentlyContinue |
    Select-Object -First 1
  if (-not $bpl) { throw "No ${pkg}60.bpl in $CompiledDir\$pkg" }
  $files["System\$($bpl.Name)"] = $bpl.FullName
}

# the DLLs
foreach ($dll in @('borlndmm.dll', 'FastMM_FullDebugMode.dll')) {
  $p = Join-Path $ExtraDir $dll
  if (-not (Test-Path -LiteralPath $p)) { throw "Missing $p - run Build-ExtraUnits.ps1" }
  $files["Bin\$dll"] = $p
}

# the compiled units: the package ones (System and SysInit from the stage
# directory), plus the units no package holds
$dcuDirs = @((Join-Path $CompiledDir '_system')) + ($runtimePackages | ForEach-Object { Join-Path $CompiledDir $_ })
foreach ($d in $dcuDirs) {
  foreach ($dcu in Get-ChildItem -LiteralPath $d -Filter '*.dcu' -File) {
    $files["Lib\Obj\$($dcu.Name)"] = $dcu.FullName
  }
}
foreach ($u in $extraUnits) {
  $dcu = Join-Path $ExtraDir "$u.dcu"
  if (-not (Test-Path -LiteralPath $dcu)) { throw "Missing $dcu - run Build-ExtraUnits.ps1" }
  $files["Lib\Obj\$u.dcu"] = $dcu
}

# the packages' .dcp
foreach ($pkg in $runtimePackages) {
  $dcp = Join-Path $CompiledDir "$pkg\$pkg.dcp"
  if (Test-Path -LiteralPath $dcp) { $files["Lib\Obj\$pkg.dcp"] = $dcp }
}

# the static libraries and their import libraries
foreach ($lib in Get-ChildItem -LiteralPath (Join-Path $LibDir 'lib') -Filter '*.lib' -File) {
  $files["Lib\Release\$($lib.Name)"] = $lib.FullName
}
foreach ($bpi in Get-ChildItem -LiteralPath (Join-Path $LibDir 'bpi') -Filter '*.bpi' -File) {
  $files["Lib\Release\$($bpi.Name)"] = $bpi.FullName
}

# the generated C++ headers
foreach ($hpp in Get-ChildItem -LiteralPath (Join-Path $LibDir 'hpp') -Filter '*.hpp' -File) {
  $files["Include\vcl\$($hpp.Name)"] = $hpp.FullName
}

# the sources the patch changes or adds: the unit sources and their resources, never the compiler's own
# output (.obj, .hpp) that a build in the tree leaves beside them
foreach ($src in Get-ChildItem -LiteralPath $SourceTree -File) {
  if ($src.Extension -notin '.pas', '.inc', '.dpr', '.dpk', '.res', '.rc', '.manifest', '.dfm', '.txt') { continue }
  $files["Source\vcl\$($src.Name)"] = $src.FullName
}

# --- write or check ---------------------------------------------------------
if (-not $Check) { $filesDir = Join-Path $OutDir 'Files'; if (Test-Path -LiteralPath $filesDir) { Remove-Item -LiteralPath $filesDir -Recurse -Force } }
$stale = 0
$lines = New-Object System.Collections.Generic.List[string]
foreach ($target in $files.Keys) {
  $source = $files[$target]
  $sha = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash.ToLowerInvariant()
  $size = (Get-Item -LiteralPath $source).Length
  $lines.Add(("{0}|{1}|{2}" -f $sha, $size, $target))
  $dest = Join-Path (Join-Path $OutDir 'Files') $target
  if ($Check) {
    if (-not (Test-Path -LiteralPath $dest)) { Write-Output "missing  $target"; $stale++ }
    elseif ((Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash.ToLowerInvariant() -ne $sha) {
      Write-Output "stale    $target"; $stale++
    }
  }
  else {
    $dir = Split-Path -Parent $dest
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    Copy-Item -LiteralPath $source -Destination $dest -Force
  }
}

if ($Check) {
  Write-Output ("payload: {0} files, {1} missing or stale" -f $files.Count, $stale)
  if ($stale -gt 0) { exit 1 }
  exit 0
}

$manifest = Join-Path $OutDir 'manifest.txt'
Set-Content -LiteralPath $manifest -Value $lines -Encoding ASCII

$readme = @'
# RAD Studio - C++Builder 6 update payload

Install over C++Builder 6 Update 4 (English, 32-bit). The files go to the
C++Builder 6 folder as the manifest's third column says:

    System\             the five run-time packages (rtl60, vcl60, dbrtl60,
                        vcldb60, vclx60), into the 32-bit system folder
                        (SysWOW64), where C++Builder 6 keeps them
    Bin\                borlndmm.dll (the FastMM4 memory manager ShareMem uses)
                        and FastMM_FullDebugMode.dll
    Lib\Obj\            the compiled units and the packages' .dcp
    Lib\Release\        the static libraries and the import libraries
    Include\vcl\        the generated C++ headers
    Source\vcl\         the modernised and the new sources

Close bcb.exe first: it keeps the .bpl, .dcu and .lib files open. The Delphi 6
Studio of the same installation shares SysWOW64\rtl60.bpl etc., so an
installation that has both IDEs takes this patch for both of them.

manifest.txt has one line per file: sha256|size|<path below the C++Builder 6
folder>. tools\pkg\Build-PatchBCB6.ps1 -Check compares the payload with the
build.
'@
Set-Content -LiteralPath (Join-Path $OutDir 'README.md') -Value $readme -Encoding UTF8

$total = 0
foreach ($t in $files.Keys) { $total += (Get-Item -LiteralPath $files[$t]).Length }
Write-Output ("payload: {0} files, {1:N1} MB -> {2}" -f $files.Count, ($total / 1MB), $OutDir)
$files.Keys | Group-Object { ($_ -split '\\')[0..1] -join '\' } |
  Sort-Object Name | ForEach-Object { "  {0,-22} {1}" -f $_.Name, $_.Count }
