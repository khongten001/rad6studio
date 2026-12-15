# IdeUnitPath.ps1
#
# The unit path a gate compiles its test against, from the folder a built IDE was built into (Build-IdeBCB6.ps1's
# -OutDir): its own .dcu, the extra units the IDE needs (_units: BCrypt, ShLwApi, ...) and the packages it was built with.
#
# The packages are linked *statically*, from the .dcu the package build left beside the IDE (<OutDir>\..\rtl\<pkg>):
# the IDE's packages are the patched RTL/VCL and the machine's own rtl60.bpl (the BCB 6 CD's, or a patch's) need not be
# the same. When those .dcu folders are not there (an IDE built elsewhere), the build's _pkgs are used as runtime
# packages (-LUrtl;vcl).
#
#   . "$PSScriptRoot\IdeUnitPath.ps1"
#   $u = Get-IdeUnitPath -IdeOutDir $IdeOutDir -ExtraUnitDirs $ExtraUnitDirs -Dcc $dcc
#   & $dcc @($u.PackageArgs) "-U$($u.UnitPath)" "-I$($u.UnitPath)" "-R$($u.ResPath)" ...

function Get-IdeUnitPath {
  param(
    [Parameter(Mandatory = $true)][string]$IdeOutDir,
    [string]$ExtraUnitDirs = '',
    [string]$CompiledDir = '',
    [string]$Dcc = ''
  )
  $dirs = New-Object System.Collections.Generic.List[string]
  $pkgArgs = @()
  $rtl = $CompiledDir
  if ($rtl -eq '') { $rtl = Join-Path (Split-Path -Parent $IdeOutDir) 'rtl' }
  if (Test-Path -LiteralPath $rtl) {
    # the packages' .dcu, statically linked: _system first (System's own), then rtl, vcl and the database ones
    foreach ($p in '_system', 'rtl', 'vcl', 'dbrtl', 'vcldb', 'vclx') {
      $d = Join-Path $rtl $p
      if (Test-Path -LiteralPath $d) { $dirs.Add($d) }
    }
  }
  $pkgs = Join-Path $IdeOutDir '_pkgs'
  if (($dirs.Count -eq 0) -and (Test-Path -LiteralPath $pkgs)) {
    $dirs.Add($pkgs)
    $pkgArgs = @('-LUrtl;vcl')
  }
  $dirs.Add($IdeOutDir)
  $units = Join-Path $IdeOutDir '_units'
  if (Test-Path -LiteralPath $units) { $dirs.Add($units) }
  foreach ($d in ($ExtraUnitDirs -split ';')) {
    if ($d.Trim() -ne '') { $dirs.Add($d.Trim()) }
  }
  $res = ''
  if ($Dcc -ne '') {
    $lib = Join-Path (Split-Path (Split-Path $Dcc)) 'Lib'
    $parts = @()
    foreach ($d in $lib, (Join-Path $lib 'Obj')) { if (Test-Path -LiteralPath $d) { $parts += $d } }
    $res = $parts -join ';'
  }
  return [pscustomobject]@{
    UnitPath    = ($dirs | Select-Object -Unique) -join ';'
    PackageArgs = $pkgArgs
    ResPath     = $res
  }
}
