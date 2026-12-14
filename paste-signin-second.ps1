# Hands a Claude sign-in link (claude://...) to the SECOND profile.
$alias   = "$env:LOCALAPPDATA\Microsoft\WindowsApps\claude-desktop.exe"
$dataDir = "$env:USERPROFILE\.claude-instances\second"

$url = Get-Clipboard -Raw
if ($url) { $url = $url.Trim().Trim("'").Trim('"') }
if (-not $url -or $url -notmatch '^claude://') {
    Write-Host "Paste the claude:// sign-in link here (right-click to paste), then press Enter:"
    $url = (Read-Host).Trim().Trim("'").Trim('"')
}
if ($url -notmatch '^claude://') {
    Write-Host "That isn't a claude:// link. Nothing was sent."
    Read-Host "Press Enter to close"; exit 1
}

Write-Host "Sending to the second profile: $($url.Substring(0, [Math]::Min(45, $url.Length)))..."
Start-Process $alias -ArgumentList "--user-data-dir=`"$dataDir`"", '--', "`"$url`"" `
    -RedirectStandardError "$env:TEMP\claude-second-err.log" -RedirectStandardOutput "$env:TEMP\claude-second-out.log"
Write-Host "Sent. Check the second Claude window."
Read-Host "Press Enter to close"
