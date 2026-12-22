# Oh My Switcher

A KWin window switcher (Alt+Tab layout) for KDE Plasma 6: a compact vertical list where windows keep their place.

- **Windows in a stable order**: pinned apps first, then the others by name, or the other way around. The windows of an app go from the oldest to the newest.
- **First row**: the previous window, selected on opening. A single Alt+Tab still goes back to it.
- **One key per row**: press it to jump to that window, or give an app its own letter.

## Screenshots

![Oh My Switcher: the previous window first, then the pinned apps with their letter, then the other windows](screenshots/oh-my-switcher.png)

## Install

From the [KDE Store](https://store.kde.org/p/2384693/): in System Settings >
Window Management > Task Switcher, click "Get New Task Switchers…" and search
for "Oh My Switcher".

Or from this repository, to follow its latest version: link the package into
KWin's layouts.

```bash
mkdir -p ~/.local/share/kwin/tabbox
ln -s "$PWD/package" ~/.local/share/kwin/tabbox/oh-my-switcher
```

Then pick "Oh My Switcher" in System Settings > Window Management > Task
Switcher. To try it next to the current switcher, pick it in the Alternative
tab and give it a shortcut of its own.

KWin keeps the code in memory: log out to apply a new version.

## Configure

It works without any configuration. 
To change something, create `~/.config/oh-my-switcherrc`, with only the lines you need. 
An edit applies the next time the switcher opens.

```ini
[General]
; Apps shown first, in this order. 
; Default: none
; With app:letter, the letter always leads to this app, and launches it when it has no window
pinnedApps=firefox:f, com.mitchellh.ghostty:t, org.kde.dolphin
; true: the pinned apps come after the other windows, instead of before
pinnedLast=false
; The letters of the other rows, from top to bottom. 
; Default: the right hand, home row first. 
; For Colemak: neiohluymkj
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

### Tips

1. Finding the name of an app.

**Solution**: run `qdbus6 org.kde.KWin /KWin org.kde.KWin.queryWindowInfo`

2. The icon of an app is a yellow W

That is KWin's default icon: it found no desktop file named after the app.

**Solution**: set its icon under `[Icons]`.

## Develop

### Setup

Once per machine and per clone:

```bash
# qml: the preview. Dev tools: format, lint and test. The others: the screenshot
sudo apt install qml-qt6 qt6-declarative-dev-tools gcc libwayland-dev imagemagick
# The checks on commit, with lefthook (https://lefthook.dev)
lefthook install
```

### Run

Try the switcher in a KWin of its own, in a window, where Ctrl+Tab opens it.

```bash
dev/kwin.sh
dev/kwin.sh konsole "kcalc" "dolphin /tmp"   # with these apps
```

Or only its look, with fake windows: Tab/Up/Down or a letter move, Escape quits.

```bash
/usr/lib/qt6/bin/qml dev/preview.qml
```

Redo the screenshot of this README, in a KWin of its own too:

```bash
dev/screenshot.sh   # writes screenshots/oh-my-switcher.png
```

Logs of the installed switcher:

```bash
journalctl --user -f | grep oh-my-switcher
```

### Format, lint and test

On commit, lefthook runs `qmlformat`, `qmllint` and the tests of `tests/`. On all the files:

```bash
lefthook run pre-commit --all-files
```

### Release

On the [KDE Store](https://store.kde.org), where System Settings finds it with "Get New…":

1. Raise `Version` in `package/metadata.json`, commit, then run `dev/release.sh`:
   it writes `dist/oh-my-switcher-<version>.tar.gz`.
2. Log in to the store (an opendesktop.org account, or with GitHub), then go to
   https://store.kde.org/product/add: logged out, the store shows no upload button.
3. Category: "KWin Switching Layouts" (Plasma 6). Upload the archive, and
   `screenshots/oh-my-switcher.png` as the picture.
4. For a new version: upload the new archive to the same product,
   https://store.kde.org/p/2384693/.
