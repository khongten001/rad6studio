# Run-CppEventGate.ps1
#
# The gate for a C++ Android form's events: a Button1 whose .dfm names OnClick = Button1Click, the handler written
# out of class in the .cpp with ShowMessage - it must survive the build (the form part is regenerated from the .dfm,
# the handler is kept and wired) and, on the device, tapping the button shows the dialog.
#
# It builds tests\android\event\EventForm.dfm through a built RAD6Studio.exe (headless "cppformapp" verb, which merges
# the sibling EventForm.cpp), installs the .apk (package org.rad6studio.cppform), starts it, taps the button by its
# text, and checks the dialog's text appears.
#
# Usage:
#   .\Run-CppEventGate.ps1 -IdeOutDir <folder with the built RAD6Studio.exe> -Adb <adb.exe> [-Serial <serial>]
param(
  [Parameter(Mandatory=$true)][string]$IdeOutDir,
  [Parameter(Mandatory=$true)][string]$Adb,
  [string]$Serial = ''
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$ide = Join-Path $IdeOutDir 'RAD6Studio.exe'
if (-not (Test-Path -LiteralPath $ide)) { throw "RAD6Studio.exe not found in $IdeOutDir" }
if (-not (Test-Path -LiteralPath $Adb)) { throw "adb not found at $Adb" }
$adbArgs = @(); if ($Serial -ne '') { $adbArgs = @('-s', $Serial) }
function Adb { param([string[]]$A) & $Adb @adbArgs @A }

$src = Join-Path $root 'tests\android\event'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('cppeventgate_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $tmp | Out-Null
$dfm = Join-Path $tmp 'EventForm.dfm'
$apk = Join-Path $tmp 'EventForm.apk'
Copy-Item (Join-Path $src 'EventForm.dfm') $dfm -Force
Copy-Item (Join-Path $src 'EventForm.cpp') (Join-Path $tmp 'EventForm.cpp') -Force
$pkg = 'org.rad6studio.cppform'

Add-Type -TypeDefinition @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class SdEventGate {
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
$proc = Start-Process -FilePath $ide -WorkingDirectory $IdeOutDir -PassThru
try {
  Start-Sleep -Seconds 9
  $proc.Refresh()
  if ($proc.HasExited) { throw "RAD Studio exited (code $($proc.ExitCode))" }
  # the build writes the form back to the .cpp with the handler inside the class; a second build must keep it - not
  # drop a method it cannot see if it only read the tail after main (the regression this gate holds down)
  for ($pass = 1; $pass -le 2; $pass++) {
    $best = -999
    foreach ($h in [SdEventGate]::TopLevel([uint32]$proc.Id)) {
      if ([SdEventGate]::ClassOf($h) -eq 'TAppBuilder') {
        $r = [SdEventGate]::CopyData($h, 0xD7C0DE, "cppformapp $dfm $apk")
        if ($r -gt $best) { $best = $r }
      }
    }
    if ($best -ne 1) { throw "cppformapp failed on pass $pass (result $best): the form with an event handler did not build" }
    if (-not (Test-Path -LiteralPath $apk)) { throw "no .apk was built on pass $pass" }
    $cppNow = (Get-Content -LiteralPath (Join-Path $tmp 'EventForm.cpp') -Raw)
    if ($cppNow -notmatch 'Button1Click') { throw "pass $pass lost the Button1Click handler from the .cpp" }
    if ($cppNow -notmatch 'OK event') { throw "pass $pass lost the handler body from the .cpp" }
  }
  Write-Host 'the handler survives a second build (the form parts regenerate, the method stays)' -ForegroundColor Green
}
finally { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }

Adb @('shell','input','keyevent','KEYCODE_WAKEUP') | Out-Null
Adb @('shell','wm','dismiss-keyguard') | Out-Null
Adb @('shell','am','force-stop',$pkg) | Out-Null
Adb @('uninstall',$pkg) | Out-Null
$inst = Adb @('install','-r',$apk) 2>&1
if (($inst -join "`n") -notmatch 'Success') { throw "install failed: $inst" }
try {
  Adb @('shell','am','start','-S','-n',"$pkg/.Main") | Out-Null
  Start-Sleep -Seconds 4
  Adb @('shell','uiautomator','dump','/sdcard/cppev1.xml') | Out-Null
  $xml = (Adb @('shell','cat','/sdcard/cppev1.xml') 2>&1 | Out-String)
  $tap = $null
  foreach ($m in [regex]::Matches($xml, 'text="([^"]*)"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"')) {
    if ($m.Groups[1].Value -eq 'Tap') { $tap = @( (([int]$m.Groups[2].Value+[int]$m.Groups[4].Value)/2), (([int]$m.Groups[3].Value+[int]$m.Groups[5].Value)/2) ); break }
  }
  if (-not $tap) { throw 'the Tap button was not found on the form' }
  Adb @('shell','input','tap',"$($tap[0])","$($tap[1])") | Out-Null
  Start-Sleep -Seconds 2
  Adb @('shell','uiautomator','dump','/sdcard/cppev2.xml') | Out-Null
  $xml2 = (Adb @('shell','cat','/sdcard/cppev2.xml') 2>&1 | Out-String)
  $texts = ([regex]::Matches($xml2,'text="([^"]*)"') | ForEach-Object { $_.Groups[1].Value }) -join ' | '
  Write-Host "on-device texts after tap: $texts"
  if ($texts -notmatch 'OK event') { throw "the OnClick handler's ShowMessage dialog did not appear (texts: $texts)" }
  Write-Host 'CppEvent gate: OK' -ForegroundColor Green
}
finally {
  Adb @('shell','am','force-stop',$pkg) | Out-Null
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
