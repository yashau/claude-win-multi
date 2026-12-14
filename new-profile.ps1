# Creates (or refreshes) Claude profile N: its data folder, numbered icon and desktop shortcut.
#   .\new-profile.ps1 -Number 3          # make profile 3
#   .\new-profile.ps1 -Number 1,2,3      # (re)build several
#   .\new-profile.ps1 -Number 3 -Launch  # make it and open it
param([Parameter(Mandatory)][string[]]$Number, [switch]$Launch)
. "$PSScriptRoot\lib.ps1"
[int[]]$Number = $Number -split '[,\s]+' | Where-Object { $_ } | ForEach-Object { [int]$_ }

& "$PSScriptRoot\make-icons.ps1" -Numbers $Number | Out-Null
$ws = New-Object -ComObject WScript.Shell

foreach ($n in $Number) {
    $dir = Get-ProfileDir $n
    if ($dir) { New-Item -ItemType Directory -Force $dir | Out-Null }

    $lnk = "$Desk\$(Get-ProfileName $n).lnk"
    $s = $ws.CreateShortcut($lnk)
    if ($n -le 1) {
        # Main profile: start Claude directly
        $s.TargetPath = $Alias; $s.Arguments = ''
    } else {
        # Other profiles: go through the launcher, which also separates the taskbar button
        $s.TargetPath  = $PS
        $s.Arguments   = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSScriptRoot\launch-profile.ps1`" -Number $n"
        $s.WindowStyle = 7
    }
    $s.IconLocation = Get-ProfileIcon $n
    $s.Description  = "Claude - profile $n"
    $s.Save()
    [ClaudeShell]::SetShortcutAppId($lnk, (Get-ProfileAppId $n))

    Write-Host ("Profile {0}: shortcut '{1}'{2}" -f $n, (Split-Path $lnk -Leaf), $(if ($dir) { ", data in $dir" } else { ' (the normal Claude install)' }))
    if ($Launch) { Start-Process $lnk }
}
