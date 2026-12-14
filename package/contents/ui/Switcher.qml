/*
 Oh My Switcher: a KWin window switcher (prototype).

 - Compact vertical list, derived from KWin's "Compact" layout.
 - Windows shown in a stable order (pinned apps first, then by app name),
   not in KWin's most-recently-used order.
 - A first row, the previous window, selected on open: a single Alt+Tab
   goes back to it, as usual. The stable list follows.
 - Each row of the stable list has a letter: press it to activate that row.

 Loaded by main.qml (see there why).

 PROTOTYPE: logs to the journal (journalctl --user -f | grep oh-my-switcher)
 and shows a debug footer.
 */
import QtQuick
import QtQml
import org.kde.plasma.core as PlasmaCore
import org.kde.kwin as KWin

// Loaded by main.qml, which gives the `tabBox` id.
Item {
    id: switcher

    // Apps shown first, in this order: desktop file id or window class,
    // case ignored. The other apps follow, sorted by name.
    readonly property var pinnedApps: [
        "firefox",
        "com.mitchellh.ghostty",
        "jetbrains-idea",
        "com.anthropic.Claude",
        "github", // GitHub Copilot's window class
    ]
    // One letter per row of the stable list, top to bottom. Pressing it
    // activates the row.
    // Colemak, right hand: home row from the index finger (N E I O, then
    // H, the index stretch), then the top row (L U Y J).
    readonly property string hintKeys: "NEIOHLUYJ"
    // Where the list is centered, as a fraction of the screen width
    readonly property real horizontalPosition: 2 / 3

    // Rows in display order: {modelIndex, caption, icon, minimized, app}
    property var rows: []
    property int visualIndex: -1
    // KWin's index as we last set it: KWin's next Tab moves from there
    property int lastSetIndex: -1
    // Before the first step, KWin's index changes are the initial selection
    property bool navStarted: false

    property bool workspaceOk: false
    property string lastKey: "-"

    function log(msg) {
        console.log("[oh-my-switcher] " + msg);
    }

    // The desktop file id and the window class of a window
    function idsOf(windowId) {
        let windows;
        try {
            windows = KWin.Workspace.stackingOrder;
            workspaceOk = true;
        } catch (e) {
            workspaceOk = false;
            log("Workspace unavailable: " + e);
            return [];
        }
        for (const w of windows) {
            if (String(w.internalId) === String(windowId)) {
                return [w.desktopFileName, w.resourceClass].filter(id => id);
            }
        }
        log("no window matches windowId " + windowId);
        return [];
    }

    function rank(ids) {
        const lower = ids.map(id => id.toLowerCase());
        const i = pinnedApps.findIndex(app => lower.includes(app.toLowerCase()));
        return i === -1 ? pinnedApps.length : i;
    }

    // Rows 1..n: the stable list. Row 0: the previous window, which is
    // also somewhere in the stable list.
    function rebuild() {
        const list = [];
        for (let i = 0; i < collector.count; i++) {
            const o = collector.objectAt(i);
            if (!o) {
                continue;
            }
            const ids = idsOf(o.windowId);
            const rowRank = rank(ids);
            list.push({
                modelIndex: o.idx,
                caption: o.caption,
                icon: o.icon,
                minimized: o.minimized,
                app: ids.join("/"),
                rank: rowRank,
                // A separator is drawn where the group changes
                group: rowRank < pinnedApps.length ? "pinned" : "others",
            });
        }
        list.sort((a, b) => a.rank - b.rank
            || a.app.localeCompare(b.app)
            || a.caption.localeCompare(b.caption));
        // KWin's model is in most-recently-used order: 0 is the active
        // window, 1 the previous one.
        const previous = list.find(r => r.modelIndex === (collector.count > 1 ? 1 : 0));
        rows = previous ? [Object.assign({}, previous, { group: "previous" })].concat(list) : list;
        log("v11 rebuilt: " + rows.map(r => r.modelIndex + ":" + (r.app || "?")).join(", "));
    }

    function selectVisual(v) {
        visualIndex = v;
        lastSetIndex = rows[v].modelIndex;
        tabBox.currentIndex = lastSetIndex;
    }

    // Select first: otherwise KWin's index change would be taken for a step
    function activate(v) {
        selectVisual(v);
        tabBox.model.activate(rows[v].modelIndex);
    }

    function step(delta) {
        const n = rows.length;
        if (n > 0) {
            selectVisual(((visualIndex < 0 ? 0 : visualIndex) + delta + n) % n);
        }
    }

    Connections {
        target: tabBox

        function onCurrentIndexChanged() {
            const index = tabBox.currentIndex;
            switcher.log("KWin index " + index + " (ours " + switcher.lastSetIndex + ", started " + switcher.navStarted + ")");
            if (index === switcher.lastSetIndex) {
                return;
            }
            const m = collector.count;
            // KWin sets its initial index before showing the list: not a step.
            if (!tabBox.visible || !switcher.navStarted || m === 0) {
                switcher.lastSetIndex = index;
                return;
            }
            // KWin moved one step from our index, in its own order: replay
            // that step in the display order.
            switcher.step((index - switcher.lastSetIndex + m) % m === m - 1 ? -1 : 1);
        }

        function onVisibleChanged() {
            switcher.log("visible " + tabBox.visible + ", index " + tabBox.currentIndex);
            switcher.navStarted = false;
            if (tabBox.visible) {
                switcher.open();
            }
        }
    }

    function open() {
        rebuild();
        if (rows.length > 0) {
            selectVisual(0);
        }
        Qt.callLater(() => { navStarted = true; });
    }

    Instantiator {
        id: collector
        model: tabBox.model
        delegate: QtObject {
            property int idx: index
            property string caption: model.caption
            property var icon: model.icon
            property bool minimized: model.minimized
            property var windowId: model.windowId
            Component.onCompleted: switcher.log("row " + index + " roles: " + Object.keys(model).join(" ")
                + " | windowId " + model.windowId + " | " + model.caption)
        }
    }

    PlasmaCore.Dialog {
        id: dialog
        location: PlasmaCore.Types.Floating
        visible: tabBox.visible
        flags: Qt.Popup | Qt.X11BypassWindowManagerHint
        // Each block of the view draws its own background
        backgroundHints: PlasmaCore.Dialog.NoBackground
        x: tabBox.screenGeometry.x + tabBox.screenGeometry.width * switcher.horizontalPosition - dialogMainItem.width * 0.5
        y: tabBox.screenGeometry.y + tabBox.screenGeometry.height * 0.5 - dialogMainItem.height * 0.5

        mainItem: Item {
            id: dialogMainItem

            width: Math.min(view.item?.implicitWidth ?? 0, tabBox.screenGeometry.width * 0.8)
            // Never empty: the rows are only built once KWin shows the
            // dialog, and Plasma does not show an empty one
            height: Math.max(view.item?.implicitHeight ?? 0, view.item?.rowHeight ?? 1)
            // KWin forwards here the keys other than its own shortcuts,
            // without modifiers.
            focus: true

            // Under a new URL, as Switcher.qml (see main.qml): by its type
            // name, KWin would keep the first version until logout.
            Loader {
                id: view
                anchors.fill: parent
                source: Qt.resolvedUrl("SwitcherView.qml") + "?" + Date.now()
                onLoaded: item.clicked.connect(index => switcher.activate(index))
            }
            Binding {
                target: view.item
                property: "rows"
                value: switcher.rows
            }
            Binding {
                target: view.item
                property: "currentIndex"
                value: switcher.visualIndex
            }
            Binding {
                target: view.item
                property: "hintKeys"
                value: switcher.hintKeys
            }
            Binding {
                target: view.item
                property: "footerText"
                value: "v11 · Workspace " + (switcher.workspaceOk ? "ok" : "ABSENT")
                    + " · touche " + switcher.lastKey
                    + " · index KWin " + tabBox.currentIndex
            }

            Keys.onPressed: event => {
                switcher.lastKey = "0x" + event.key.toString(16)
                    + (event.key >= Qt.Key_A && event.key <= Qt.Key_Z ? " (" + String.fromCharCode(event.key) + ")" : "");
                switcher.log("key " + switcher.lastKey + " mods " + event.modifiers);
                if (event.key === Qt.Key_Up) {
                    switcher.step(-1);
                } else if (event.key === Qt.Key_Down) {
                    switcher.step(1);
                } else if (event.key >= Qt.Key_A && event.key <= Qt.Key_Z) {
                    const row = switcher.hintKeys.indexOf(String.fromCharCode(event.key)) + 1;
                    if (row > 0 && row < switcher.rows.length) {
                        switcher.activate(row);
                    }
                } else {
                    return;
                }
                event.accepted = true;
            }
        }

        onSceneGraphError: () => {
            // This slot is intentionally left blank, otherwise QtQuick may post a qFatal() message on a graphics reset.
        }
    }
}
