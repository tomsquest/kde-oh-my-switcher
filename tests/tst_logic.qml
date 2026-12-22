import QtQuick
import QtTest
import "../package/contents/ui/logic.js" as Logic

TestCase {
    name: "Logic"

    function win(app, caption, order) {
        return {
            id: app + caption,
            caption: caption ?? app,
            icon: app,
            minimized: false,
            ids: [app],
            order: order ?? 0
        };
    }

    // From "app" or "app:letter"
    function build(windows, pinned, keys, pinnedLast) {
        return Logic.buildRows(windows, (pinned ?? []).map(text => ({
                    app: text.split(":")[0],
                    key: text.split(":")[1] ?? ""
                })), keys ?? "", pinnedLast);
    }

    function captions(rows) {
        return rows.map(row => row.caption).join(" ");
    }

    function test_previousWindowFirstThenStableOrder() {
        const a = win("a"), b = win("b"), c = win("c");
        compare(captions(build([c, a, b])), "a a b c");
        compare(captions(build([a, b, c])), "b a b c");
    }

    function test_pinnedAppsFirst() {
        const rows = build([win("a"), win("b"), win("Y"), win("z")], ["z", "y"]);
        compare(captions(rows), "b z Y a b");
        compare(rows.map(row => row.group), ["previous", "pinned", "pinned", "others", "others"]);
    }

    function test_pinnedAppsLast() {
        const rows = build([win("a"), win("b"), win("Y"), win("z")], ["z:Z", "closed:C", "y"], "JKL", true);
        compare(captions(rows), "b a b z closed Y");
        compare(rows.map(row => row.group), ["previous", "others", "others", "pinned", "pinned", "pinned"]);
        compare(rows.map(row => row.key), ["", "J", "K", "Z", "C", "L"]);
        // Only pinned apps
        compare(captions(build([win("y"), win("z")], ["z", "y"], "", true)), "z z y");
    }

    function test_pinnedByAnyId() {
        const w = win("desktop-file");
        w.ids.push("window-class");
        compare(build([win("a"), w], ["window-class"])[1].caption, "desktop-file");
    }

    function test_sameAppOldestFirst() {
        compare(captions(build([win("a", "new", 2), win("a", "old", 1)])), "old old new");
        compare(captions(build([win("a", "A", 2), win("a", "Z", 1)])), "Z Z A");
    }

    function test_missingWindow() {
        const rows = build([win("c"), null, win("b")]);
        compare(rows.map(row => row.modelIndex), [2, 2, 0]);
    }

    function test_initialRow() {
        // Rows with 5 windows: the previous one, then 5 rows
        compare([1, 2, 3, 4].map(index => Logic.initialRow(index, 5)), [0, 1, 4, 5]);
        compare(Logic.initialRow(2, 3), 3);
        compare(Logic.initialRow(1, 2), 0);
        compare(Logic.initialRow(0, 2), 1);
        compare(Logic.initialRow(0, 1), 0);
    }

    function test_rowAfterRebuild() {
        const rows = build([win("a"), win("b"), win("d")]);
        compare(captions(rows), "b a b d");
        // Moved, first row, and gone
        compare(Logic.rowAfterRebuild(rows, win("b"), 3), 2);
        compare(Logic.rowAfterRebuild(rows, win("d"), 0), 0);
        compare(Logic.rowAfterRebuild(rows, win("c"), 3), 3);
        compare(Logic.rowAfterRebuild(rows, win("e"), 4), 3);
    }

    function test_rowsKeepKWinIndexes() {
        const rows = build([win("c"), win("a"), win("b")]);
        compare(rows.map(row => row.modelIndex), [1, 1, 2, 0]);
    }

    function test_fewWindows() {
        compare(build([]), []);
        compare(captions(build([win("a")])), "a a");
    }

    function test_groups() {
        const rows = ["previous", "pinned", "pinned", "others"].map(group => ({
                    group: group
                }));
        compare(JSON.stringify(Logic.groupRows(rows)), JSON.stringify([
            {
                start: 0,
                rows: [rows[0]]
            },
            {
                start: 1,
                rows: [rows[1], rows[2]]
            },
            {
                start: 3,
                rows: [rows[3]]
            },
        ]));
        compare(Logic.groupRows([]), []);
    }

    function test_stepDirection() {
        compare(Logic.stepDirection(1, 2, 4), 1);
        compare(Logic.stepDirection(2, 1, 4), -1);
        // Around the ends
        compare(Logic.stepDirection(3, 0, 4), 1);
        compare(Logic.stepDirection(0, 3, 4), -1);
        // Two windows: always forward
        compare(Logic.stepDirection(1, 0, 2), 1);
        compare(Logic.stepDirection(0, 1, 2), 1);
    }

    function test_keys() {
        const keys = letters => build([win("a"), win("b"), win("c")], [], letters).map(row => row.key);
        compare(keys("JKL"), ["", "J", "K", "L"]);
        // None left for the last one
        compare(keys("JK"), ["", "J", "K", ""]);
    }

    function test_pinnedKeys() {
        const keys = windows => build(windows, ["p:P", "q", "closed:C"], "JCKL").map(row => row.key);
        // p, q, closed, a
        compare(keys([win("a"), win("p"), win("q")]), ["", "P", "J", "C", "K"]);
        // The oldest p, p, q, closed, a
        compare(keys([win("a"), win("p", "new", 2), win("p", "old", 1), win("q")]), ["", "P", "J", "K", "C", "L"]);
        // The oldest p, even with several ids
        const older = win("z", "older", 1), newer = win("b", "newer", 2);
        older.ids.push("p");
        newer.ids.push("p");
        compare(captions(build([win("a"), newer, older], ["p:P"])), "newer older newer a");
        // The same letter whatever the other windows
        compare(keys([win("a"), win("closed"), win("q")]), ["", "P", "J", "C", "K"]);
    }

    function test_rowForKey() {
        const rows = build([win("a"), win("b"), win("c")], [], "JK");
        compare(Logic.rowForKey(rows, Qt.Key_K), 2);
        compare(Logic.rowForKey(rows, Qt.Key_L), -1);
        // Not the rows without a letter
        compare(Logic.rowForKey(rows, Qt.Key_Escape), -1);
    }

    function test_closedApp() {
        const rows = build([win("a"), win("z")], ["y:Y", "z", "x"]);
        // In its place, but never as the previous window. Not without a letter:
        // nothing could launch it
        compare(captions(rows), "z y z a");
        compare(rows.map(row => row.modelIndex), [1, -1, 1, 0]);
        compare(Logic.rowForKey(rows, Qt.Key_Y), 1);
        compare(captions(build([win("a")], ["y:Y"])), "a y a");
        // Nothing but closed apps
        compare(captions(build([], ["y:Y"])), "y");
    }

    function test_closedAppCaption() {
        const pinned = [
            {
                app: "github",
                key: "H",
                caption: "GitHub Copilot",
                icon: "copilot"
            }
        ];
        const row = Logic.buildRows([], pinned, "")[0];
        compare(row.caption, "GitHub Copilot");
        compare(row.icon, "copilot");
        compare(row.app, "github");
    }

    function test_nextRowSkipsClosedApps() {
        const rows = build([win("a"), win("z")], ["y:Y", "z"]);
        compare(captions(rows), "z y z a");
        compare(Logic.nextRow(rows, 0, 1), 2);
        compare(Logic.nextRow(rows, 2, -1), 0);
        compare(Logic.nextRow(rows, 3, 1), 0);
        compare(Logic.nextRow(rows, 0, -1), 3);
        compare(Logic.nextRow(build([], ["y:Y"]), -1, 1), undefined);
    }

    // The last window of a pinned app closes while selected: not its closed row
    function test_rowAfterRebuildSkipsClosedApps() {
        const rows = build([win("a"), win("z")], ["y:Y", "z"]);
        compare(Logic.rowAfterRebuild(rows, win("y"), 1), 2);
        compare(Logic.rowAfterRebuild(build([], ["y:Y"]), win("y"), 1), undefined);
    }

    function test_isApp() {
        verify(Logic.isApp(["org.kde.dolphin", "dolphin"], "Dolphin"));
        verify(Logic.isApp(["com.anthropic.Claude"], "com.anthropic.claude"));
        verify(!Logic.isApp(["firefox-dev"], "firefox"));
        verify(!Logic.isApp([], "firefox"));
    }

    function test_desktopFile() {
        const files = ["firefox.desktop", "GitHub Copilot.desktop"];
        compare(Logic.desktopFile(files, "firefox"), "firefox.desktop");
        compare(Logic.desktopFile(files, "Firefox"), "firefox.desktop");
        compare(Logic.desktopFile(files, "GitHub Copilot.desktop"), "GitHub Copilot.desktop");
        compare(Logic.desktopFile(files, "fire"), undefined);
    }
}
