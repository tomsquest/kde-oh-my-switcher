#!/bin/sh
# The screenshot of the README: the switcher alone, on a transparent background.
# In a KWin of its own, its windows hidden: nothing here touches the session.
#   dev/screenshot.sh [output.png]
# Needs: sudo apt install gcc libwayland-dev imagemagick
set -eu

dev=$(realpath "$(dirname "$0")")
package="$dev/../package"
out=$(realpath -m "${1:-$dev/../screenshots/oh-my-switcher.png}")
user_data="${XDG_DATA_HOME:-$HOME/.local/share}"

dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
trap 'exit 1' HUP INT TERM

# Holds Ctrl+Tab: without a held modifier, KWin switches without showing it
wayland-scanner client-header "$dev/fake-input.xml" "$dir/fake-input.h"
wayland-scanner private-code "$dev/fake-input.xml" "$dir/fake-input.c"
# shellcheck disable=SC2046
gcc -O2 -I"$dir" -o "$dir/fakekey" "$dev/fakekey.c" "$dir/fake-input.c" \
    $(pkg-config --cflags --libs wayland-client)

export XDG_CONFIG_HOME="$dir/config" XDG_DATA_HOME="$dir/data" XDG_CACHE_HOME="$dir/cache"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME/kwin/tabbox"
ln -s "$package" "$XDG_DATA_HOME/kwin/tabbox/oh-my-switcher"
ln -s "$user_data/icons" "$XDG_DATA_HOME/icons"
# The colors and fonts of the session, but a configuration of the README
[ ! -f "$HOME/.config/kdeglobals" ] || cp "$HOME/.config/kdeglobals" "$XDG_CONFIG_HOME/"
cat > "$XDG_CONFIG_HOME/oh-my-switcherrc" <<EOT
[General]
pinnedApps=com.mitchellh.ghostty:t, org.kde.dolphin:d, org.kde.kate, org.kde.kcalc:c
zoom=1.25
EOT
cat > "$XDG_CONFIG_HOME/kwinrc" <<EOT
[TabBox]
LayoutName=oh-my-switcher
HighlightWindows=false
EOT
cat > "$XDG_CONFIG_HOME/kglobalshortcutsrc" <<EOT
[kwin]
Walk Through Windows=Ctrl+Tab,none,Walk Through Windows
EOT

# Hides the windows, without minimizing them: only the switcher is left on a
# transparent screen
echo 'for (const w of workspace.windowList()) { if (w.normalWindow) w.opacity = 0; }' > "$dir/hide.js"

cat > "$dir/apps.sh" <<EOT
#!/bin/sh
unset DISPLAY SESSION_MANAGER
export KDE_DEBUG=1
prlimit --pid \$\$ --core=1:1
cd ~
# One after the other: the order of use
for app in "systemsettings kcm_kwintabbox" okular kate ghostty "dolphin ." konsole "dolphin /usr"; do
    \$app &
    sleep 2
done
sleep 2
id=\$(qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript "$dir/hide.js" hide)
qdbus6 org.kde.KWin /Scripting/Script\$id org.kde.kwin.Script.run
sleep 1
"$dir/fakekey" 5000 &
sleep 2
spectacle --background --nonotify --fullscreen --output "$dir/screen.png"
wait \$!
EOT
chmod +x "$dir/apps.sh"

cat > "$dir/bus.conf" <<EOT
<busconfig>
  <type>session</type>
  <listen>unix:dir=$dir</listen>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
    <allow own="*"/>
  </policy>
</busconfig>
EOT

# Its fake input is for trusted apps only: this KWin trusts all of them
KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 dbus-run-session --config-file="$dir/bus.conf" -- \
    kwin_wayland --width 1280 --height 800 --no-lockscreen \
    --socket "oh-my-switcher-shot-$$" --exit-with-session "$dir/apps.sh" 2>"$dir/kwin.log" || true

[ -f "$dir/screen.png" ] || { tail -20 "$dir/kwin.log" >&2; echo "No screenshot" >&2; exit 1; }
mkdir -p "$(dirname "$out")"
magick "$dir/screen.png" -trim +repage "$out"
echo "$out"
