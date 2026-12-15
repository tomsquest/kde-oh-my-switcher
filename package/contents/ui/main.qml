// Oh My Switcher: see README.md.
// The linter cannot find org.kde.kwin, which only KWin registers, nor the
// properties of items created at runtime:
// qmllint disable import missing-property
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.kwin as KWin
import "logic.js" as Logic

KWin.TabBoxSwitcher {
    id: tabBox

    // Rows in display order: see Logic.buildRows
    property var rows: []
    property int visualIndex: -1
    // KWin's index as we last set it: KWin's next Tab moves from there
    property int lastSetIndex: -1
    // Before the first step, KWin's index changes are the initial selection
    property bool navStarted: false

    Config {
        id: config
    }

    function rebuild() {
        // The model has no app role: take it from KWin's window
        const kwinWindows = Array.from(KWin.Workspace.windows); // qmllint disable unqualified
        const orders = new Map(kwinWindows.map((w, i) => [String(w.internalId), i]));
        const windows = [];
        for (let i = 0; i < collector.count; i++) {
            const o = collector.objectAt(i);
            if (!o) {
                windows.push(null);
                continue;
            }
            const id = String(o.windowId);
            // Oldest window first
            const order = orders.get(id) ?? -1;
            const w = kwinWindows[order];
            if (!w) {
                console.warn("[oh-my-switcher] no window matches windowId " + id);
            }
            // The desktop file id and the window class
            const ids = w ? [w.desktopFileName, w.resourceClass].filter(id => id) : [];
            windows.push({
                id: id,
                caption: o.caption,
                icon: config.iconFor(ids) || o.icon,
                minimized: o.minimized,
                ids: ids,
                order: order
            });
        }
        rows = Logic.buildRows(windows, config.pinnedApps);
    }

    function selectVisual(v) {
        visualIndex = v;
        lastSetIndex = rows[v].modelIndex;
        tabBox.currentIndex = lastSetIndex;
        redraw.restart();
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

    onCurrentIndexChanged: {
        if (tabBox.currentIndex === lastSetIndex) {
            return;
        }
        const m = collector.count;
        // KWin sets its initial index before showing the list: not a step.
        if (!tabBox.visible || !navStarted || m === 0) {
            lastSetIndex = tabBox.currentIndex;
            return;
        }
        // KWin moved one step from our index, in its own order: replay
        // that step in the display order.
        step(Logic.stepDirection(lastSetIndex, tabBox.currentIndex, m));
    }

    onVisibleChanged: {
        navStarted = false;
        if (tabBox.visible) {
            open();
        }
    }

    function open() {
        config.load();
        rebuild();
        if (rows.length > 0) {
            selectVisual(Logic.initialRow(tabBox.currentIndex, collector.count));
        }
        Qt.callLater(() => {
            navStarted = true;
        });
    }

    // A window opened or closed: KWin resets its model, then its index
    function scheduleRefresh() {
        navStarted = false;
        Qt.callLater(refresh);
    }

    function refresh() {
        if (!tabBox.visible) {
            return;
        }
        const selected = rows[visualIndex];
        rebuild();
        if (rows.length > 0) {
            selectVisual(Logic.rowAfterRebuild(rows, selected, visualIndex));
        }
        navStarted = true;
    }

    Instantiator {
        id: collector
        model: tabBox.model
        onObjectAdded: tabBox.scheduleRefresh()
        onObjectRemoved: tabBox.scheduleRefresh()
        delegate: QtObject {
            required property string caption
            required property var icon
            required property bool minimized
            required property var windowId
        }
    }

    PlasmaCore.Dialog {
        id: dialog
        location: PlasmaCore.Types.Floating
        visible: tabBox.visible
        flags: Qt.Popup | Qt.X11BypassWindowManagerHint
        // Each block of the view draws its own background
        backgroundHints: PlasmaCore.Dialog.NoBackground
        // Within the screen, even when centered near an edge
        x: tabBox.screenGeometry.x + Logic.clamp(tabBox.screenGeometry.width * config.horizontalPosition - dialogMainItem.width * 0.5, 0, tabBox.screenGeometry.width - dialogMainItem.width)
        y: tabBox.screenGeometry.y + tabBox.screenGeometry.height * 0.5 - dialogMainItem.height * 0.5

        mainItem: Item {
            id: dialogMainItem

            width: Math.min(view.implicitWidth, tabBox.screenGeometry.width * 0.8)
            // Never empty: the rows are only built once KWin shows the
            // dialog, and Plasma does not show an empty one
            height: Math.max(view.implicitHeight, view.rowHeight)
            // KWin forwards here the keys other than its own shortcuts,
            // without modifiers.
            focus: true

            // With the NVIDIA driver, KWin sometimes shows an older frame of the
            // list. Nothing changes between two steps, so it would stay, with the
            // wrong row selected: draw a few more frames to replace it.
            FrameAnimation {
                id: redraw
                onTriggered: {
                    dialog.update();
                    if (currentFrame >= 5) {
                        stop();
                    }
                }
            }

            SwitcherView {
                id: view
                anchors.fill: parent
                rows: tabBox.rows
                currentIndex: tabBox.visualIndex
                keys: config.keys
                zoom: config.zoom
                maxHeight: tabBox.screenGeometry.height * 0.9
                onClicked: index => tabBox.activate(index)
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Up) {
                    tabBox.step(-1);
                } else if (event.key === Qt.Key_Down) {
                    tabBox.step(1);
                } else if (view.rowForKey(event.key) !== -1) {
                    tabBox.activate(view.rowForKey(event.key));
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
