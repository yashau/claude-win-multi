# Starts Claude profile N. For N >= 2 it stays running in the background and gives the
# profile's windows their own taskbar button, until that profile is closed.
param([Parameter(Mandatory)][int]$Number)
. "$PSScriptRoot\lib.ps1"

$dir = Get-ProfileDir $Number
if ($dir) { New-Item -ItemType Directory -Force $dir | Out-Null }

$argList = Get-ProfileArgs $Number
$log = "$env:TEMP\claude-profile-$Number"
if ($argList) { Start-Process $Alias -ArgumentList $argList -RedirectStandardError "$log-err.log" -RedirectStandardOutput "$log-out.log" }
else          { Start-Process $Alias -RedirectStandardError "$log-err.log" -RedirectStandardOutput "$log-out.log" }

if ($Number -le 1) { exit }   # the main profile already has the Store app's own taskbar button

# One watcher per profile
$appId = Get-ProfileAppId $Number
$mutex = New-Object System.Threading.Mutex($false, "Local\ClaudeTaskbarTag_$appId")
if (-not $mutex.WaitOne(0)) { exit }

$relaunch = Get-LaunchCommand $Number
$name     = Get-ProfileName $Number
$icon     = Get-ProfileIcon $Number
$deadline = (Get-Date).AddSeconds(90)
while ($true) {
    $pids = @(Get-ProfilePids $Number)
    if ($pids.Count -gt 0) {
        $deadline = $null
        [void][ClaudeShell]::TagWindows($pids, $appId, $relaunch, $name, $icon)
    } elseif ($deadline -eq $null -or (Get-Date) -gt $deadline) { break }
    Start-Sleep -Seconds 2
}
$mutex.ReleaseMutex()
