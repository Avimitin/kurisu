pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Singleton {
    id: root

    property var workspaces: []
    property var windows: []
    property var focusedWindow: null
    property string focusedOutput: ""
    property bool inOverview: false
    property int stateRevision: 0

    readonly property string focusedAppName: friendlyAppName(focusedWindow)

    Connections {
        target: ToplevelManager.toplevels
        function onValuesChanged() {
            root.stateRevision++;
        }
    }

    function friendlyAppName(win) {
        if (!win)
            return "Desktop";

        const raw = (win.app_id || "").trim();
        const lower = raw.toLowerCase();

        const map = {
            "kitty": "Terminal",
            "foot": "Terminal",
            "alacritty": "Terminal",
            "wezterm": "Terminal",
            "com.mitchellh.ghostty": "Terminal",
            "firefox": "Firefox",
            "org.mozilla.firefox": "Firefox",
            "chromium": "Chromium",
            "google-chrome": "Chrome",
            "org.gnome.nautilus": "Files",
            "org.telegram.desktop": "Telegram",
            "com.obsproject.studio": "OBS Studio",
            "mpv": "mpv",
            "org.gnome.loupe": "Preview",
            "steam": "Steam",
            "vicinae": "Vicinae",
            "com.danklinux.dms": "System Settings",
            "dev.duxlabs.shell": "System Settings"
        };

        if (map[lower])
            return map[lower];

        if (raw.length > 0) {
            const parts = raw.split(".");
            const tail = parts[parts.length - 1];
            return tail.charAt(0).toUpperCase() + tail.slice(1);
        }

        const title = (win.title || "").trim();
        return title.length > 0 ? title : "Desktop";
    }

    function workspacesForOutput(outputName) {
        const list = [];
        for (let i = 0; i < workspaces.length; i++) {
            const ws = workspaces[i];
            if (!outputName || ws.output === outputName)
                list.push(ws);
        }
        list.sort((a, b) => a.idx - b.idx);
        return list;
    }

    function hasWindowOnWorkspace(wsId) {
        for (let i = 0; i < windows.length; i++) {
            if (windows[i].workspace_id === wsId)
                return true;
        }
        return false;
    }

    function _sortWindows(list) {
        return list.slice().sort((a, b) => {
            const pa = a.layout?.pos_in_scrolling_layout;
            const pb = b.layout?.pos_in_scrolling_layout;
            if (pa && pb) {
                if (pa[0] !== pb[0])
                    return pa[0] - pb[0];
                if (pa[1] !== pb[1])
                    return pa[1] - pb[1];
            }
            return (a.id ?? 0) - (b.id ?? 0);
        });
    }

    function windowsForWorkspace(wsId) {
        const list = [];
        for (let i = 0; i < windows.length; i++) {
            if (windows[i].workspace_id === wsId)
                list.push(windows[i]);
        }
        return _sortWindows(list);
    }

    function matchToplevelsForWorkspace(wsId) {
        const toplevels = ToplevelManager.toplevels?.values || [];
        const used = {};
        const byWinId = {};
        const sortedAll = _sortWindows(windows);

        // Pass 1: exact appId + title, or appId + substring title
        for (let i = 0; i < sortedAll.length; i++) {
            const w = sortedAll[i];
            let bestIdx = -1;
            let bestScore = 0;
            for (let j = 0; j < toplevels.length; j++) {
                if (used[j])
                    continue;
                const tl = toplevels[j];
                if (!tl || tl.appId !== w.app_id)
                    continue;
                let score = 1;
                if (w.title && tl.title) {
                    if (tl.title === w.title)
                        score = 3;
                    else if (tl.title.indexOf(w.title) !== -1 || w.title.indexOf(tl.title) !== -1)
                        score = 2;
                }
                if (score > bestScore) {
                    bestScore = score;
                    bestIdx = j;
                    if (score === 3)
                        break;
                }
            }
            if (bestIdx !== -1 && bestScore >= 2) {
                used[bestIdx] = true;
                byWinId[w.id] = toplevels[bestIdx];
            }
        }

        // Pass 2: fallback appId match for remaining windows
        for (let i = 0; i < sortedAll.length; i++) {
            const w = sortedAll[i];
            if (byWinId[w.id])
                continue;
            for (let j = 0; j < toplevels.length; j++) {
                if (used[j])
                    continue;
                const tl = toplevels[j];
                if (tl && tl.appId === w.app_id) {
                    used[j] = true;
                    byWinId[w.id] = tl;
                    break;
                }
            }
        }

        const wsWins = windowsForWorkspace(wsId);
        const result = [];
        for (let i = 0; i < wsWins.length; i++) {
            const w = wsWins[i];
            result.push({
                win: w,
                toplevel: byWinId[w.id] || null
            });
        }
        return result;
    }

    function _recomputeFocus() {
        let fw = null;
        for (let i = 0; i < windows.length; i++) {
            if (windows[i].is_focused) {
                fw = windows[i];
                break;
            }
        }
        focusedWindow = fw;

        let out = "";
        for (let i = 0; i < workspaces.length; i++) {
            if (workspaces[i].is_focused) {
                out = workspaces[i].output || "";
                break;
            }
        }
        focusedOutput = out;
        stateRevision++;
    }

    function _handleEvent(ev) {
        if (!ev || typeof ev !== "object")
            return;

        if (ev.WorkspacesChanged) {
            workspaces = ev.WorkspacesChanged.workspaces || [];
            _recomputeFocus();
        } else if (ev.WorkspaceActivated) {
            const act = ev.WorkspaceActivated;
            const targetId = act.id;
            let targetOut = "";
            for (let i = 0; i < workspaces.length; i++) {
                if (workspaces[i].id === targetId) {
                    targetOut = workspaces[i].output || "";
                    break;
                }
            }
            const next = [];
            for (let i = 0; i < workspaces.length; i++) {
                const w = Object.assign({}, workspaces[i]);
                if (w.output === targetOut)
                    w.is_active = (w.id === targetId);
                if (act.focused)
                    w.is_focused = (w.id === targetId);
                next.push(w);
            }
            workspaces = next;
            _recomputeFocus();
        } else if (ev.WindowsChanged) {
            windows = ev.WindowsChanged.windows || [];
            _recomputeFocus();
        } else if (ev.WindowOpenedOrChanged) {
            const w = ev.WindowOpenedOrChanged.window;
            if (!w)
                return;
            const next = [];
            let found = false;
            for (let i = 0; i < windows.length; i++) {
                if (windows[i].id === w.id) {
                    next.push(w);
                    found = true;
                } else {
                    const copy = Object.assign({}, windows[i]);
                    if (w.is_focused)
                        copy.is_focused = false;
                    next.push(copy);
                }
            }
            if (!found)
                next.push(w);
            windows = next;
            _recomputeFocus();
        } else if (ev.WindowClosed) {
            const cid = ev.WindowClosed.id;
            windows = windows.filter(w => w.id !== cid);
            _recomputeFocus();
        } else if (ev.WindowFocusChanged) {
            const fid = ev.WindowFocusChanged.id;
            const next = [];
            for (let i = 0; i < windows.length; i++) {
                const copy = Object.assign({}, windows[i]);
                copy.is_focused = (fid !== null && fid !== undefined && copy.id === fid);
                next.push(copy);
            }
            windows = next;
            _recomputeFocus();
        } else if (ev.OverviewOpenedOrClosed) {
            inOverview = !!ev.OverviewOpenedOrClosed.is_open;
            stateRevision++;
        }
    }

    function runAction(args) {
        Quickshell.execDetached(["niri", "msg", "action"].concat(args));
    }

    function focusWindow(winId) {
        if (winId === null || winId === undefined)
            return;
        runAction(["focus-window", "--id", String(winId)]);
    }

    function focusWorkspace(outputName, idx) {
        if (outputName && outputName !== focusedOutput) {
            const safeOut = outputName.replace(/'/g, "'\\''");
            Quickshell.execDetached([
                "sh",
                "-c",
                "niri msg action focus-monitor '" + safeOut + "' && niri msg action focus-workspace " + String(idx)
            ]);
        } else {
            runAction(["focus-workspace", String(idx)]);
        }
    }

    function createNewWorkspace(outputName) {
        const wsList = workspacesForOutput(outputName);
        let targetIdx = wsList.length > 0 ? wsList[wsList.length - 1].idx : 1;
        if (wsList.length > 0 && hasWindowOnWorkspace(wsList[wsList.length - 1].id))
            targetIdx = wsList[wsList.length - 1].idx + 1;
        focusWorkspace(outputName, targetIdx);
    }

    Process {
        id: eventStream
        command: ["niri", "msg", "-j", "event-stream"]
        running: true

        stdout: SplitParser {
            onRead: line => {
                const trimmed = line.trim();
                if (!trimmed)
                    return;
                try {
                    root._handleEvent(JSON.parse(trimmed));
                } catch (e) {
                    // Ignore partial or non-JSON diagnostic lines
                }
            }
        }

        onExited: (exitCode, exitStatus) => {
            restartTimer.start();
        }
    }

    Timer {
        id: restartTimer
        interval: 1500
        repeat: false
        onTriggered: {
            if (!eventStream.running)
                eventStream.running = true;
        }
    }
}
