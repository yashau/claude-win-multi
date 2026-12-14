# Hands a Claude sign-in link (claude://...) to profile N.
#   .\paste-signin.ps1 -Number 3
param([Parameter(Mandatory)][int]$Number)
. "$PSScriptRoot\lib.ps1"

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

$argList = @()
if (Get-ProfileArgs $Number) { $argList += Get-ProfileArgs $Number }
$argList += '--', "`"$url`""
Write-Host "Sending to profile ${Number}: $($url.Substring(0, [Math]::Min(45, $url.Length)))..."
Start-Process $Alias -ArgumentList $argList `
    -RedirectStandardError "$env:TEMP\claude-profile-$Number-err.log" -RedirectStandardOutput "$env:TEMP\claude-profile-$Number-out.log"
Write-Host "Sent. If the window doesn't update, quit the other Claude windows and reopen this profile."
Read-Host "Press Enter to close"
