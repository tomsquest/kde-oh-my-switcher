// The user's settings, from ~/.config/oh-my-switcherrc: see README.md.
import QtQuick
import QtCore
import "logic.js" as Logic

QtObject {
    id: config

    property alias location: store.location

    // Apps shown first, in this order: desktop file id or window class,
    // case ignored. The other apps follow, sorted by name, or come before with
    // pinnedLast.
    // [{app, key}], key being the app's own letter, or ""
    readonly property var pinned: parsePinned()
    readonly property bool pinnedLast: flag("pinnedLast", false)
    // The letters of the other rows, in order. By default the right hand, home
    // row first: the same keys on QWERTY, AZERTY and QWERTZ.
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

    function flag(key, fallback) {
        const text = String(read(key, fallback)).trim().toLowerCase();
        if (text !== "true" && text !== "false") {
            warn(key + " is not true or false: " + text);
            return fallback;
        }
        return text === "true";
    }

    // "app" or "app:letter". An app id may contain ":" too: more than two
    // characters after the last one are a part of it, not a mistyped letter.
    function parsePinned() {
        const used = [];
        // A list, or a string when there is a single app
        const items = [].concat(read("pinnedApps", [])).map(text => {
            const [, app, letter] = text.match(/^(.*):\s*(\S{0,2})\s*$/) ?? [null, text, undefined];
            return {
                app: app.trim(),
                letter: letter
            };
        });
        return items.filter(item => item.app).map(item => {
            const {
                app,
                letter
            } = item;
            const key = letter?.toUpperCase() ?? "";
            const valid = /^[A-Z]$/.test(key) && !used.includes(key);
            if (valid) {
                used.push(key);
            } else if (letter !== undefined) {
                warn("pinnedApps takes one letter from A to Z per app, each one once: " + app + ":" + letter);
            }
            return {
                app: app,
                key: valid ? key : ""
            };
        });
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

    // The value set for an app in a section, as is or in lowercase, or ""
    function appValue(section, app) {
        return store.value(section + "/" + app, "") || store.value(section + "/" + app.toLowerCase(), "");
    }

    // The desktop file to launch for a pinned app: set under [Launch] when it is
    // not named after the app
    function desktopIdFor(app) {
        return appValue("Launch", app) || app;
    }

    // The icon set for one of these app ids, or ""
    function iconFor(ids) {
        for (const id of ids) {
            const icon = appValue("Icons", id);
            if (icon) {
                return icon;
            }
        }
        return "";
    }
}
