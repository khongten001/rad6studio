<#
  build.ps1 - builds AndroidDemoCpp.apk with RAD Studio's C++ front end and, with -Run, installs and starts it.

  The program is a hand-written .cpp (its main() builds the form in code), so it is built by the IDE's headless
  "cppandroidapp <cpp> <apk>" build - the same C++ front end an Android Run uses. RAD Studio's Setup installs this demo
  into C++Builder 6's Demos\AndroidDemoCpp; -Ide and -Adb choose RAD6Studio.exe and adb.exe when they are not found.

  Usage:  .\build.ps1 [-Run] [-Ide <RAD6Studio.exe>] [-Adb <adb.exe>]
#>
param(
  [switch]$Run,
  [string]$Ide = '',
  [string]$Adb = '',
  [string]$Cpp = (Join-Path $PSScriptRoot 'AndroidDemoCpp.cpp'),
  [string]$Apk = (Join-Path $PSScriptRoot 'AndroidDemoCpp.apk')
)
$ErrorActionPreference = 'Stop'

function Find-Ide {
  param([string]$Hint)
  if ($Hint -and (Test-Path -LiteralPath $Hint)) { return (Resolve-Path -LiteralPath $Hint).Path }
  $c = Get-Command RAD6Studio.exe -ErrorAction SilentlyContinue
  if ($c) { return $c.Source }
  foreach ($key in 'HKCU:\Software\Borland\C++Builder\6.0', 'HKLM:\SOFTWARE\WOW6432Node\Borland\C++Builder\6.0',
                   'HKLM:\SOFTWARE\Borland\C++Builder\6.0') {
    $p = Get-ItemProperty $key -ErrorAction SilentlyContinue
    if ($p -and $p.RootDir) {
      $x = Join-Path $p.RootDir 'Bin\RAD6Studio.exe'
      if (Test-Path -LiteralPath $x) { return $x }
    }
  }
  throw 'no RAD6Studio.exe (pass -Ide <path>)'
}
function Find-Adb {
  param([string]$Hint)
  if ($Hint -and (Test-Path -LiteralPath $Hint)) { return (Resolve-Path -LiteralPath $Hint).Path }
  $c = Get-Command adb.exe -ErrorAction SilentlyContinue
  if ($c) { return $c.Source }
  $x = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
  if (Test-Path -LiteralPath $x) { return $x }
  throw 'no adb.exe (pass -Adb <path>)'
}

$ide = Find-Ide $Ide
$cppFull = (Resolve-Path -LiteralPath $Cpp).Path
New-Item -ItemType Directory -Force (Split-Path $Apk) | Out-Null
if (Test-Path -LiteralPath $Apk) { Remove-Item -LiteralPath $Apk -Force }

Add-Type -TypeDefinition @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class SdDemoBuild {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct CDS { public IntPtr dwData; public int cbData; public IntPtr lpData; }
  public static string ClassOf(IntPtr h){ var c=new StringBuilder(256); GetClassNameW(h,c,256); return c.ToString(); }
  public static List<IntPtr> TopLevel(uint pid){ var l=new List<IntPtr>(); EnumWindows((h,x)=>{ uint p; GetWindowThreadProcessId(h,out p); if(p==pid) l.Add(h); return true; }, IntPtr.Zero); return l; }
  public static long CopyData(IntPtr h, long id, string s){
    var b=Encoding.Default.GetBytes(s); IntPtr d=Marshal.AllocHGlobal(b.Length+1);
    Marshal.Copy(b,0,d,b.Length); Marshal.WriteByte(d,b.Length,0);
    var c=new CDS(); c.dwData=(IntPtr)id; c.cbData=b.Length+1; c.lpData=d;
    IntPtr pc=Marshal.AllocHGlobal(Marshal.SizeOf(typeof(CDS))); Marshal.StructureToPtr(c,pc,false);
    IntPtr r=SendMessage(h,0x004A,IntPtr.Zero,pc); Marshal.FreeHGlobal(pc); Marshal.FreeHGlobal(d); return (long)r; }
}
'@

$env:D6S_POS = '-4000,-4000'
$ideDir = Split-Path $ide
$proc = Start-Process -FilePath $ide -WorkingDirectory $ideDir -PassThru
try {
  Start-Sleep -Seconds 9
  $proc.Refresh()
  if ($proc.HasExited) { throw "RAD Studio exited (code $($proc.ExitCode))" }
  $best = -999
  foreach ($h in [SdDemoBuild]::TopLevel([uint32]$proc.Id)) {
    if ([SdDemoBuild]::ClassOf($h) -eq 'TAppBuilder') {
      $r = [SdDemoBuild]::CopyData($h, 0xD7C0DE, "cppandroidapp $cppFull $Apk")
      if ($r -gt $best) { $best = $r }
    }
  }
  if ($best -ne 1) { throw "RAD Studio's C++ build failed (result $best)" }
  if (-not (Test-Path -LiteralPath $Apk)) { throw 'no .apk was built' }
  Write-Host "built $Apk"
}
finally {
  Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
}

if ($Run) {
  $adb = Find-Adb $Adb
  & $adb shell am force-stop org.rad6studio.androidcppdemo 2>&1 | Out-Null
  & $adb install -r $Apk | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "adb install failed ($LASTEXITCODE)" }
  & $adb shell am start -n 'org.rad6studio.androidcppdemo/.Main' | Out-Null
  Write-Host 'started on the device'
}
