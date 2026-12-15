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

    function test_defaultsWithoutFile() {
        const config = load("missing");
        compare(config.pinnedApps, []);
        compare(config.keys, "JKLHUIOPN");
        compare(config.horizontalPosition, 0.5);
        compare(config.zoom, 1);
        compare(config.iconFor(["firefox"]), "");
    }

    function test_values() {
        const config = load("config-full.ini");
        compare(config.pinnedApps, ["firefox", "com.mitchellh.ghostty"]);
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

    // Both warn, rather than apply half of the value
    function test_invalidValues() {
        ignoreWarning(/zoom is not a number: 1,5/);
        ignoreWarning(/horizontalPosition is not a number: 2\/3/);
        ignoreWarning(/keys takes letters/);
        const config = load("config-invalid.ini");
        compare(config.zoom, 1);
        compare(config.horizontalPosition, 0.5);
        compare(config.keys, "NE");
    }

    function test_iconCase() {
        const config = load("config-full.ini");
        compare(config.iconFor(["com.anthropic.Claude"]), "claude");
    }

    function test_oneAppAndInvalidNumbers() {
        const config = load("config-odd.ini");
        compare(config.pinnedApps, ["firefox"]);
        compare(config.keys, "NEI");
        compare(config.horizontalPosition, 1);
        compare(config.zoom, 1);
    }
}
