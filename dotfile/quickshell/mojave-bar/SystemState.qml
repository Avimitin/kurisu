pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire

Singleton {
    id: root

    property bool isDark: true
    property bool dndEnabled: false
    property bool calendarOpen: false
    property bool showBatteryPercent: true
    property string wallpaperPath: ""

    // Power profile & Niri compositor effects state
    property string powerProfile: "balanced"
    property string lastActivePowerProfile: "balanced"
    property bool niriEffectsEnabled: true
    property string platformProfile: ""
    property string cpuEpp: ""
    readonly property bool powerSaverActive: powerProfile === "power-saver"
    readonly property string powerProfileLabel: {
        if (powerProfile === "power-saver")
            return "Power Saver";
        if (powerProfile === "performance")
            return "Performance";
        return "Balanced";
    }
    readonly property string powerProfileScript: Qt.resolvedUrl("power-profile.sh").toString().replace(/^file:\/\//, "")

    // Network state
    property string networkType: "offline"
    property string networkName: ""
    property bool ethernetConnected: false
    property string ethernetName: ""
    property bool wifiEnabled: true
    property bool wifiConnected: false
    property string wifiSsid: ""
    property var wifiNetworks: []
    property bool wifiScanning: false

    // Battery telemetry
    readonly property bool hasBattery: {
        const dev = UPower.displayDevice;
        return !!dev && dev.ready && dev.isPresent && dev.isLaptopBattery;
    }
    readonly property int batteryPercent: {
        const dev = UPower.displayDevice;
        if (!dev || !dev.ready)
            return 100;
        const pct = dev.percentage;
        return Math.max(0, Math.min(100, Math.round(pct <= 1.0 ? pct * 100 : pct)));
    }
    readonly property bool batteryCharging: {
        const dev = UPower.displayDevice;
        if (!dev || !dev.ready)
            return false;
        return dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged;
    }
    readonly property bool batteryPluggedIn: {
        const dev = UPower.displayDevice;
        if (!dev || !dev.ready)
            return true;
        return dev.state === UPowerDeviceState.Charging
            || dev.state === UPowerDeviceState.FullyCharged
            || dev.state === UPowerDeviceState.PendingCharge;
    }
    readonly property string batteryStateText: {
        const dev = UPower.displayDevice;
        if (!dev || !dev.ready)
            return "Unknown";
        switch (dev.state) {
        case UPowerDeviceState.Charging:
            return "Charging";
        case UPowerDeviceState.Discharging:
            return "On Battery";
        case UPowerDeviceState.FullyCharged:
            return "Fully Charged";
        case UPowerDeviceState.PendingCharge:
            return "Connected (Not Charging)";
        case UPowerDeviceState.PendingDischarge:
            return "Discharging";
        case UPowerDeviceState.Empty:
            return "Empty";
        default:
            return "On Power";
        }
    }
    readonly property real batteryEnergy: UPower.displayDevice?.energy ?? 0
    readonly property real batteryEnergyCapacity: UPower.displayDevice?.energyCapacity ?? 0
    readonly property real batteryRate: Math.abs(UPower.displayDevice?.changeRate ?? 0)
    readonly property string batteryTimeRemainingText: {
        const dev = UPower.displayDevice;
        if (!dev || !dev.ready)
            return "";
        const secs = dev.state === UPowerDeviceState.Charging ? (dev.timeToFull ?? 0) : (dev.timeToEmpty ?? 0);
        if (secs <= 60)
            return "";
        const totalMin = Math.round(secs / 60);
        const hrs = Math.floor(totalMin / 60);
        const mins = totalMin % 60;
        if (hrs > 0)
            return String(hrs) + "h " + String(mins) + "m";
        return String(mins) + "m";
    }

    // PipeWire Audio
    readonly property var defaultSink: Pipewire.defaultAudioSink
    readonly property var defaultSource: Pipewire.defaultAudioSource
    readonly property var outputDevices: {
        const all = Pipewire.nodes.values || [];
        const res = [];
        for (let i = 0; i < all.length; i++) {
            const n = all[i];
            if (n && n.audio && n.isSink && !n.isStream)
                res.push(n);
        }
        return res;
    }
    readonly property int volumePercent: {
        const s = defaultSink;
        if (!s || !s.audio)
            return 0;
        return Math.max(0, Math.min(100, Math.round((s.audio.volume ?? 0) * 100)));
    }
    readonly property bool audioMuted: defaultSink?.audio?.muted ?? false
    readonly property int sourceVolumePercent: {
        const s = defaultSource;
        if (!s || !s.audio)
            return 0;
        return Math.max(0, Math.min(100, Math.round((s.audio.volume ?? 0) * 100)));
    }
    readonly property bool sourceMuted: defaultSource?.audio?.muted ?? false

    PwObjectTracker {
        objects: {
            const all = Pipewire.nodes.values || [];
            const list = [];
            for (let i = 0; i < all.length; i++) {
                const n = all[i];
                if (n && n.audio && !n.isStream)
                    list.push(n);
            }
            if (root.defaultSink && list.indexOf(root.defaultSink) === -1)
                list.push(root.defaultSink);
            if (root.defaultSource && list.indexOf(root.defaultSource) === -1)
                list.push(root.defaultSource);
            return list;
        }
    }

    function nodeLabel(node) {
        if (!node)
            return "Audio Device";
        if (node.properties && node.properties["node.description"])
            return node.properties["node.description"];
        if (node.description)
            return node.description;
        if (node.nickname)
            return node.nickname;
        return node.name || "Audio Device";
    }

    function setDefaultSink(node) {
        if (node)
            Pipewire.preferredDefaultAudioSink = node;
    }

    function setSinkVolume(pct) {
        const clamped = Math.max(0, Math.min(100, Math.round(pct)));
        if (defaultSink && defaultSink.audio) {
            defaultSink.audio.muted = false;
            defaultSink.audio.volume = clamped / 100.0;
        } else {
            Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", String(clamped) + "%"]);
        }
    }

    function setSourceVolume(pct) {
        const clamped = Math.max(0, Math.min(100, Math.round(pct)));
        if (defaultSource && defaultSource.audio) {
            defaultSource.audio.muted = false;
            defaultSource.audio.volume = clamped / 100.0;
        } else {
            Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", String(clamped) + "%"]);
        }
    }

    function stepVolume(deltaPercent) {
        if (deltaPercent > 0)
            Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", String(deltaPercent) + "%+"]);
        else
            Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", String(-deltaPercent) + "%-"]);
    }

    function toggleMute() {
        if (defaultSink && defaultSink.audio)
            defaultSink.audio.muted = !defaultSink.audio.muted;
        else
            Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
    }

    function toggleSourceMute() {
        if (defaultSource && defaultSource.audio)
            defaultSource.audio.muted = !defaultSource.audio.muted;
        else
            Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]);
    }

    // Clock
    readonly property date clockDate: systemClock.date
    readonly property string clockText: Qt.formatDateTime(systemClock.date, "ddd MMM d  HH:mm")
    readonly property string secondsClockText: Qt.formatDateTime(systemClock.date, "HH:mm:ss")
    readonly property string fullDateText: Qt.formatDateTime(systemClock.date, "dddd, MMMM d, yyyy")

    SystemClock {
        id: systemClock
        precision: root.calendarOpen ? SystemClock.Seconds : SystemClock.Minutes
    }

    function dmsCall(args) {
        Quickshell.execDetached(["dms", "ipc", "call"].concat(args));
    }

    function spawn(cmd) {
        Quickshell.execDetached(cmd);
    }

    function toggleTheme() {
        dmsCall(["theme", "toggle"]);
        themeRefreshTimer.start();
    }

    function toggleDnd() {
        dmsCall(["notifications", "toggleDoNotDisturb"]);
        dndRefreshTimer.start();
    }

    function refreshWifiList() {
        if (!wifiListProbe.running)
            wifiListProbe.running = true;
        if (!wifiRadioProbe.running)
            wifiRadioProbe.running = true;
    }

    function rescanWifi() {
        if (wifiScanning)
            return;
        wifiScanning = true;
        wifiRescanProc.running = true;
    }

    function toggleWifiRadio() {
        const nextState = wifiEnabled ? "off" : "on";
        wifiEnabled = !wifiEnabled;
        Quickshell.execDetached(["nmcli", "radio", "wifi", nextState]);
        netRefreshTimer.start();
    }

    function connectWifi(ssid) {
        if (!ssid)
            return;
        Quickshell.execDetached(["nmcli", "dev", "wifi", "connect", ssid]);
        netRefreshTimer.start();
    }

    function _applyPowerStatusLine(line) {
        const trimmed = line.trim();
        if (!trimmed)
            return;
        try {
            const data = JSON.parse(trimmed);
            if (typeof data.profile === "string" && data.profile.length > 0) {
                root.powerProfile = data.profile;
                if (data.profile !== "power-saver")
                    root.lastActivePowerProfile = data.profile;
            }
            if (typeof data.effects === "boolean")
                root.niriEffectsEnabled = data.effects;
            if (typeof data.platform === "string")
                root.platformProfile = data.platform;
            if (typeof data.epp === "string")
                root.cpuEpp = data.epp;
        } catch (e) {
            // Ignore malformed status lines
        }
    }

    function setPowerProfile(profile) {
        if (profile !== "power-saver" && profile !== "balanced" && profile !== "performance")
            return;
        root.powerProfile = profile;
        root.niriEffectsEnabled = (profile !== "power-saver");
        if (profile !== "power-saver")
            root.lastActivePowerProfile = profile;
        powerProfileSetter.running = false;
        powerProfileSetter.command = ["bash", root.powerProfileScript, "set", profile];
        powerProfileSetter.running = true;
    }

    function togglePowerSaver() {
        if (root.powerProfile === "power-saver") {
            const target = (root.lastActivePowerProfile === "performance") ? "performance" : "balanced";
            setPowerProfile(target);
        } else {
            setPowerProfile("power-saver");
        }
    }

    function cyclePowerProfile() {
        if (root.powerProfile === "balanced")
            setPowerProfile("power-saver");
        else if (root.powerProfile === "power-saver")
            setPowerProfile("performance");
        else
            setPowerProfile("balanced");
    }

    function pollAll() {
        if (!themeProbe.running)
            themeProbe.running = true;
        if (!dndProbe.running)
            dndProbe.running = true;
        if (!netProbe.running)
            netProbe.running = true;
        if (!wifiRadioProbe.running)
            wifiRadioProbe.running = true;
        if (!wallpaperProbe.running)
            wallpaperProbe.running = true;
        if (!powerProfileProbe.running && !powerProfileSetter.running)
            powerProfileProbe.running = true;
    }

    Process {
        id: powerProfileProbe
        command: ["bash", root.powerProfileScript, "status"]
        running: true
        stdout: SplitParser {
            onRead: line => root._applyPowerStatusLine(line)
        }
    }

    Process {
        id: powerProfileSetter
        running: false
        stdout: SplitParser {
            onRead: line => root._applyPowerStatusLine(line)
        }
    }

    Process {
        id: wallpaperProbe
        command: ["python3", "-c", "import json, os; p=os.path.expanduser('~/.local/state/DankMaterialShell/session.json'); print(json.load(open(p)).get('wallpaperPath','')) if os.path.exists(p) else None"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const v = line.trim();
                if (v.length > 0 && v !== root.wallpaperPath)
                    root.wallpaperPath = v;
            }
        }
    }

    Process {
        id: themeProbe
        command: ["dms", "ipc", "call", "theme", "getMode"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const v = line.trim().toLowerCase();
                if (v === "dark")
                    root.isDark = true;
                else if (v === "light")
                    root.isDark = false;
            }
        }
    }

    Process {
        id: dndProbe
        command: ["dms", "ipc", "call", "notifications", "getDoNotDisturb"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const v = line.trim().toLowerCase();
                if (v === "true")
                    root.dndEnabled = true;
                else if (v === "false")
                    root.dndEnabled = false;
            }
        }
    }

    Process {
        id: wifiRadioProbe
        command: ["nmcli", "radio", "wifi"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const v = line.trim().toLowerCase();
                if (v === "enabled")
                    root.wifiEnabled = true;
                else if (v === "disabled")
                    root.wifiEnabled = false;
            }
        }
    }

    Process {
        id: netProbe
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "dev"]
        running: true
        property bool _ethConn: false
        property string _ethName: ""
        property bool _wifiConn: false
        property string _wifiName: ""

        onStarted: {
            _ethConn = false;
            _ethName = "";
            _wifiConn = false;
            _wifiName = "";
        }

        stdout: SplitParser {
            onRead: line => {
                const parts = line.split(":");
                if (parts.length < 3)
                    return;
                const typ = parts[0];
                const state = parts[1];
                const conn = parts.slice(2).join(":");
                if (state === "connected") {
                    if (typ === "ethernet") {
                        netProbe._ethConn = true;
                        netProbe._ethName = conn;
                    } else if (typ === "wifi") {
                        netProbe._wifiConn = true;
                        netProbe._wifiName = conn;
                    }
                }
            }
        }

        onExited: (exitCode, exitStatus) => {
            root.ethernetConnected = netProbe._ethConn;
            root.ethernetName = netProbe._ethName;
            root.wifiConnected = netProbe._wifiConn;
            root.wifiSsid = netProbe._wifiName;
            if (netProbe._wifiConn) {
                root.networkType = "wifi";
                root.networkName = netProbe._wifiName;
            } else if (netProbe._ethConn) {
                root.networkType = "ethernet";
                root.networkName = netProbe._ethName;
            } else {
                root.networkType = "offline";
                root.networkName = "";
            }
        }
    }

    Process {
        id: wifiListProbe
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"]
        running: false
        property var _map: ({})

        onStarted: _map = ({})

        stdout: SplitParser {
            onRead: line => {
                const parts = line.split(":");
                if (parts.length < 4)
                    return;
                const inUse = parts[0].trim() === "*";
                const security = parts[parts.length - 1].trim();
                const signal = parseInt(parts[parts.length - 2].trim(), 10) || 0;
                const ssid = parts.slice(1, parts.length - 2).join(":").trim();
                if (!ssid)
                    return;
                const prev = wifiListProbe._map[ssid];
                if (!prev || inUse || (!prev.inUse && signal > prev.signal)) {
                    wifiListProbe._map[ssid] = {
                        ssid: ssid,
                        signal: signal,
                        security: security,
                        inUse: inUse
                    };
                }
            }
        }

        onExited: (exitCode, exitStatus) => {
            const arr = Object.values(wifiListProbe._map);
            arr.sort((a, b) => {
                if (a.inUse !== b.inUse)
                    return a.inUse ? -1 : 1;
                return b.signal - a.signal;
            });
            root.wifiNetworks = arr.slice(0, 16);
        }
    }

    Process {
        id: wifiRescanProc
        command: ["nmcli", "dev", "wifi", "rescan"]
        running: false
        onExited: (exitCode, exitStatus) => {
            root.wifiScanning = false;
            root.refreshWifiList();
        }
    }

    Timer {
        id: themeRefreshTimer
        interval: 250
        repeat: false
        onTriggered: {
            if (!themeProbe.running)
                themeProbe.running = true;
        }
    }

    Timer {
        id: dndRefreshTimer
        interval: 250
        repeat: false
        onTriggered: {
            if (!dndProbe.running)
                dndProbe.running = true;
        }
    }

    Timer {
        id: netRefreshTimer
        interval: 1200
        repeat: false
        onTriggered: {
            if (!netProbe.running)
                netProbe.running = true;
            root.refreshWifiList();
        }
    }

    Timer {
        interval: root.powerSaverActive ? 12000 : 4000
        repeat: true
        running: true
        onTriggered: root.pollAll()
    }
}
