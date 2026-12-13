# Run-HppGate.ps1
#
# The F5 gate: the committed C++ RTL headers (Include\Android\*.hpp + Android.hpp) must be exactly what
# SdHppGen produces from the RTL sources (source\android\rtl\*.pas). It regenerates them into a temp
# folder and compares, so a change to a unit's interface without regenerating its header (or a hand edit of
# a generated header) fails the build.
#
# Usage:
#   .\Run-HppGate.ps1                       (expects the generator in ..\build\hppgen or ..\tools\hppgen)
#   .\Run-HppGate.ps1 -HppGen C:\path\HppGen.exe
#
param(
  [string]$HppGen
)
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$rtl  = Join-Path $root 'source\android\rtl'
$inc  = Join-Path $root 'Include\Android'

if (-not $HppGen) {
  foreach ($cand in @(
      (Join-Path $root 'build\hppgen\HppGen.exe'),
      (Join-Path $root 'tools\hppgen\HppGen.exe'),
      (Join-Path $env:TEMP 'opencode\cpp-android\hppgen\HppGen.exe'))) {
    if (Test-Path -LiteralPath $cand) { $HppGen = $cand; break }
  }
}
if (-not $HppGen -or -not (Test-Path -LiteralPath $HppGen)) {
  throw "HppGen.exe not found; build tools\hppgen\HppGen.dpr for your target, or pass -HppGen <path>"
}

$tmp = Join-Path ([IO.Path]::GetTempPath()) ('hppgate_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $tmp | Out-Null
try {
  & $HppGen $rtl $tmp | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "SdHppGen failed (exit $LASTEXITCODE) - an RTL interface did not parse" }

  $errors = New-Object System.Collections.Generic.List[string]
  $genNames = @(Get-ChildItem -LiteralPath $tmp -Filter *.hpp | ForEach-Object { $_.Name } | Sort-Object)
  $incNames = @(Get-ChildItem -LiteralPath $inc -Filter *.hpp -ErrorAction SilentlyContinue | ForEach-Object { $_.Name } | Sort-Object)

  foreach ($n in $genNames) {
    if ($incNames -notcontains $n) { $errors.Add("missing in Include\Android: $n"); continue }
    $a = Get-Content -LiteralPath (Join-Path $tmp $n) -Raw
    $b = Get-Content -LiteralPath (Join-Path $inc $n) -Raw
    if ($a -ne $b) { $errors.Add("drifted: $n") }
  }
  foreach ($n in $incNames) {
    if ($genNames -notcontains $n) { $errors.Add("stale in Include\Android (no RTL unit): $n") }
  }

  if ($errors.Count -gt 0) {
    Write-Host ('Hpp gate: {0} problem(s)' -f $errors.Count) -ForegroundColor Red
    $errors | ForEach-Object { Write-Host ('  - ' + $_) }
    exit 1
  }
  Write-Host ('Hpp gate: OK ({0} headers match the RTL)' -f $genNames.Count) -ForegroundColor Green
}
finally {
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
