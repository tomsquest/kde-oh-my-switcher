# Oh My Switcher

A KWin window switcher (Alt+Tab layout) for KDE Plasma 6: a compact
vertical list where windows keep their place.

- Windows in a stable order: pinned apps first, then the others by name. The
  windows of an app go from the oldest to the newest.
- First row: the previous window, selected on opening. A single Alt+Tab
  still goes back to it.
- One key per row: press it to jump to that window, or give an app its own
  letter.

## Install

Link the package into KWin's layouts:

```bash
mkdir -p ~/.local/share/kwin/tabbox
ln -s "$PWD/package" ~/.local/share/kwin/tabbox/oh-my-switcher
```

Then pick "Oh My Switcher" in System Settings > Window Management > Task
Switcher. To try it next to the current switcher, pick it in the Alternative
tab and give it a shortcut of its own.

KWin keeps the code in memory: log out to apply a new version.

## Configure

It works without any configuration. To change something, create
`~/.config/oh-my-switcherrc`, with only the lines you need. An edit applies the
next time the switcher opens.

```ini
[General]
; Apps shown first, in this order. Default: none
; With app:letter, the letter always leads to this app, and launches it when it
; has no window
pinnedApps=firefox:f, com.mitchellh.ghostty:t, org.kde.dolphin
; The letters of the other rows, from top to bottom. Default: the right hand,
; home row first. For Colemak: neiohluymkj
keys=jklhuiopn
; Center of the list, from 0 (left) to 1 (right) of the screen
horizontalPosition=0.5
; Size of the list, from 0.5 to 4. The rows get smaller when they do not all fit
zoom=1

[Icons]
; app=icon name, the app as KWin spells it or in lowercase
firefox-dev=firefox-devedition
; GitHub Copilot
github=github

[Launch]
; app=desktop file name, when it is not the name of the app. With or without
; .desktop
github=GitHub Copilot
```

An app with its own letter stays in the list while closed, dimmed: its letter or
a click launches it, and moving through the list skips it.

When an app with its own letter has several windows, the oldest one gets it, and
the others get one of `keys`. Its letter stays reserved while the app is closed:
put enough other letters in `keys`, or the last rows have none. Do not use the letter of the shortcut that opens
the switcher: it selects the next row.

An app is its desktop file name or its window class. To find them, run this and
click the window (`desktopFile` and `resourceClass`):

```bash
qdbus6 org.kde.KWin /KWin org.kde.KWin.queryWindowInfo
```

### A yellow W instead of the icon

That is KWin's default icon: it found no desktop file named after the app. Set
its icon under `[Icons]`.

## Develop

Try the switcher in a KWin of its own, in a window, where Ctrl+Tab opens it.
Each run loads the current code, with your configuration, without logging out:

```bash
dev/kwin.sh
dev/kwin.sh konsole "kcalc" "dolphin /tmp"   # with these apps
```

Only Wayland apps work there.

Or only its look, with fake windows (on Ubuntu, needs `qml-qt6`). Tab/Down and
Shift+Tab/Up move, a letter or a click selects its row, Escape quits:

```bash
/usr/lib/qt6/bin/qml dev/preview.qml
```

Logs of the installed switcher:

```bash
journalctl --user -f | grep oh-my-switcher
```

### Format, lint and test

On commit, [lefthook](https://lefthook.dev) runs `qmlformat`, `qmllint` and the
tests of `tests/`. Enable it once per clone:

```bash
sudo apt install qt6-declarative-dev-tools
lefthook install
```

On all the files:

```bash
lefthook run pre-commit --all-files
```
