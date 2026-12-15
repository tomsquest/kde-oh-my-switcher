#!/bin/sh
# Try the switcher in a KWin of its own, in a window: Ctrl+Tab opens it.
# Each run loads the current code, without logging out.
#   dev/kwin.sh [command...]   the Wayland apps to open, one per argument
set -eu

package=$(realpath "$(dirname "$0")/../package")
user_config="${XDG_CONFIG_HOME:-$HOME/.config}"
user_data="${XDG_DATA_HOME:-$HOME/.local/share}"
[ $# -gt 0 ] || set -- konsole dolphin kcalc

# Its own settings: nothing here touches the session's
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
trap 'exit 1' HUP INT TERM
export XDG_CONFIG_HOME="$dir/config" XDG_DATA_HOME="$dir/data" XDG_CACHE_HOME="$dir/cache"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME/kwin/tabbox"
ln -s "$package" "$XDG_DATA_HOME/kwin/tabbox/oh-my-switcher"
# Even when missing: it can be created while KWin runs
ln -s "$user_config/oh-my-switcherrc" "$XDG_CONFIG_HOME/oh-my-switcherrc"
# The same colors, fonts and icons
[ ! -f "$user_config/kdeglobals" ] || cp "$user_config/kdeglobals" "$XDG_CONFIG_HOME/"
ln -s "$user_data/icons" "$XDG_DATA_HOME/icons"

cat > "$XDG_CONFIG_HOME/kwinrc" <<EOF
[TabBox]
LayoutName=oh-my-switcher
HighlightWindows=false
EOF
# Not Alt+Tab: the session's KWin would take it
cat > "$XDG_CONFIG_HOME/kglobalshortcutsrc" <<EOF
[kwin]
Walk Through Windows=Ctrl+Tab,none,Walk Through Windows
Walk Through Windows (Reverse)=Ctrl+Shift+Tab,none,Walk Through Windows (Reverse)
EOF

{
    echo "#!/bin/sh"
    # They belong to the session: X11 apps would open there
    echo "unset DISPLAY SESSION_MANAGER"
    # The apps crash when KWin closes before them: no report (KCrash), no core
    # dump (1 byte is the limit that skips systemd-coredump)
    echo "export KDE_DEBUG=1"
    echo "prlimit --pid \$\$ --core=1:1"
    for app in "$@"; do echo "$app &"; done
    echo "wait"
} > "$dir/apps.sh"
chmod +x "$dir/apps.sh"

# A bus that starts no service: they would outlive KWin
cat > "$dir/bus.conf" <<EOF
<busconfig>
  <type>session</type>
  <listen>unix:dir=$dir</listen>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
    <allow own="*"/>
  </policy>
</busconfig>
EOF

dbus-run-session --config-file="$dir/bus.conf" -- kwin_wayland --width 1280 --height 800 --no-lockscreen \
    --socket "oh-my-switcher-$$" --exit-with-session "$dir/apps.sh"
