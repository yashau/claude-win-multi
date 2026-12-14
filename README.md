# Claude Desktop: second profile on Windows

Runs a second, separately signed-in Claude Desktop (Microsoft Store / MSIX install)
by launching it with Electron's `--user-data-dir` flag, pointed at
`%USERPROFILE%\.claude-instances\second`. The main install is left untouched.

Based on https://philippstracker.com/multiple-claude-instances/ (macOS), adapted for Windows.

## Setup

```powershell
powershell -ExecutionPolicy Bypass -File .\setup-shortcuts.ps1
```

This creates three desktop shortcuts: **Claude (Main)**, **Claude (Second)** and
**Claude (Second) - Paste sign-in link**.

## Separate taskbar button

Both profiles come from the same Store package, so Windows groups them under one
taskbar button. The **Claude (Second)** shortcut runs `launch-second.ps1`, which starts
the profile and then gives its windows their own taskbar ID (`Claude.SecondProfile`)
while it runs. A small hidden PowerShell stays running in the background to do this.

To pin it: open Claude (Second) from the desktop shortcut, then right-click its taskbar
button → **Pin to taskbar**. Pin the main one from the Start menu as usual.
`make-taskbar-shortcut.ps1` rebuilds just the Claude (Second) shortcut.

## Numbered icons

`make-icons.ps1` draws a numbered badge (1, 2, 3, …) onto the installed Claude logo and
writes `icons\claude-N.ico`; `make-taskbar-shortcut.ps1` then uses 1 for Main and 2 for
Second. To show the "1" on the taskbar, unpin the Store Claude and pin the
**Claude (Main)** shortcut instead (right-click → Show more options → Pin to taskbar).

## Signing in to the second profile

Windows always sends `claude://` sign-in links to the main profile. To get around that:

1. Open **Claude (Second)** and start signing in. The browser opens.
2. Before finishing, press F12 → **Network**, tick **Preserve log**, filter on `claude://`.
3. When the browser asks to open Claude, click **Cancel**.
4. Right-click the `claude://` row → **Copy → Copy URL**.
5. Run **Claude (Second) - Paste sign-in link** (it reads the clipboard, or asks you to paste).
6. If the window doesn't update, quit the main Claude, then close and reopen **Claude (Second)**.

## Notes

- The new profile's first launch is slower and sets up its own environment (~1–2 GB).
- The Claude Code CLI settings in `~/.claude` are still shared between profiles.
