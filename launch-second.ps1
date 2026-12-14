# Launches the SECOND Claude profile and gives its windows their own taskbar
# identity (AppUserModelID), so it gets a separate taskbar button that can be pinned.
param([string]$DataDir = "$env:USERPROFILE\.claude-instances\second",
      [string]$AppId   = 'Claude.SecondProfile',
      [string]$Name    = 'Claude (Second)')

$alias = "$env:LOCALAPPDATA\Microsoft\WindowsApps\claude-desktop.exe"
$pkg   = Get-AppxPackage Claude | Select-Object -First 1
$icon  = if (Test-Path "$PSScriptRoot\icons\claude-2.ico") { "$PSScriptRoot\icons\claude-2.ico,0" } elseif ($pkg) { "$($pkg.InstallLocation)\app\Claude.exe,0" } else { "$alias,0" }
$relaunch = "`"$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe`" -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSCommandPath`""

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class WinTag {
    [StructLayout(LayoutKind.Sequential, Pack = 4)]
    public struct PROPERTYKEY { public Guid fmtid; public uint pid; }
    [StructLayout(LayoutKind.Explicit)]
    public struct PROPVARIANT { [FieldOffset(0)] public ushort vt; [FieldOffset(8)] public IntPtr p; }
    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IPropertyStore {
        int GetCount(out uint c); int GetAt(uint i, out PROPERTYKEY k);
        int GetValue(ref PROPERTYKEY k, out PROPVARIANT v); int SetValue(ref PROPERTYKEY k, ref PROPVARIANT v); int Commit();
    }
    [DllImport("shell32.dll")] static extern int SHGetPropertyStoreForWindow(IntPtr h, ref Guid riid, out IPropertyStore ps);
    delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint cmd);
    static readonly Guid FMT = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3");
    static readonly HashSet<IntPtr> done = new HashSet<IntPtr>();

    static void Set(IPropertyStore ps, uint pid, string val) {
        var k = new PROPERTYKEY { fmtid = FMT, pid = pid };
        var v = new PROPVARIANT { vt = 31, p = Marshal.StringToCoTaskMemUni(val) };
        ps.SetValue(ref k, ref v);
        Marshal.FreeCoTaskMem(v.p);
    }
    public static int Tag(uint[] pids, string appId, string relaunch, string name, string icon) {
        var set = new HashSet<uint>(pids); int n = 0;
        EnumWindows((h, l) => {
            uint pid; GetWindowThreadProcessId(h, out pid);
            if (!set.Contains(pid) || !IsWindowVisible(h) || GetWindow(h, 4) != IntPtr.Zero || done.Contains(h)) return true;
            Guid iid = typeof(IPropertyStore).GUID; IPropertyStore ps;
            if (SHGetPropertyStoreForWindow(h, ref iid, out ps) == 0) {
                Set(ps, 2, relaunch); Set(ps, 4, name); Set(ps, 3, icon); Set(ps, 5, appId);
                Marshal.ReleaseComObject(ps); done.Add(h); n++;
            }
            return true;
        }, IntPtr.Zero);
        return n;
    }
}
'@

function Get-ProfilePids {
    $needle = [regex]::Escape($DataDir)
    Get-CimInstance Win32_Process -Filter "Name='Claude.exe'" |
        Where-Object { $_.CommandLine -match $needle -and $_.CommandLine -notmatch '--type=' } |
        ForEach-Object { [uint32]$_.ProcessId }
}

# Only one watcher per profile
$mutex = New-Object System.Threading.Mutex($false, "Local\ClaudeTaskbarTag_$AppId")
$owner = $mutex.WaitOne(0)

Start-Process $alias -ArgumentList "--user-data-dir=`"$DataDir`"" -WindowStyle Normal `
    -RedirectStandardError "$env:TEMP\claude-second-err.log" -RedirectStandardOutput "$env:TEMP\claude-second-out.log"
if (-not $owner) { exit }   # a watcher is already tagging this profile's windows

# Tag windows as they appear, for as long as this profile runs
$deadline = (Get-Date).AddSeconds(60)
while ($true) {
    $pids = @(Get-ProfilePids)
    if ($pids.Count -gt 0) {
        $deadline = $null
        [void][WinTag]::Tag($pids, $AppId, $relaunch, $Name, $icon)
    } elseif ($deadline -eq $null -or (Get-Date) -gt $deadline) { break }
    Start-Sleep -Seconds 2
}
$mutex.ReleaseMutex()
