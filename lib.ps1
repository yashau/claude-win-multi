# Shared helpers for the Claude profile scripts. Dot-source this file: . "$PSScriptRoot\lib.ps1"
#
# Profiles are numbered. Profile 1 is the normal Claude install (its default data folder).
# Profile N >= 2 keeps its data in %USERPROFILE%\.claude-instances\claude-N.

$script:Base  = "$env:USERPROFILE\.claude-instances"
$script:Alias = "$env:LOCALAPPDATA\Microsoft\WindowsApps\claude-desktop.exe"
$script:Pkg   = Get-AppxPackage Claude | Select-Object -First 1
$script:PS    = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$script:Desk  = [Environment]::GetFolderPath('Desktop')

function Get-ProfileDir([int]$Number) {
    if ($Number -le 1) { return $null }
    # Older setups kept profile 2 in a folder called "second"
    if ($Number -eq 2 -and (Test-Path "$Base\second") -and -not (Test-Path "$Base\claude-2")) { return "$Base\second" }
    "$Base\claude-$Number"
}
function Get-ProfileName([int]$Number)  { "Claude $Number" }
function Get-ProfileAppId([int]$Number) {
    if ($Number -le 1) { return "$($Pkg.PackageFamilyName)!Claude" }
    if ((Get-ProfileDir $Number) -eq "$Base\second") { return 'Claude.SecondProfile' }  # keeps older pins working
    "Claude.Profile$Number"
}
function Get-ProfileIcon([int]$Number) {
    $ico = "$PSScriptRoot\icons\claude-$Number.ico"
    if (Test-Path $ico) { "$ico,0" } else { "$($Pkg.InstallLocation)\app\Claude.exe,0" }
}
function Get-ProfileArgs([int]$Number) {
    $dir = Get-ProfileDir $Number
    if ($dir) { "--user-data-dir=`"$dir`"" } else { '' }
}
function Get-LaunchCommand([int]$Number) {
    "`"$PS`" -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSScriptRoot\launch-profile.ps1`" -Number $Number"
}
# Main process IDs (the ones that own the windows) of a running profile
function Get-ProfilePids([int]$Number) {
    $dir = Get-ProfileDir $Number
    Get-CimInstance Win32_Process -Filter "Name='Claude.exe'" | Where-Object {
        $_.CommandLine -notmatch '--type=' -and
        $(if ($dir) { $_.CommandLine -match [regex]::Escape($dir) } else { $_.CommandLine -notmatch '--user-data-dir' })
    } | ForEach-Object { [uint32]$_.ProcessId }
}

if (-not ('ClaudeShell' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class ClaudeShell {
    [StructLayout(LayoutKind.Sequential, Pack = 4)] public struct PROPERTYKEY { public Guid fmtid; public uint pid; }
    [StructLayout(LayoutKind.Explicit)] public struct PROPVARIANT { [FieldOffset(0)] public ushort vt; [FieldOffset(8)] public IntPtr p; }
    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IPropertyStore { int GetCount(out uint c); int GetAt(uint i, out PROPERTYKEY k);
        int GetValue(ref PROPERTYKEY k, out PROPVARIANT v); int SetValue(ref PROPERTYKEY k, ref PROPVARIANT v); int Commit(); }
    [ComImport, Guid("0000010b-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IPersistFile { void GetClassID(out Guid g); [PreserveSig] int IsDirty();
        void Load([MarshalAs(UnmanagedType.LPWStr)] string f, uint m); void Save([MarshalAs(UnmanagedType.LPWStr)] string f, bool r);
        void SaveCompleted([MarshalAs(UnmanagedType.LPWStr)] string f); void GetCurFile([MarshalAs(UnmanagedType.LPWStr)] out string f); }
    [DllImport("shell32.dll")] static extern int SHGetPropertyStoreForWindow(IntPtr h, ref Guid riid, out IPropertyStore ps);
    delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint cmd);
    static readonly Guid FMT = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3");  // PKEY_AppUserModel_*
    static readonly HashSet<IntPtr> done = new HashSet<IntPtr>();

    static void Set(IPropertyStore ps, uint pid, string val) {
        var k = new PROPERTYKEY { fmtid = FMT, pid = pid };
        var v = new PROPVARIANT { vt = 31, p = Marshal.StringToCoTaskMemUni(val) };
        ps.SetValue(ref k, ref v); Marshal.FreeCoTaskMem(v.p);
    }
    // Give a process's top-level windows their own taskbar identity
    public static int TagWindows(uint[] pids, string appId, string relaunch, string name, string icon) {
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
    // Set a .lnk file's taskbar identity
    public static void SetShortcutAppId(string path, string appId) {
        var link = Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("00021401-0000-0000-C000-000000000046")));
        ((IPersistFile)link).Load(path, 2);
        var ps = (IPropertyStore)link;
        var k = new PROPERTYKEY { fmtid = FMT, pid = 5 };
        var v = new PROPVARIANT { vt = 31, p = Marshal.StringToCoTaskMemUni(appId) };
        ps.SetValue(ref k, ref v); ps.Commit(); Marshal.FreeCoTaskMem(v.p);
        ((IPersistFile)link).Save(path, true);
    }
}
'@
}
