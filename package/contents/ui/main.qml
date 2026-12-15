// KWin only registers org.kde.kwin at runtime, qmllint cannot find it:
// qmllint disable import unqualified missing-property
import QtQuick
import org.kde.kwin as KWin

// KWin keeps this item, and caches QML by URL, until logout: reload the real
// switcher under a new URL, so that edits take effect without logging out.
// On closing, not opening: on opening, KWin gives the keyboard to the first
// window it finds, the old instance's while it is being deleted.
KWin.TabBoxSwitcher {
    id: tabBox

    function reload() {
        loader.source = Qt.resolvedUrl("Switcher.qml") + "?" + Date.now();
    }

    Component.onCompleted: reload()
    onVisibleChanged: {
        if (!visible) {
            reload();
        }
    }

    Loader {
        id: loader
        onStatusChanged: {
            if (status === Loader.Error) {
                console.log("[oh-my-switcher] cannot load Switcher.qml");
            }
        }
    }
}
