# Creates the second profile folder and desktop shortcuts:
#   Claude (Main), Claude (Second), Claude (Second) - Paste sign-in link
$alias   = "$env:LOCALAPPDATA\Microsoft\WindowsApps\claude-desktop.exe"
$dataDir = "$env:USERPROFILE\.claude-instances\second"
$desk    = [Environment]::GetFolderPath('Desktop')
$pkg     = Get-AppxPackage Claude | Select-Object -First 1
$icon    = if ($pkg) { "$($pkg.InstallLocation)\app\Claude.exe,0" } else { "$alias,0" }

New-Item -ItemType Directory -Force $dataDir | Out-Null
& "$PSScriptRoot\make-icons.ps1"   # numbered icons in .\icons
$ws = New-Object -ComObject WScript.Shell

function New-Shortcut($name, $target, $arguments) {
    $s = $ws.CreateShortcut("$desk\$name.lnk")
    $s.TargetPath = $target; $s.Arguments = $arguments; $s.IconLocation = $icon; $s.Save()
}

New-Shortcut 'Claude (Main)'   $alias ''
& "$PSScriptRoot\make-taskbar-shortcut.ps1"   # Claude (Second), with its own taskbar button
New-Shortcut 'Claude (Second) - Paste sign-in link' `
    "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" `
    "-NoProfile -ExecutionPolicy Bypass -File `"$PSScriptRoot\paste-signin-second.ps1`""

Write-Host "Done. Profile folder: $dataDir"
