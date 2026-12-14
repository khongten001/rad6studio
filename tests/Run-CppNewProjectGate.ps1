# Run-CppNewProjectGate.ps1
#
# The regression gate for New Items' C++ Android Application: it must save a real C++Builder project
# (.bpr) - not a Delphi one and not just a loose .cpp that "Project not found" on open. The gate drives a
# built RAD6Studio.exe headless (the D6S_POS test mode): the "newcppandroidproj <file.bpr>" verb writes the
# .bpr, its C++ form program (<Proj>.cpp) and the blank form (<Proj>.dfm) and opens it as an Android C++
# project; the .bpr must carry <PLATFORM value="Android"/>; and the created form must build to an .apk with
# the "cppformapp" verb.
#
# Usage:
#   .\Run-CppNewProjectGate.ps1 -IdeOutDir <folder with the built RAD6Studio.exe>
param(
  [Parameter(Mandatory=$true)][string]$IdeOutDir
)
$ErrorActionPreference = 'Stop'
$ide = Join-Path $IdeOutDir 'RAD6Studio.exe'
if (-not (Test-Path -LiteralPath $ide)) { throw "RAD6Studio.exe not found in $IdeOutDir" }

$work = Join-Path ([IO.Path]::GetTempPath()) ('cppnewproj_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $work | Out-Null
$bpr = Join-Path $work 'Proj.bpr'
$cpp = Join-Path $work 'Proj.cpp'
$uh = Join-Path $work 'Unit1.h'
$uc = Join-Path $work 'Unit1.cpp'
$ud = Join-Path $work 'Unit1.dfm'
$apk = Join-Path $work 'Proj.apk'

Add-Type -TypeDefinition @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class SdNewProj {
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
$proc = Start-Process -FilePath $ide -WorkingDirectory (Split-Path $ide) -PassThru
try {
  Start-Sleep -Seconds 9
  $proc.Refresh()
  if ($proc.HasExited) { throw "RAD Studio exited (code $($proc.ExitCode))" }
  function Send-Verb([string]$v) {
    $best = -999
    foreach ($h in [SdNewProj]::TopLevel([uint32]$proc.Id)) {
      if ([SdNewProj]::ClassOf($h) -eq 'TAppBuilder') {
        $r = [SdNewProj]::CopyData($h, 0xD7C0DE, $v)
        if ($r -gt $best) { $best = $r }
      }
    }
    return $best
  }

  $r1 = Send-Verb "newcppandroidproj $bpr"
  if ($r1 -ne 1) { throw "newcppandroidproj failed (result $r1): the C++ Android project did not open as an Android C++ project" }
  foreach ($f in $bpr, $cpp, $uh, $uc, $ud) {
    if (-not (Test-Path -LiteralPath $f)) { throw "the C++ Android VCL project is not complete: $f is missing" }
  }
  if (-not (Select-String -LiteralPath $bpr -Pattern 'PLATFORM value="Android"' -Quiet)) {
    throw 'the .bpr does not carry <PLATFORM value="Android"/>'
  }
  if (-not (Select-String -LiteralPath $cpp -Pattern 'int main\(' -Quiet) -or
      -not (Select-String -LiteralPath $cpp -Pattern 'Application->CreateForm\(__classid\(TForm1\), &Form1\)' -Quiet)) {
    throw 'the project source is not int main() with the three Application lines'
  }

  $r2 = Send-Verb "cppvclapp $bpr $apk"
  if ($r2 -ne 1) { throw "cppvclapp failed (result $r2): the VCL project did not build" }
  if (-not (Test-Path -LiteralPath $apk)) { throw 'the VCL project built no .apk' }

  Write-Host ("project: {0}; apk {1} bytes" -f (Split-Path $bpr -Leaf), (Get-Item -LiteralPath $apk).Length)
  Write-Host 'CppNewProject gate: OK' -ForegroundColor Green
}
finally {
  Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
  Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}
