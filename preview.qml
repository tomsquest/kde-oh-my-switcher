/*
 Preview of the switcher's look with fake windows, outside KWin:
   /usr/lib/qt6/bin/qml preview.qml
 Tab/Down, Shift+Tab/Up: move. Letters: select their row. Escape: quit.
 */
import QtQuick
import "package/contents/ui"

Window {
    id: window

    readonly property var windows: [
        {
            caption: "For You | Mixcloud — Mozilla Firefox",
            icon: "firefox",
            app: "firefox",
            group: "pinned"
        },
        {
            caption: "~",
            icon: "com.mitchellh.ghostty",
            app: "com.mitchellh.ghostty",
            group: "pinned"
        },
        {
            caption: "voicy – src/main.rs",
            icon: "intellij-idea",
            app: "jetbrains-idea",
            group: "pinned"
        },
        {
            caption: "Claude",
            icon: "claude",
            app: "com.anthropic.Claude",
            group: "pinned"
        },
        {
            caption: "Documents — Dolphin",
            icon: "system-file-manager",
            app: "org.kde.dolphin",
            group: "others"
        },
        {
            caption: "Unsaved* — Spectacle",
            icon: "spectacle",
            app: "org.kde.spectacle",
            group: "others",
            minimized: true
        },
        {
            caption: "Task Switcher — System Settings",
            icon: "systemsettings",
            app: "systemsettings",
            group: "others"
        },
    ]

    width: view.width + 100
    height: view.height + 100
    visible: true
    color: "transparent"
    flags: Qt.FramelessWindowHint
    title: "Switcher preview"

    SwitcherView {
        id: view
        anchors.centerIn: parent
        width: implicitWidth
        height: implicitHeight
        focus: true
        // The previous window first, then the stable list
        rows: [Object.assign({}, window.windows[1], {
                group: "previous"
            })].concat(window.windows)
        currentIndex: 0
        onClicked: index => currentIndex = index

        Keys.onPressed: event => {
            const n = rows.length;
            if (event.key === Qt.Key_Escape) {
                Qt.quit();
            } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Down) {
                currentIndex = (currentIndex + 1) % n;
            } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Up) {
                currentIndex = (currentIndex - 1 + n) % n;
            } else if (rowForKey(event.key) !== -1) {
                currentIndex = rowForKey(event.key);
            } else {
                return;
            }
            event.accepted = true;
        }
    }
}
