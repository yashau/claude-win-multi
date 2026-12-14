# Points the "Claude (Second)" desktop shortcut at launch-second.ps1 and gives it the
# same AppUserModelID as the second profile's windows, so pinning it groups correctly.
param([string]$AppId = 'Claude.SecondProfile', [string]$Name = 'Claude (Second)')

$desk = [Environment]::GetFolderPath('Desktop')
$lnk  = "$desk\$Name.lnk"
$pkg  = Get-AppxPackage Claude | Select-Object -First 1
$ws   = New-Object -ComObject WScript.Shell
$s    = $ws.CreateShortcut($lnk)
$s.TargetPath   = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$s.Arguments    = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSScriptRoot\launch-second.ps1`""
$s.IconLocation = "$($pkg.InstallLocation)\app\Claude.exe,0"
$s.WindowStyle  = 7   # minimized, so the PowerShell window barely flashes
$s.Description  = 'Claude - second profile'
$s.Save()

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class LnkId {
    [StructLayout(LayoutKind.Sequential, Pack = 4)] public struct PROPERTYKEY { public Guid fmtid; public uint pid; }
    [StructLayout(LayoutKind.Explicit)] public struct PROPVARIANT { [FieldOffset(0)] public ushort vt; [FieldOffset(8)] public IntPtr p; }
    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IPropertyStore { int GetCount(out uint c); int GetAt(uint i, out PROPERTYKEY k);
        int GetValue(ref PROPERTYKEY k, out PROPVARIANT v); int SetValue(ref PROPERTYKEY k, ref PROPVARIANT v); int Commit(); }
    [ComImport, Guid("0000010b-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IPersistFile { void GetClassID(out Guid g); [PreserveSig] int IsDirty();
        void Load([MarshalAs(UnmanagedType.LPWStr)] string f, uint m); void Save([MarshalAs(UnmanagedType.LPWStr)] string f, bool r);
        void SaveCompleted([MarshalAs(UnmanagedType.LPWStr)] string f); void GetCurFile([MarshalAs(UnmanagedType.LPWStr)] out string f); }
    public static void Set(string path, string appId) {
        var link = Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("00021401-0000-0000-C000-000000000046")));
        ((IPersistFile)link).Load(path, 2);
        var ps = (IPropertyStore)link;
        var k = new PROPERTYKEY { fmtid = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3"), pid = 5 };
        var v = new PROPVARIANT { vt = 31, p = Marshal.StringToCoTaskMemUni(appId) };
        ps.SetValue(ref k, ref v); ps.Commit();
        Marshal.FreeCoTaskMem(v.p);
        ((IPersistFile)link).Save(path, true);
    }
}
'@
[LnkId]::Set($lnk, $AppId)
Write-Host "Updated $lnk"
