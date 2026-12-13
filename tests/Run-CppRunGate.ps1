# Run-CppRunGate.ps1
#
# The F7c/F7d gate: the IDE's own C++-Android Run pipeline - build the .apk from the project's form
# (SdDroidBuild.BuildCppFormFromDfm, as CompileCppProject does), install it and start its activity on the device
# (AdbRunCommands, as DeployToDevice does) - must succeed end to end. It drives the off-screen IDE through its headless
# `cppandroidrun <dfm> <apk>` verb (WM_COPYDATA test protocol) and then checks the app is the device's foreground app.
#
# Usage:
#   .\Run-CppRunGate.ps1 -IdeOutDir <folder with the built RAD6Studio.exe> -Adb <adb.exe> -Dfm <form.dfm> [-Package <id>]
# Requires a connected device (the app is built, installed and started).
param(
  [Parameter(Mandatory=$true)][string]$IdeOutDir,
  [Parameter(Mandatory=$true)][string]$Adb,
  [Parameter(Mandatory=$true)][string]$Dfm,
  [string]$Package = 'org.rad6studio.cpprun',
  [int]$Wait = 10
)
$ErrorActionPreference = 'Stop'
$exe = Join-Path $IdeOutDir 'RAD6Studio.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw "RAD6Studio.exe not found in $IdeOutDir" }
if (-not (Test-Path -LiteralPath $Adb)) { throw "adb not found at $Adb" }
if (-not (Test-Path -LiteralPath $Dfm)) { throw "DFM not found at $Dfm" }

$apk = Join-Path ([IO.Path]::GetTempPath()) ('cpprungate\' + [IO.Path]::GetFileNameWithoutExtension($Dfm) + '.apk')
New-Item -ItemType Directory -Force (Split-Path $apk) | Out-Null
# adb must be on the PATH the IDE inherits (its SdDroidBuild.AdbExe looks on the PATH)
$env:PATH = (Split-Path $Adb) + ';' + $env:PATH

Add-Type -TypeDefinition @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class SdRunGate {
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

& $Adb forward --remove-all 2>&1 | Out-Null
& $Adb shell am force-stop $Package 2>&1 | Out-Null

$env:D6S_POS = '-4000,-4000'
$proc = Start-Process -FilePath $exe -WorkingDirectory $IdeOutDir -PassThru
try {
  Start-Sleep -Seconds $Wait
  $proc.Refresh()
  if ($proc.HasExited) { throw "RAD6Studio exited (code $($proc.ExitCode))" }
  $wins = [SdRunGate]::TopLevel([uint32]$proc.Id)
  $best = -999
  foreach ($h in $wins) {
    if ([SdRunGate]::ClassOf($h) -eq 'TAppBuilder') {
      $r = [SdRunGate]::CopyData($h, 0xD7C0DE, "cppandroidrun $Dfm $apk")
      if ($r -gt $best) { $best = $r }
    }
  }
  Write-Host "IDE cppandroidrun result = $best"
  if ($best -ne 1) { throw "cppandroidrun failed (result $best)" }
  if (-not (Test-Path -LiteralPath $apk)) { throw "no .apk was built" }
  Start-Sleep -Seconds 3
  $foc = (& $Adb shell dumpsys window 2>&1 | Select-String 'mCurrentFocus' | ForEach-Object { $_.Line }) -join ''
  if ($foc -notmatch [regex]::Escape($Package)) { throw "the app is not the foreground app: $foc" }
  Write-Host 'CppRun gate: OK' -ForegroundColor Green
}
finally {
  Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
}
