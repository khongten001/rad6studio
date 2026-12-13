# Run-CppLintGate.ps1
#
# The F8a gate: the C++ Android rule scanner (SdDroidCppRules) reported through the IDE's headless `cppandroidlint <file>`
# verb. It writes a sample .cpp with each refused construct (plus one inside a // comment that must be ignored), drives the
# off-screen IDE through the verb, and checks the emitted <file>.lint.txt has exactly the expected 'line: message' set.
# Device-free (the IDE is only a host for the verb; no Android build or device is involved).
#
# Usage:
#   .\Run-CppLintGate.ps1 -IdeOutDir <folder with the built RAD6Studio.exe>
param(
  [Parameter(Mandatory=$true)][string]$IdeOutDir,
  [int]$Wait = 9
)
$ErrorActionPreference = 'Stop'
$exe = Join-Path $IdeOutDir 'RAD6Studio.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw "RAD6Studio.exe not found in $IdeOutDir" }

$dir = Join-Path ([IO.Path]::GetTempPath()) 'cpplintgate'
New-Item -ItemType Directory -Force $dir | Out-Null
$src = Join-Path $dir 'Sample.cpp'
$rep = Join-Path $dir 'Sample.lint.txt'
Remove-Item $rep -ErrorAction SilentlyContinue
@'
#include <windows.h>
__declspec(dllexport) void f();
int main() {
  __asm { nop }
  // __asm in a comment must be ignored
  return 0;
}
BEGIN_MESSAGE_MAP(TForm1, TForm)
END_MESSAGE_MAP(TForm1, TForm)
template <class T> T maxx(T a, T b) { return a; }
int k = reinterpret_cast<int>(this);
'@ | Set-Content -Encoding UTF8 $src

Add-Type -TypeDefinition @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class SdLintGate {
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
$proc = Start-Process -FilePath $exe -WorkingDirectory $IdeOutDir -PassThru
try {
  Start-Sleep -Seconds $Wait
  $proc.Refresh()
  if ($proc.HasExited) { throw "RAD6Studio exited (code $($proc.ExitCode))" }
  $wins = [SdLintGate]::TopLevel([uint32]$proc.Id)
  $best = -999
  foreach ($h in $wins) {
    if ([SdLintGate]::ClassOf($h) -eq 'TAppBuilder') {
      $r = [SdLintGate]::CopyData($h, 0xD7C0DE, "cppandroidlint $src")
      if ($r -gt $best) { $best = $r }
    }
  }
  Write-Host "IDE cppandroidlint result = $best"
  if ($best -ne 1) { throw "cppandroidlint failed (result $best)" }
  if (-not (Test-Path -LiteralPath $rep)) { throw "no lint report was written at $rep" }
  $got = (Get-Content -LiteralPath $rep) -join "`n"
  $want = @(
    '1: The Windows API is not available on Android',
    '2: exports is not supported on Android',
    '4: asm is not supported on Android',
    '8: Message maps are not available on Android',
    '9: Message maps are not available on Android',
    '10: Templates are not supported on Android yet',
    '11: A pointer cannot be turned into an integer on Android'
  ) -join "`n"
  if ($got.Trim() -ne $want.Trim()) {
    Write-Host '--- report ---'; Write-Host $got
    throw "the lint report did not match the expected findings"
  }
  Write-Host 'CppLint gate: OK' -ForegroundColor Green
}
finally {
  Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
}
