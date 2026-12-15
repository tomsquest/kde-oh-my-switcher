// The switcher's logic, without KWin nor UI: see tests/tst_logic.qml.
.pragma library

// The rows to show, from the windows in most-recently-used order: 0 is the
// active window, 1 the previous one.
//   windows: [{id, caption, icon, minimized, ids, order}], ids being the
//            desktop file id and the window class, and order the place among
//            the windows of the same app. null: no row for this index
//   pinned: [{app, key}], the apps shown first: an id, case ignored, and the
//           app's own letter, or ""
//   keys: the letters of the other rows, in order
// Returns [{modelIndex, id, caption, icon, minimized, group, key}], and the sort keys.
// Rows 1..n: the stable list. Row 0: the previous window, which is also
// somewhere in the stable list.
function buildRows(windows, pinned, keys) {
    const list = windows.map((w, i) => {
        if (!w) {
            return null;
        }
        const found = pinned.findIndex(item => isApp(w.ids, item.app));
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
    // Not by caption: it changes, and the windows would change places. A pinned
    // app may have windows with several ids: only by age, for its letter to stay
    // on the oldest one.
    const byApp = (a, b) => a.group === "pinned" ? 0 : a.app.localeCompare(b.app);
    list.sort((a, b) => a.rank - b.rank || byApp(a, b) || a.order - b.order);
    assignKeys(list, pinned, keys);
    const previous = list.find(row => row.modelIndex === 1) ?? list[0];
    return previous ? [Object.assign({}, previous, { group: "previous", key: "" })].concat(list) : list;
}

// Whether an app, as named in the config, is one of these ids: case ignored
function isApp(ids, app) {
    return ids.some(id => id.toLowerCase() === app.toLowerCase());
}

// Sets the key of each row, or "". The first window of a pinned app gets the
// app's own letter. The other rows never do, even when the app is closed: the
// letter would not always lead to the same app.
function assignKeys(list, pinned, keys) {
    const free = Array.from(keys).filter(key => !pinned.some(item => item.key === key));
    list.forEach((row, i) => {
        const first = i === 0 || list[i - 1].rank !== row.rank;
        row.key = (first && pinned[row.rank]?.key) || (free.shift() ?? "");
    });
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

// The letter of a Qt key code, or ""
function letterOf(key) {
    return key >= 0x41 && key <= 0x5a ? String.fromCharCode(key) : "";
}

// The row a key selects, or -1
function rowForKey(rows, key) {
    const letter = letterOf(key);
    return letter === "" ? -1 : rows.findIndex(row => row.key === letter);
}

// The pinned app a key launches when it selects no row, or undefined
function pinnedForKey(pinned, key) {
    const letter = letterOf(key);
    return letter === "" ? undefined : pinned.find(item => item.key === letter);
}

// The one of these desktop files that has this name, with or without its
// extension, case ignored, or undefined
function desktopFile(files, name) {
    const wanted = name.toLowerCase().replace(/\.desktop$/, "") + ".desktop";
    return files.find(file => file.toLowerCase() === wanted);
}
