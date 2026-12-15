# Run-MixedGate.ps1
#
# The F6.1 gate: a C++ class must be able to extend a Pascal (RTL) class and both must live in one DEX.
# It compiles tests\android\mixed\TestMixed.dpr against a built IDE's units and runs it; the test compiles a small
# Pascal program (the Pascal front end writes the RTL classes), lowers a C++ TDerived : public TBase, emits it into
# the same TDexFile and Builds once, then asserts both classes are there and TDerived's super is TBase.
#
# Usage:
#   .\Run-MixedGate.ps1 -IdeOutDir C:\build\rad6\ide      (the folder with the IDE's .dcu/.pas units)
#   .\Run-MixedGate.ps1                                   (tries ..\build\ide, else fails)
#
param(
  [string]$IdeOutDir,
  [string]$CompiledDir = ''
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$rtl  = Join-Path $root 'source\android\rtl'
$src  = Join-Path $root 'tests\android\mixed\TestMixed.dpr'

if (-not $IdeOutDir) {
  foreach ($cand in @((Join-Path $root 'build\ide'), (Join-Path $root 'build\rad6\ide'))) {
    if (Test-Path -LiteralPath $cand) { $IdeOutDir = $cand; break }
  }
}
if (-not $IdeOutDir -or -not (Test-Path -LiteralPath $IdeOutDir)) {
  throw "IDE units not found; pass -IdeOutDir <folder with the built IDE's .dcu files>"
}

$dcc = 'C:\Program Files (x86)\Borland\CBuilder6\Bin\dcc32.exe'
if (-not (Test-Path -LiteralPath $dcc)) { throw "dcc32 not found at $dcc" }

$tmp = Join-Path ([IO.Path]::GetTempPath()) ('mixedgate_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $tmp | Out-Null
try {
  Push-Location $tmp
  try {
    . (Join-Path $PSScriptRoot 'IdeUnitPath.ps1')
    $u = Get-IdeUnitPath -IdeOutDir $IdeOutDir -CompiledDir $CompiledDir -Dcc $dcc
    & $dcc -B -Q @($u.PackageArgs) "-U$($u.UnitPath)" "-I$($u.UnitPath)" "-R$($u.ResPath)" "-E$tmp" $src 2>&1 | Out-Null
    $exe = Join-Path $tmp 'TestMixed.exe'
    if (-not (Test-Path -LiteralPath $exe)) { throw "TestMixed did not build (see dcc32 output above)" }
    $out = & $exe $rtl 2>&1
    $out | ForEach-Object { Write-Host $_ }
    if (($out -join "`n") -notmatch 'MIXED DEX OK') { throw "mixed gate failed" }
  }
  finally { Pop-Location }
  Write-Host 'Mixed gate: OK' -ForegroundColor Green
}
finally {
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
