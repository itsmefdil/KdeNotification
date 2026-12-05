import QtQuick

// A ListModel that follows an array of rows (from TaskStore) by changing only
// what changed: missing rows are removed, new rows inserted, moved rows moved,
// edited fields updated. Views keep their delegates, so scroll position, focus
// and in-progress state survive, and add/remove/move transitions can play.
//
// ListModel roles need one type each, so null/undefined become "".
ListModel {
    id: model

    property string key: "id"

    function normalize(row) {
        const out = {};
        for (const k in row)
            out[k] = (row[k] === null || row[k] === undefined) ? "" : row[k];
        return out;
    }

    function indexOfKey(value, from) {
        for (let i = from; i < count; ++i) {
            if (get(i)[key] === value)
                return i;
        }
        return -1;
    }

    function sync(rows) {
        const wanted = (rows || []).map(normalize);
        const keys = wanted.map(r => r[key]);
        for (let i = count - 1; i >= 0; --i) {
            if (keys.indexOf(get(i)[key]) < 0)
                remove(i);
        }
        for (let i = 0; i < wanted.length; ++i) {
            const row = wanted[i];
            const j = indexOfKey(row[key], i);
            if (j < 0) {
                insert(i, row);
                continue;
            }
            if (j !== i)
                move(j, i, 1);
            const current = get(i);
            for (const k in row) {
                if (current[k] !== row[k])
                    setProperty(i, k, row[k]);
            }
        }
    }

    // Keys in model order, e.g. to save the order after a drag.
    function keys() {
        const out = [];
        for (let i = 0; i < count; ++i)
            out.push(get(i)[key]);
        return out;
    }
}
