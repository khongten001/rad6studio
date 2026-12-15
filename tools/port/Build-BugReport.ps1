# Build-BugReport.ps1
#
# Builds bugreport.exe (source\bugreport.dpr), Help | Create Bug Report's tool, with C++Builder 6's dcc32 against
# the units of a built IDE (Build-IdeBCB6.ps1's -OutDir) and the packages it was built with. The program links the
# patched RTL/VCL statically - it runs from C++Builder 6's Bin, beside RAD6Studio.exe, and reads the IDE's crash
# log (error.log) back into bugreport.txt.
#
# Usage:
#   .\Build-BugReport.ps1 -IdeDir C:\build\rad6\ide -CompiledDir C:\build\rad6\rtl `
#     -ExtraDir C:\build\rad6\ide\_units -OutDir C:\build\bugreport

param(
  [string]$BcbRoot = 'C:\Program Files (x86)\Borland\CBuilder6',
  [Parameter(Mandatory = $true)][string]$IdeDir,
  [Parameter(Mandatory = $true)][string]$CompiledDir,
  [Parameter(Mandatory = $true)][string]$ExtraDir,
  [string]$OutDir,
  [string]$SourceDir
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $SourceDir) { $SourceDir = Join-Path $repoRoot 'source' }
if (-not $OutDir) { $OutDir = Join-Path $repoRoot 'work\bugreport' }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$dcc = Join-Path $BcbRoot 'Bin\dcc32.exe'
$project = Join-Path $SourceDir 'bugreport.dpr'
foreach ($p in $dcc, $project, $IdeDir) {
  if (-not (Test-Path -LiteralPath $p)) { throw "not found: $p" }
}

# the units: the IDE's own .dcu, its extras, the packages it was built with (statically linked), the sources
$units = New-Object System.Collections.Generic.List[string]
$units.Add($OutDir)
$units.Add($IdeDir)
foreach ($u in @('_units')) {
  $d = Join-Path $IdeDir $u
  if (Test-Path -LiteralPath $d) { $units.Add($d) }
}
foreach ($p in '_system', 'rtl', 'vcl', 'dbrtl', 'vcldb', 'vclx') {
  $d = Join-Path $CompiledDir $p
  if (Test-Path -LiteralPath $d) { $units.Add($d) }
}
if (Test-Path -LiteralPath $ExtraDir) { $units.Add($ExtraDir) }
foreach ($d in 'source', 'source\ide', 'source\runtime', 'source\debugger', 'source\codeinsight',
  'source\designer', 'source\bugreport') {
  $units.Add((Join-Path $repoRoot $d))
}
$unitPath = ($units | Select-Object -Unique) -join ';'

# the resources: the VCL's .res, the modernized units' own and the resource library of the build
$res = New-Object System.Collections.Generic.List[string]
foreach ($d in (Join-Path $repoRoot 'build-cache\res\Lib'), (Join-Path $repoRoot 'patch\Update4\Files\Source\vcl'),
  (Join-Path $BcbRoot 'Lib'), (Join-Path $BcbRoot 'Lib\Obj')) {
  if (Test-Path -LiteralPath $d) { $res.Add($d) }
}
$resPath = $res -join ';'

Push-Location $SourceDir
try {
  $log = & $dcc -B -Q -GD -DRAD6 "-E$OutDir" "-N$OutDir" "-U$unitPath" "-I$unitPath" "-R$resPath" $project 2>&1 |
    ForEach-Object { "$_" }
  $code = $LASTEXITCODE
}
finally { Pop-Location }

$errors = @($log | Select-String -Pattern 'Fatal:|Error:' | ForEach-Object { $_.Line })
if ($errors.Count) { $errors | ForEach-Object { Write-Host $_ -ForegroundColor Red } }
$exe = Join-Path $OutDir 'bugreport.exe'
if (($code -ne 0) -or -not (Test-Path -LiteralPath $exe)) {
  throw ("bugreport.exe build failed (exit {0}, {1} errors)" -f $code, $errors.Count)
}
$size = (Get-Item -LiteralPath $exe).Length
"bugreport.exe built: $exe ($("{0:N0}" -f $size) bytes)"
