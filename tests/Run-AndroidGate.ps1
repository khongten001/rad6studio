# Run-AndroidGate.ps1
#
# Checks the structure of built Android packages (.apk) without a device or an emulator:
#   - it is a ZIP that holds AndroidManifest.xml (binary AXML), classes.dex and resources.arsc;
#   - classes.dex begins with the Dalvik magic "dex\n";
#   - it carries an APK signature: v2 (the "APK Sig Block 42" block before the central directory)
#     or v1 (META-INF/*.RSA with a matching *.SF).
#
# It can build a project first with cb6build -platform Android, then check the .apk it writes.
#
# Usage:
#   .\Run-AndroidGate.ps1 -Apk ..\demos\android\AndroidDemo.apk
#   .\Run-AndroidGate.ps1 -Cb6Build C:\build\cb6build.exe -DemoProject ..\demos\android\AndroidDemo.dpr
#
# This is the gate the C++ front end is added behind: whatever produces classes.dex, the package it is packed
# into must still pass it.

param(
  [string[]]$Apk = @(),
  [string]$Cb6Build,
  [string]$DemoProject
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem | Out-Null

function Test-Apk([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) { throw "no APK: $Path" }
  $z = [IO.Compression.ZipFile]::OpenRead($Path)
  try {
    $names = @($z.Entries | ForEach-Object { $_.FullName })
    $errors = New-Object System.Collections.Generic.List[string]
    # a minimal package from SdApk holds the binary manifest and the code; resources.arsc is only there when
    # the program has resources, so it is reported, not required.
    foreach ($need in 'AndroidManifest.xml', 'classes.dex') {
      if ($names -notcontains $need) { $errors.Add("missing $need") }
    }
    $hasRes = $names -contains 'resources.arsc'
    $m = $z.GetEntry('AndroidManifest.xml')
    if ($m) {
      $s = $m.Open(); $b = New-Object byte[] 8; [void]$s.Read($b, 0, 8); $s.Dispose()
      if (-not ($b[0] -eq 3 -and $b[1] -eq 0 -and $b[2] -eq 8 -and $b[3] -eq 0)) { $errors.Add('AndroidManifest.xml is not binary AXML') }
    }
    $d = $z.GetEntry('classes.dex')
    if ($d) {
      $s = $d.Open(); $b = New-Object byte[] 8; [void]$s.Read($b, 0, 8); $s.Dispose()
      $magic = [Text.Encoding]::ASCII.GetString($b, 0, 4)
      if ($magic -ne "dex`n") { $errors.Add("classes.dex magic is not dex (got '$magic')") }
    }
    $hasV1 = [bool](($names | Where-Object { $_ -match '^META-INF/.*\.RSA$' }) -and ($names | Where-Object { $_ -match '^META-INF/.*\.SF$' }))
    $hasV2 = $false
    $fs = [IO.File]::OpenRead($Path)
    try {
      $len = $fs.Length
      $seek = [Math]::Max([int64]0, $len - 262144)
      $fs.Position = $seek
      $buf = New-Object byte[] ([int]($len - $seek))
      [void]$fs.Read($buf, 0, $buf.Length)
      if ([Text.Encoding]::ASCII.GetString($buf).Contains('APK Sig Block 42')) { $hasV2 = $true }
    } finally { $fs.Dispose() }
    if (-not ($hasV1 -or $hasV2)) { $errors.Add('no APK signature (v1 or v2)') }
    $sig = if ($hasV2 -and $hasV1) { 'v1+v2' } elseif ($hasV2) { 'v2' } elseif ($hasV1) { 'v1' } else { 'none' }
    [pscustomobject]@{
      Apk           = Split-Path $Path -Leaf
      Entries       = $names.Count
      DexBytes      = if ($d) { $d.Length } else { 0 }
      ManifestBytes = if ($m) { $m.Length } else { 0 }
      Resources     = $hasRes
      Signature     = $sig
      Ok            = ($errors.Count -eq 0)
      Problems      = ($errors -join '; ')
    }
  } finally { $z.Dispose() }
}

if ($Cb6Build -and $DemoProject) {
  & $Cb6Build $DemoProject -platform Android
  if ($LASTEXITCODE -ne 0) { throw "cb6build failed ($LASTEXITCODE)" }
  $built = [IO.Path]::ChangeExtension($DemoProject, '.apk')
  if (Test-Path -LiteralPath $built) { $Apk = @($Apk) + $built }
}

if (-not $Apk -or @($Apk).Count -eq 0) { throw 'nothing to check: pass -Apk <file...> or -Cb6Build with -DemoProject' }

$results = @(@($Apk) | ForEach-Object { Test-Apk $_ })
$results | Format-Table -AutoSize | Out-String | Write-Output
$bad = @($results | Where-Object { -not $_.Ok })
if ($bad.Count -gt 0) {
  $bad | ForEach-Object { Write-Output ("FAIL {0}: {1}" -f $_.Apk, $_.Problems) }
  throw "$($bad.Count) APK(s) failed the Android gate"
}
Write-Output ("Android gate: {0} APK(s) OK" -f $results.Count)
