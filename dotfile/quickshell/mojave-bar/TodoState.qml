pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/mojave-bar"
    readonly property string storagePath: stateDir + "/todos.json"

    property var items: []
    property string filterMode: "active"
    property bool showCountInBar: true
    property bool loaded: false
    property bool _pendingSave: false

    readonly property int totalCount: items.length
    readonly property int activeCount: {
        let count = 0;
        for (let i = 0; i < items.length; i++) {
            if (!items[i].done)
                count++;
        }
        return count;
    }
    readonly property int completedCount: {
        let count = 0;
        for (let i = 0; i < items.length; i++) {
            if (items[i].done)
                count++;
        }
        return count;
    }

    readonly property var filteredItems: {
        const list = [];
        for (let i = 0; i < items.length; i++) {
            const it = items[i];
            if (filterMode === "active" && it.done)
                continue;
            if (filterMode === "done" && !it.done)
                continue;
            list.push(it);
        }
        list.sort((a, b) => {
            const aDone = !!a.done;
            const bDone = !!b.done;
            if (aDone !== bDone)
                return aDone ? 1 : -1;
            const aPri = a.priority || 0;
            const bPri = b.priority || 0;
            if (aPri !== bPri)
                return bPri - aPri;
            return (b.createdAt || 0) - (a.createdAt || 0);
        });
        return list;
    }

    function _newId() {
        return String(Date.now()) + "-" + Math.random().toString(36).slice(2, 8);
    }

    function addItem(rawTitle, priority) {
        let title = String(rawTitle ?? "").trim();
        if (!title)
            return false;

        let pri = Number(priority) || 0;
        pri = Math.max(0, Math.min(3, Math.round(pri)));

        if (pri === 0) {
            if (title.startsWith("!!! ")) {
                pri = 3;
                title = title.slice(4).trim();
            } else if (title.startsWith("!! ")) {
                pri = 2;
                title = title.slice(3).trim();
            } else if (title.startsWith("! ")) {
                pri = 1;
                title = title.slice(2).trim();
            }
        }

        if (!title)
            return false;

        const entry = {
            id: _newId(),
            title: title,
            done: false,
            priority: pri,
            createdAt: Date.now()
        };

        items = [entry].concat(items);
        if (filterMode === "done")
            filterMode = "active";
        _save();
        return true;
    }

    function toggleItem(id) {
        let changed = false;
        const next = items.map(it => {
            if (it.id !== id)
                return it;
            changed = true;
            return {
                id: it.id,
                title: it.title,
                done: !it.done,
                priority: it.priority || 0,
                createdAt: it.createdAt || 0
            };
        });
        if (!changed)
            return;
        items = next;
        _save();
    }

    function updateTitle(id, rawTitle) {
        const title = String(rawTitle ?? "").trim();
        if (!title)
            return;
        let changed = false;
        const next = items.map(it => {
            if (it.id !== id)
                return it;
            if (it.title === title)
                return it;
            changed = true;
            return {
                id: it.id,
                title: title,
                done: !!it.done,
                priority: it.priority || 0,
                createdAt: it.createdAt || 0
            };
        });
        if (!changed)
            return;
        items = next;
        _save();
    }

    function cyclePriority(id) {
        let changed = false;
        const next = items.map(it => {
            if (it.id !== id)
                return it;
            changed = true;
            return {
                id: it.id,
                title: it.title,
                done: !!it.done,
                priority: ((it.priority || 0) + 1) % 4,
                createdAt: it.createdAt || 0
            };
        });
        if (!changed)
            return;
        items = next;
        _save();
    }

    function removeItem(id) {
        const next = items.filter(it => it.id !== id);
        if (next.length === items.length)
            return;
        items = next;
        _save();
    }

    function clearCompleted() {
        const next = items.filter(it => !it.done);
        if (next.length === items.length)
            return;
        items = next;
        _save();
    }

    function setFilterMode(mode) {
        if (mode !== "active" && mode !== "done" && mode !== "all")
            return;
        if (filterMode === mode)
            return;
        filterMode = mode;
        _save();
    }

    function toggleShowCountInBar() {
        showCountInBar = !showCountInBar;
        _save();
    }

    function _save() {
        if (ensureDirProc.running) {
            _pendingSave = true;
            return;
        }
        _writeNow();
    }

    function _writeNow() {
        const payload = {
            version: 1,
            showCountInBar: root.showCountInBar,
            filterMode: root.filterMode,
            items: root.items
        };
        todoFile.setText(JSON.stringify(payload, null, 2) + "\n");
    }

    Process {
        id: ensureDirProc
        command: ["mkdir", "-p", root.stateDir]
        running: true
        onExited: (exitCode, exitStatus) => {
            if (root._pendingSave) {
                root._pendingSave = false;
                root._writeNow();
            }
        }
    }

    FileView {
        id: todoFile
        path: root.storagePath
        printErrors: false
        atomicWrites: true

        onLoaded: {
            try {
                const raw = todoFile.text();
                if (raw && raw.trim().length > 0) {
                    const data = JSON.parse(raw);
                    if (typeof data.showCountInBar === "boolean")
                        root.showCountInBar = data.showCountInBar;
                    if (data.filterMode === "active" || data.filterMode === "done" || data.filterMode === "all")
                        root.filterMode = data.filterMode;
                    if (Array.isArray(data.items)) {
                        const validated = [];
                        for (let i = 0; i < data.items.length; i++) {
                            const it = data.items[i];
                            if (!it || typeof it !== "object")
                                continue;
                            const title = String(it.title ?? "").trim();
                            if (!title)
                                continue;
                            const id = String(it.id ?? "").trim() || root._newId();
                            const pri = Math.max(0, Math.min(3, Math.round(Number(it.priority) || 0)));
                            const created = Number(it.createdAt) || Date.now();
                            validated.push({
                                id: id,
                                title: title,
                                done: !!it.done,
                                priority: pri,
                                createdAt: created
                            });
                        }
                        root.items = validated;
                    }
                }
            } catch (e) {
                // Ignore malformed state and keep defaults
            }
            root.loaded = true;
        }

        onLoadFailed: error => {
            root.loaded = true;
        }
    }
}
