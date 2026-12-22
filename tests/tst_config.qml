import QtQuick
import QtTest
import "../package/contents/ui"

TestCase {
    name: "Config"

    Component {
        id: configComponent

        Config {}
    }

    function load(file) {
        return createTemporaryObject(configComponent, this, {
            location: Qt.resolvedUrl(file)
        });
    }

    function pinned(config) {
        return config.pinned.map(item => item.app + ":" + item.key);
    }

    function test_defaultsWithoutFile() {
        const config = load("missing");
        compare(config.pinned, []);
        compare(config.pinnedLast, false);
        compare(config.keys, "JKLHUIOPN");
        compare(config.horizontalPosition, 0.5);
        compare(config.zoom, 1);
        compare(config.iconFor(["firefox"]), "");
    }

    function test_values() {
        const config = load("config-full.ini");
        compare(pinned(config), ["firefox:F", "com.mitchellh.ghostty:T", "org.kde.dolphin:"]);
        compare(config.pinnedLast, true);
        compare(config.keys, "NEIO");
        compare(config.horizontalPosition, 0.67);
        compare(config.zoom, 1.25);
        compare(config.iconFor(["unknown", "firefox-dev"]), "firefox-devedition");
    }

    // The properties follow the file on load()
    function test_load() {
        const config = load("config-full.ini");
        config.location = Qt.resolvedUrl("config-odd.ini");
        config.load();
        compare(config.keys, "NEI");
        compare(config.zoom, 1);
    }

    // They all warn, rather than apply half of the value
    function test_invalidValues() {
        ignoreWarning(/zoom is not a number: 1,5/);
        ignoreWarning(/horizontalPosition is not a number: 2\/3/);
        ignoreWarning(/pinnedLast is not true or false: yes/);
        ignoreWarning(/keys takes letters/);
        ignoreWarning(/pinnedApps takes one letter.*b:a$/);
        ignoreWarning(/pinnedApps takes one letter.*c:12$/);
        const config = load("config-invalid.ini");
        compare(config.zoom, 1);
        compare(config.horizontalPosition, 0.5);
        compare(config.pinnedLast, false);
        compare(config.keys, "NE");
        compare(pinned(config), ["a:A", "b:", "c:", "d:B", "my:app:", "my:app:X"]);
    }

    function test_desktopId() {
        const config = load("config-full.ini");
        compare(config.desktopIdFor("github"), "GitHub Copilot");
        compare(config.desktopIdFor("GitHub"), "GitHub Copilot");
        compare(config.desktopIdFor("firefox"), "firefox");
    }

    function test_iconCase() {
        const config = load("config-full.ini");
        compare(config.iconFor(["com.anthropic.Claude"]), "claude");
    }

    function test_oneAppAndInvalidNumbers() {
        const config = load("config-odd.ini");
        compare(pinned(config), ["firefox:"]);
        compare(config.keys, "NEI");
        compare(config.horizontalPosition, 1);
        compare(config.zoom, 1);
    }
}
