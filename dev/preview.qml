/*
 Preview of the switcher's look with fake windows, outside KWin:
   /usr/lib/qt6/bin/qml dev/preview.qml
 Tab/Down, Shift+Tab/Up: move. Letters: select their row. Escape: quit.
 */
import QtQuick
import "../package/contents/ui"
import "../package/contents/ui/logic.js" as Logic

Window {
    id: window

    // In most-recently-used order
    readonly property var windows: [
        {
            caption: "For You | Mixcloud — Mozilla Firefox",
            icon: "firefox",
            ids: ["firefox"]
        },
        {
            caption: "~",
            icon: "com.mitchellh.ghostty",
            ids: ["com.mitchellh.ghostty"]
        },
        {
            caption: "voicy – src/main.rs",
            icon: "intellij-idea",
            ids: ["jetbrains-idea"]
        },
        {
            caption: "Claude",
            icon: "claude",
            ids: ["com.anthropic.Claude"]
        },
        {
            caption: "Documents — Dolphin",
            icon: "system-file-manager",
            ids: ["org.kde.dolphin"]
        },
        {
            caption: "Unsaved* — Spectacle",
            icon: "spectacle",
            ids: ["org.kde.spectacle"],
            minimized: true
        },
        {
            caption: "Task Switcher — System Settings",
            icon: "systemsettings",
            ids: ["systemsettings"]
        },
    ]

    // As pinnedApps=firefox:f, com.mitchellh.ghostty:t, jetbrains-idea, ...
    readonly property var pinned: [
        {
            app: "firefox",
            key: "F"
        },
        {
            app: "com.mitchellh.ghostty",
            key: "T"
        },
        {
            app: "jetbrains-idea",
            key: ""
        },
        {
            app: "com.anthropic.Claude",
            key: "C"
        },
        {
            app: "org.kde.kcalc",
            key: "K",
            caption: "KCalc",
            icon: "accessories-calculator"
        },
    ]

    width: view.width + 100
    height: view.height + 100
    visible: true
    color: "transparent"
    flags: Qt.FramelessWindowHint
    title: "Switcher preview"

    Config {
        id: config
    }

    SwitcherView {
        id: view
        zoom: config.zoom
        anchors.centerIn: parent
        width: implicitWidth
        height: implicitHeight
        focus: true
        rows: Logic.buildRows(window.windows, window.pinned, config.keys, config.pinnedLast)
        currentIndex: 0
        onClicked: index => currentIndex = index

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                Qt.quit();
            } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Down) {
                currentIndex = Logic.nextRow(rows, currentIndex, 1);
            } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Up) {
                currentIndex = Logic.nextRow(rows, currentIndex, -1);
            } else if (Logic.rowForKey(rows, event.key) !== -1) {
                currentIndex = Logic.rowForKey(rows, event.key);
            } else {
                return;
            }
            event.accepted = true;
        }
    }
}
