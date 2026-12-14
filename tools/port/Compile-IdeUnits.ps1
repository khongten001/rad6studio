# Compile-IdeUnits.ps1
#
# Compiles the IDE's units one by one against a Delphi 6 (with the patch) and
# reports each unit's first errors, so the port can be worked off unit by unit
# instead of stopping at the project's first fatal error.
#
# The units come from the .dpr: every "<Name> in '<path>'" entry. Each is
# compiled with the project's unit search path plus a shared output folder, so
# the units that do compile are reused by the next ones (as dcc32 would when it
# builds the project).
#
# Example:
#   .\Compile-IdeUnits.ps1 -Delphi C:\build\replay2\D6 -OutDir C:\build\ide
#   .\Compile-IdeUnits.ps1 -Delphi C:\build\replay2\D6 -OutDir C:\build\ide -Only SdDelphiDir,SdSettings

param(
  [Parameter(Mandatory = $true)][string]$Delphi,
  [Parameter(Mandatory = $true)][string]$OutDir,
  [string]$SourceDir,
  [string]$Project,
  [string[]]$Only = @(),
  # stop at the first unit that fails, to fix it before going on
  [switch]$StopOnError,
  [switch]$Quiet
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $SourceDir) { $SourceDir = Join-Path $repoRoot 'source' }
if (-not $Project) { $Project = Join-Path $SourceDir 'D6Studio.dpr' }

$dcc = Join-Path $Delphi 'Bin\dcc32.exe'
$lib = Join-Path $Delphi 'Lib'
foreach ($p in @($dcc, $lib, $Project)) {
  if (-not (Test-Path -LiteralPath $p)) { throw "Missing: $p" }
}

if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
$OutDir = (Resolve-Path -LiteralPath $OutDir).Path

# the project's units, in the order the .dpr lists them
$units = New-Object System.Collections.Generic.List[object]
foreach ($m in [regex]::Matches([IO.File]::ReadAllText($Project), "(?im)^\s*(\w+)\s+in\s+'([^']+)'")) {
  $file = Join-Path $SourceDir $m.Groups[2].Value.Replace('\', '\')
  $units.Add([pscustomobject]@{ Unit = $m.Groups[1].Value; File = $file })
}
if ($units.Count -eq 0) { throw "No '<Unit> in '<file>'' entries in $Project" }

if ($Only.Count -gt 0) {
  $units = @($units | Where-Object { $Only -contains $_.Unit })
}

$dirs = New-Object System.Collections.Generic.List[string]
$dirs.Add($OutDir)
$dirs.Add($SourceDir)
foreach ($d in (Get-ChildItem -LiteralPath $SourceDir -Recurse -Directory)) {
  # android\rtl is the Android compiler's input, not the IDE's: its units shadow
  # SysUtils and the rest with Android's own, and `{$JAVA}` is no dcc32 directive
  if ($d.FullName -like '*\android\rtl') { continue }
  $dirs.Add($d.FullName)
}
$dirs.Add($lib)
$unitPath = ($dirs | Select-Object -Unique) -join ';'

$flags = @('-B', '-Q', '-LUrtl;vcl;designide', "-U$unitPath", "-I$unitPath", "-R$unitPath")

$results = New-Object System.Collections.Generic.List[object]
$failed = 0
$okCount = 0

foreach ($u in $units) {
  if (-not (Test-Path -LiteralPath $u.File)) {
    $results.Add([pscustomobject]@{ Unit = $u.Unit; Ok = $false; Errors = 'missing file' })
    $failed++
    continue
  }
  Push-Location $OutDir
  try {
    $o = & $dcc @flags $u.File 2>&1
    $code = $LASTEXITCODE
  }
  finally { Pop-Location }

  # the first error and the count; hints and warnings do not stop the build
  $errors = @($o | Select-String -Pattern '(^|\s)(Error|Fatal):' | ForEach-Object { $_.Line.Trim() })
  $ok = ($code -eq 0)
  if ($ok) { $okCount++ } else { $failed++ }
  $results.Add([pscustomobject]@{
      Unit = $u.Unit
      Ok = $ok
      Errors = if ($errors.Count) { $errors[0] } else { "exit $code" }
      More = [Math]::Max(0, $errors.Count - 1)
    })
  if (-not $ok -and -not $Quiet) { Write-Output ("FAIL {0,-28} {1}" -f $u.Unit, $results[$results.Count - 1].Errors) }
  if (-not $ok -and $StopOnError) { break }
}

if (-not $Quiet) {
  Write-Output ''
  Write-Output ("units: {0}  compiled: {1}  failed: {2}" -f $results.Count, $okCount, $failed)
  $results | Where-Object { -not $_.Ok } | Format-Table Unit, Errors, More -AutoSize -Wrap
}
if ($failed -gt 0) { exit 1 }
exit 0
