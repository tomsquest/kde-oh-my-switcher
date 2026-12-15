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

    function captions(rows) {
        return rows.map(row => row.caption).join(" ");
    }

    function test_previousWindowFirstThenStableOrder() {
        const a = win("a"), b = win("b"), c = win("c");
        compare(captions(Logic.buildRows([c, a, b], [])), "a a b c");
        compare(captions(Logic.buildRows([a, b, c], [])), "b a b c");
    }

    function test_pinnedAppsFirst() {
        const rows = Logic.buildRows([win("a"), win("b"), win("Y"), win("z")], ["z", "y"]);
        compare(captions(rows), "b z Y a b");
        compare(rows.map(row => row.group), ["previous", "pinned", "pinned", "others", "others"]);
    }

    function test_pinnedByAnyId() {
        const w = win("desktop-file");
        w.ids.push("window-class");
        compare(Logic.buildRows([win("a"), w], ["window-class"])[1].caption, "desktop-file");
    }

    function test_sameAppOldestFirst() {
        compare(captions(Logic.buildRows([win("a", "new", 2), win("a", "old", 1)], [])), "old old new");
        compare(captions(Logic.buildRows([win("a", "A", 2), win("a", "Z", 1)], [])), "Z Z A");
    }

    function test_missingWindow() {
        const rows = Logic.buildRows([win("c"), null, win("b")], []);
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
        const rows = Logic.buildRows([win("a"), win("b"), win("d")], []);
        compare(captions(rows), "b a b d");
        // Moved, first row, and gone
        compare(Logic.rowAfterRebuild(rows, win("b"), 3), 2);
        compare(Logic.rowAfterRebuild(rows, win("d"), 0), 0);
        compare(Logic.rowAfterRebuild(rows, win("c"), 3), 3);
        compare(Logic.rowAfterRebuild(rows, win("e"), 4), 3);
    }

    function test_rowsKeepKWinIndexes() {
        const rows = Logic.buildRows([win("c"), win("a"), win("b")], []);
        compare(rows.map(row => row.modelIndex), [1, 1, 2, 0]);
    }

    function test_fewWindows() {
        compare(Logic.buildRows([], []), []);
        compare(captions(Logic.buildRows([win("a")], [])), "a a");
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

    function test_keyForRow() {
        compare(["", "J", "K", ""].map((key, row) => Logic.keyForRow(row, "JK")), ["", "J", "K", ""]);
        compare(Logic.rowForKey(Logic.keyForRow(2, "JK"), "JK", 3), 2);
    }

    function test_rowForKey() {
        // Three rows: the previous window, J and K
        compare(Logic.rowForKey("J", "JKL", 3), 1);
        compare(Logic.rowForKey("k", "JKL", 3), 2);
        compare(Logic.rowForKey("L", "JKL", 3), -1);
        compare(Logic.rowForKey("Z", "JKL", 3), -1);
        compare(Logic.rowForKey("", "JKL", 3), -1);
    }
}
