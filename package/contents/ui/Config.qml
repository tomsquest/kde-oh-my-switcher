// The user's settings, from ~/.config/oh-my-switcherrc: see README.md.
import QtQuick
import QtCore
import "logic.js" as Logic

QtObject {
    id: config

    property alias location: store.location

    // Apps shown first, in this order: desktop file id or window class,
    // case ignored. The other apps follow, sorted by name.
    // A list, or a string when there is a single app
    readonly property var pinnedApps: [].concat(read("pinnedApps", [])).map(app => app.trim()).filter(app => app)
    // One letter per row, from the second one (the first is the previous
    // window). By default the right hand, home row first: the same keys on
    // QWERTY, AZERTY and QWERTZ.
    readonly property string keys: letters("keys", "JKLHUIOPN")
    // Where the list is centered, as a fraction of the screen width
    readonly property real horizontalPosition: number("horizontalPosition", 0.5, 0, 1)
    readonly property real zoom: number("zoom", 1, 0.5, 4)

    // Counts the loads: the properties above depend on it, through read()
    property int loads: 0

    // No property declared in Settings: it would write them to the file
    readonly property Settings store: Settings {
        id: store
        location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/oh-my-switcherrc"
    }

    // Read the file again, so that an edit applies without logging out
    function load() {
        store.sync();
        loads++;
    }

    function read(key, fallback) {
        return loads >= 0 ? store.value(key, fallback) : fallback;
    }

    function number(key, fallback, min, max) {
        const text = String(read(key, fallback)).trim();
        // Not parseFloat, which takes "1,5" for 1 and "2/3" for 2
        const value = text === "" ? NaN : Number(text);
        if (isNaN(value)) {
            warn(key + " is not a number: " + text);
            return fallback;
        }
        return Logic.clamp(value, min, max);
    }

    // Each letter once: the second row with it could not be reached
    function letters(key, fallback) {
        const text = String(read(key, fallback)).toUpperCase().replace(/[\s,]/g, "");
        const result = Array.from(new Set(text.replace(/[^A-Z]/g, ""))).join("");
        if (result !== text) {
            warn(key + " takes letters from A to Z, each one once: " + text);
        }
        return result;
    }

    function warn(message) {
        console.warn("[oh-my-switcher] oh-my-switcherrc: " + message);
    }

    // The icon set for one of these app ids, as is or in lowercase, or ""
    function iconFor(ids) {
        for (const id of ids) {
            const icon = store.value("Icons/" + id, "") || store.value("Icons/" + id.toLowerCase(), "");
            if (icon) {
                return icon;
            }
        }
        return "";
    }
}
