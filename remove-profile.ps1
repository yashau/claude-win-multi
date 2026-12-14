# Removes profile N's desktop shortcut and icon. Its data folder is kept unless you add
# -DeleteData (this signs it out and deletes its chats, settings and cache; it asks first).
#   .\remove-profile.ps1 -Number 3
param([Parameter(Mandatory)][int]$Number, [switch]$DeleteData)
. "$PSScriptRoot\lib.ps1"
if ($Number -le 1) { Write-Host "Profile 1 is the normal Claude install; not removing it."; exit 1 }

if (@(Get-ProfilePids $Number).Count) { Write-Host "Profile $Number is running. Quit it first."; exit 1 }

Remove-Item "$Desk\$(Get-ProfileName $Number).lnk", "$PSScriptRoot\icons\claude-$Number.ico" -ErrorAction SilentlyContinue
Write-Host "Removed the shortcut and icon for profile $Number. Unpin it from the taskbar yourself if it's pinned."

$dir = Get-ProfileDir $Number
if ($DeleteData -and (Test-Path $dir)) {
    $answer = Read-Host "Permanently delete $dir ? Type YES to confirm"
    if ($answer -ceq 'YES') { Remove-Item $dir -Recurse -Force; Write-Host "Deleted $dir" }
    else { Write-Host "Kept $dir" }
} elseif (Test-Path $dir) {
    Write-Host "Its data is still in $dir"
}
