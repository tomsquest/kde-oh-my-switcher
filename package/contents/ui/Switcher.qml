// Oh My Switcher: see README.md. Loaded by main.qml, which gives the
// `tabBox` id.
// The linter misses that id, the properties of items created at runtime, and
// org.kde.kwin, which only KWin registers:
// qmllint disable import unqualified missing-property
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.kwin as KWin

Item {
    id: switcher

    // Apps shown first, in this order: desktop file id or window class,
    // case ignored. The other apps follow, sorted by name.
    // "github" is GitHub Copilot's window class.
    readonly property var pinnedApps: ["firefox", "com.mitchellh.ghostty", "jetbrains-idea", "com.anthropic.Claude", "github"]
    // Where the list is centered, as a fraction of the screen width
    readonly property real horizontalPosition: 2 / 3

    // Rows in display order: {modelIndex, caption, icon, minimized, app,
    // rank, group}
    property var rows: []
    property int visualIndex: -1
    // KWin's index as we last set it: KWin's next Tab moves from there
    property int lastSetIndex: -1
    // Before the first step, KWin's index changes are the initial selection
    property bool navStarted: false

    function log(msg) {
        console.log("[oh-my-switcher] " + msg);
    }

    function rank(ids) {
        const lower = ids.map(id => id.toLowerCase());
        const i = pinnedApps.findIndex(app => lower.includes(app.toLowerCase()));
        return i === -1 ? pinnedApps.length : i;
    }

    // Rows 1..n: the stable list. Row 0: the previous window, which is
    // also somewhere in the stable list.
    function rebuild() {
        // The model has no app role: take it from KWin's window
        const windows = new Map(Array.from(KWin.Workspace.stackingOrder, w => [String(w.internalId), w]));
        const list = [];
        for (let i = 0; i < collector.count; i++) {
            const o = collector.objectAt(i);
            if (!o) {
                continue;
            }
            const w = windows.get(String(o.windowId));
            if (!w) {
                log("no window matches windowId " + o.windowId);
            }
            // The desktop file id and the window class
            const ids = w ? [w.desktopFileName, w.resourceClass].filter(id => id) : [];
            const rowRank = rank(ids);
            list.push({
                modelIndex: i,
                caption: o.caption,
                icon: o.icon,
                minimized: o.minimized,
                app: ids.join("/"),
                rank: rowRank,
                // Each group gets a block of its own
                group: rowRank < pinnedApps.length ? "pinned" : "others"
            });
        }
        list.sort((a, b) => a.rank - b.rank || a.app.localeCompare(b.app) || a.caption.localeCompare(b.caption));
        // KWin's model is in most-recently-used order: 0 is the active
        // window, 1 the previous one.
        const previous = list.find(r => r.modelIndex === (collector.count > 1 ? 1 : 0));
        rows = previous ? [Object.assign({}, previous, {
                group: "previous"
            })].concat(list) : list;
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
            selectVisual((visualIndex + delta + n) % n);
        }
    }

    Connections {
        target: tabBox

        function onCurrentIndexChanged() {
            const index = tabBox.currentIndex;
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
            // that step in the display order. With two windows, both
            // directions land on the same index: take it as forward.
            const backward = m > 2 && (index - switcher.lastSetIndex + m) % m === m - 1;
            switcher.step(backward ? -1 : 1);
        }

        function onVisibleChanged() {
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
        Qt.callLater(() => {
            navStarted = true;
        });
    }

    Instantiator {
        id: collector
        model: tabBox.model
        delegate: QtObject {
            property string caption: model.caption
            property var icon: model.icon
            property bool minimized: model.minimized
            property var windowId: model.windowId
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

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Up) {
                    switcher.step(-1);
                } else if (event.key === Qt.Key_Down) {
                    switcher.step(1);
                } else if (view.item?.rowForKey(event.key) >= 0) {
                    switcher.activate(view.item.rowForKey(event.key));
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
