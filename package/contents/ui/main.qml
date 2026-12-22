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

    // Without Plasma's module, only launching is lost
    Loader {
        id: launcher
        source: "Launcher.qml"
    }

    // The desktop file id and the window class
    function idsOf(w) {
        return [w.desktopFileName, w.resourceClass].filter(id => id);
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
            const ids = w ? idsOf(w) : [];
            windows.push({
                id: id,
                caption: o.caption,
                icon: config.iconFor(ids) || o.icon,
                minimized: o.minimized,
                ids: ids,
                order: order
            });
        }
        const pinned = config.pinned.map(item => {
            const info = launcher.item?.infoOf(config.desktopIdFor(item.app));
            return Object.assign({
                caption: info?.name,
                icon: config.iconFor([item.app]) || info?.iconName
            }, item);
        });
        rows = Logic.buildRows(windows, pinned, config.keys, config.pinnedLast);
    }

    // undefined: no window to select
    function selectVisual(v) {
        visualIndex = v ?? -1;
        if (v === undefined) {
            return;
        }
        lastSetIndex = rows[v].modelIndex;
        tabBox.currentIndex = lastSetIndex;
    }

    // Select first: otherwise KWin's index change would be taken for a step
    function activate(v) {
        if (rows[v].modelIndex === -1) {
            launch(rows[v].app);
            return;
        }
        selectVisual(v);
        tabBox.model.activate(rows[v].modelIndex);
    }

    // A pinned app without a window in the list: launch it, or go to its oldest
    // window when KWin left it out, as on another desktop
    function launch(app) {
        const windows = Array.from(KWin.Workspace.windows); // qmllint disable unqualified
        const open = windows.find(w => w.normalWindow && !w.skipSwitcher && Logic.isApp(idsOf(w), app));
        close(windows);
        if (open) {
            KWin.Workspace.activeWindow = open; // qmllint disable unqualified
        } else {
            launcher.item?.launch(config.desktopIdFor(app));
        }
    }

    // Closes the list and stays on the active window: otherwise KWin would go to
    // the selected one. Without an active window, KWin restores the last one.
    function close(windows) {
        const minimized = windows.filter(w => w.minimized);
        lastSetIndex = 0;
        tabBox.currentIndex = 0;
        tabBox.model.activate(0);
        minimized.forEach(w => w.minimized = true);
    }

    function step(delta) {
        selectVisual(Logic.nextRow(rows, visualIndex, delta));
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
        const indexes = Logic.windowRows(rows);
        // A window without a row: fewer rows than KWin has windows
        selectVisual(indexes[Math.min(Logic.initialRow(tabBox.currentIndex, collector.count), indexes.length - 1)]);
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
        selectVisual(Logic.rowAfterRebuild(rows, selected, visualIndex));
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

            SwitcherView {
                id: view
                anchors.fill: parent
                rows: tabBox.rows
                currentIndex: tabBox.visualIndex
                zoom: config.zoom
                maxHeight: tabBox.screenGeometry.height * 0.9
                onClicked: index => tabBox.activate(index)
            }

            Keys.onPressed: event => {
                const row = Logic.rowForKey(tabBox.rows, event.key);
                if (event.key === Qt.Key_Up) {
                    tabBox.step(-1);
                } else if (event.key === Qt.Key_Down) {
                    tabBox.step(1);
                } else if (row !== -1) {
                    tabBox.activate(row);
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
