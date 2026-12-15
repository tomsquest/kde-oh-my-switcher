// The switcher's logic, without KWin nor UI: see tests/tst_logic.qml.
.pragma library

// The rows to show, from the windows in most-recently-used order: 0 is the
// active window, 1 the previous one.
//   windows: [{id, caption, icon, minimized, ids, order}], ids being the
//            desktop file id and the window class, and order the place among
//            the windows of the same app. null: no row for this index
//   pinnedApps: ids of the apps shown first, case ignored
// Returns [{modelIndex, id, caption, icon, minimized, group}], and the sort keys.
// Rows 1..n: the stable list. Row 0: the previous window, which is also
// somewhere in the stable list.
function buildRows(windows, pinnedApps) {
    const pinned = pinnedApps.map(app => app.toLowerCase());
    const list = windows.map((w, i) => {
        if (!w) {
            return null;
        }
        const ids = w.ids.map(id => id.toLowerCase());
        const found = pinned.findIndex(app => ids.includes(app));
        return {
            modelIndex: i,
            id: w.id,
            caption: w.caption,
            icon: w.icon,
            minimized: w.minimized,
            app: w.ids.join("/"),
            order: w.order,
            rank: found === -1 ? pinned.length : found,
            // Each group gets a block of its own
            group: found === -1 ? "others" : "pinned"
        };
    }).filter(row => row);
    // Not by caption: it changes, and the windows would change places
    list.sort((a, b) => a.rank - b.rank || a.app.localeCompare(b.app) || a.order - b.order);
    const previous = list.find(row => row.modelIndex === 1) ?? list[0];
    return previous ? [Object.assign({}, previous, { group: "previous" })].concat(list) : list;
}

// Consecutive rows of the same group: [{start, rows}], start being the index of
// the first one
function groupRows(rows) {
    const result = [];
    rows.forEach((row, i) => {
        if (i === 0 || rows[i - 1].group !== row.group) {
            result.push({ start: i, rows: [] });
        }
        result[result.length - 1].rows.push(row);
    });
    return result;
}

// The row to select on opening, from KWin's index: KWin starts from the active
// window, 0, and shows the list a little later, maybe after several steps. Past
// the middle, they went backward. With three windows, two steps forward and one
// backward land on the same index: take it as backward.
function initialRow(index, count) {
    if (count === 2) {
        return index === 0 ? 1 : 0;
    }
    return index > count / 2 ? index + 1 : Math.max(0, index - 1);
}

// Where the selected row is after a rebuild. The first row stays the first one,
// and a row that is gone leaves its place to the next one.
function rowAfterRebuild(rows, selected, index) {
    const row = rows.findIndex((r, i) => r.id === selected?.id && i > 0);
    return index > 0 && row !== -1 ? row : Math.min(Math.max(0, index), rows.length - 1);
}

function clamp(value, min, max) {
    return Math.min(max, Math.max(min, value));
}

// The direction, 1 or -1, of KWin's step between two of its indexes. With two
// windows, both directions land on the same index: take it as forward.
function stepDirection(from, to, count) {
    return count > 2 && (to - from + count) % count === count - 1 ? -1 : 1;
}

// The key of a row, or "": the first row (the previous window) has none.
function keyForRow(row, keys) {
    return keys.charAt(row - 1);
}

// The row a key selects, or -1.
function rowForKey(letter, keys, rowCount) {
    const row = letter === "" ? 0 : keys.toUpperCase().indexOf(letter.toUpperCase()) + 1;
    return row > 0 && row < rowCount ? row : -1;
}
