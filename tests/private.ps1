# Runs one UI test group in a window station of its own. That has its own clipboard, so testing cut,
# copy and paste leaves the clipboard of the person at the PC alone.
param([Parameter(Mandatory)][string]$Exe, [Parameter(Mandatory)][string]$Only)
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System; using System.ComponentModel; using System.Runtime.InteropServices; using System.Text;
public static class Station {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct SI { public int cb; public string r1, desktop, title; public int x, y, w, h, cx, cy, fill, flags; public short show, r2; public IntPtr r3, i, o, e; }
  [StructLayout(LayoutKind.Sequential)] struct PI { public IntPtr process, thread; public int pid, tid; }
  [DllImport("user32", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateWindowStationW(string n, int f, int access, IntPtr sa);
  [DllImport("user32", SetLastError = true)] static extern bool SetProcessWindowStation(IntPtr s);
  [DllImport("user32")] static extern IntPtr GetProcessWindowStation();
  [DllImport("user32", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool GetUserObjectInformationW(IntPtr h, int i, StringBuilder s, int n, out int need);
  [DllImport("user32", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateDesktopW(string n, IntPtr d, IntPtr m, int f, int access, IntPtr sa);
  [DllImport("kernel32", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool CreateProcessW(string a, string c, IntPtr p, IntPtr t, bool inherit, int f, IntPtr env, string dir, ref SI si, out PI pi);
  [DllImport("kernel32")] static extern IntPtr GetStdHandle(int n);
  [DllImport("kernel32")] static extern int WaitForSingleObject(IntPtr h, int ms);
  [DllImport("kernel32")] static extern bool GetExitCodeProcess(IntPtr h, out int code);
  [DllImport("kernel32")] static extern bool TerminateProcess(IntPtr h, int code);
  static void Need(bool ok) { if (!ok) throw new Win32Exception(Marshal.GetLastWin32Error()); }
  public static int Run(string command, int ms) {
    IntPtr mine = GetProcessWindowStation();
    // Without administrator rights only Windows may choose the name.
    IntPtr s = CreateWindowStationW(null, 0, 0x37F, IntPtr.Zero); Need(s != IntPtr.Zero); Need(SetProcessWindowStation(s));
    var b = new StringBuilder(128); int n; Need(GetUserObjectInformationW(s, 2, b, 256, out n)); string name = b.ToString();
    IntPtr d; try { d = CreateDesktopW("Default", IntPtr.Zero, IntPtr.Zero, 0, 0x1FF, IntPtr.Zero); Need(d != IntPtr.Zero); } finally { SetProcessWindowStation(mine); }
    var si = new SI(); si.cb = Marshal.SizeOf(si); si.desktop = name + "\\Default"; si.flags = 0x100; si.i = GetStdHandle(-10); si.o = GetStdHandle(-11); si.e = GetStdHandle(-12);
    PI pi; Need(CreateProcessW(null, command, IntPtr.Zero, IntPtr.Zero, true, 0x08000000, IntPtr.Zero, null, ref si, out pi));
    int code; if (WaitForSingleObject(pi.process, ms) != 0) { TerminateProcess(pi.process, 1); Console.WriteLine("TIMED OUT"); return 1; }
    GetExitCodeProcess(pi.process, out code); return code;
  }
}
'@
exit [Station]::Run("powershell.exe -Sta -NoProfile -ExecutionPolicy Bypass -File `"$PSScriptRoot\ui.ps1`" -Exe `"$((Resolve-Path $Exe).Path)`" -Only $Only", 240000)
