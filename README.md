# Oh My Switcher

A KWin window switcher (Alt+Tab layout) for KDE Plasma 6: a compact
vertical list where windows keep their place.

- Windows in a stable order: pinned apps first, then the others by name.
- First row: the previous window, selected on opening. A single Alt+Tab
  still goes back to it.
- One key per row: press it to jump to that window.

Prototype: settings (pinned apps, keys, colors) are properties at the top of
the QML files.

## Install (development)

Link the package into KWin's layouts:

```bash
mkdir -p ~/.local/share/kwin/tabbox
ln -s "$PWD/package" ~/.local/share/kwin/tabbox/oh-my-switcher
```

Then pick "Oh My Switcher" in System Settings > Window Management > Task
Switcher. To try it next to the current switcher, pick it in the Alternative
tab and give it a shortcut of its own.

KWin caches the layout until logout: `main.qml` reloads the rest on each
closing, so an edit shows from the second opening on. An edit to `main.qml`
itself needs a logout.

Logs:

```bash
journalctl --user -f | grep oh-my-switcher
```

## Preview

The look, with fake windows, outside KWin. On Ubuntu:

```bash
sudo apt install qml-qt6
/usr/lib/qt6/bin/qml preview.qml
```

Tab/Down and Shift+Tab/Up move, a letter or a click selects its row, Escape
quits. Only `SwitcherView.qml` is used here: test the rest in KWin.

## Format and lint

On commit, [lefthook](https://lefthook.dev) runs `qmlformat` then `qmllint` on
the staged QML files. Enable it once per clone:

```bash
sudo apt install qt6-declarative-dev-tools
lefthook install
```

On all the files:

```bash
lefthook run pre-commit --all-files
```

## Later

- Reload only during development. `main.qml` reloads `Switcher.qml` and
  `SwitcherView.qml` under a new URL on each closing: KWin's QML engine keeps
  a compiled copy per URL until logout. Once the look is settled, put the
  reload behind a switch, and load the files by type name when it is off.
