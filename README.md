# Claude Desktop: multiple profiles on Windows

Run any number of separately signed-in Claude Desktop instances (Microsoft Store / MSIX
install) side by side. Each profile starts Claude with Electron's `--user-data-dir` flag
pointed at its own folder, gets its own taskbar button, and has a numbered icon.

Based on https://philippstracker.com/multiple-claude-instances/ (macOS), adapted for Windows.

## Profiles

| Profile | Data folder                                  | Desktop shortcut |
|---------|----------------------------------------------|------------------|
| 1       | Claude's normal folder (the install as is)   | `Claude 1`       |
| N ≥ 2   | `%USERPROFILE%\.claude-instances\claude-N`   | `Claude N`       |

(Older setups kept profile 2 in `.claude-instances\second`; that folder is still used if present.)

## Install

Copy the scripts to a folder that will stay put (the shortcuts point at it), for example
`%USERPROFILE%\.claude-instances`, then in PowerShell:

```powershell
cd $env:USERPROFILE\.claude-instances
.\new-profile.ps1 -Number 1,2,3       # shortcuts for profiles 1-3
.\new-profile.ps1 -Number 4 -Launch   # add another one later and open it
```

If scripts are blocked, run once: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.

## Scripts

| Script               | What it does |
|----------------------|--------------|
| `new-profile.ps1`    | Makes profile N's folder, numbered icon and desktop shortcut (safe to re-run) |
| `launch-profile.ps1` | Starts profile N; for N ≥ 2 it keeps a tiny hidden PowerShell running that gives the windows their own taskbar button |
| `paste-signin.ps1`   | Sends a copied `claude://` sign-in link to profile N |
| `remove-profile.ps1` | Removes profile N's shortcut and icon; `-DeleteData` also deletes its folder (asks first) |
| `make-icons.ps1`     | Draws numbered badges on the installed Claude logo → `icons\claude-N.ico` |
| `lib.ps1`            | Shared helpers |
| `launch-second.ps1`  | Old name for `launch-profile.ps1 -Number 2`, kept for existing pins |

## Taskbar

All profiles come from one Store app, so Windows would group them under one button.
The launcher gives profile N's windows the taskbar ID `Claude.ProfileN`, and the shortcut
carries the same ID. To pin: right-click the `Claude N` desktop shortcut →
**Show more options → Pin to taskbar**. Always open extra profiles from their shortcut or
pin; started any other way, their windows join the main Claude button.

## Signing in to a new profile

Windows sends `claude://` sign-in links to profile 1. To sign in profile N:

1. Open `Claude N` and start signing in. The browser opens.
2. Before finishing, press F12 → **Network**, tick **Preserve log**, filter on `claude://`.
3. When the browser asks to open Claude, click **Cancel**.
4. Right-click the `claude://` row → **Copy → Copy URL**.
5. Run `.\paste-signin.ps1 -Number N` (reads the clipboard, or asks you to paste).
6. If the window doesn't update, quit the other Claude windows, then close and reopen `Claude N`.

## Notes

- A new profile's first launch is slower and sets up its own environment (~1–2 GB).
- Claude Code CLI settings in `~/.claude` are shared between profiles.
- The icons are generated locally from the installed app and aren't committed.
