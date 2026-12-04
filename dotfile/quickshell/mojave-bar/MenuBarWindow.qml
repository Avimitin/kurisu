import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray

PanelWindow {
    id: barWindow

    required property var modelData
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "mojave:menubar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    property string activePopupId: ""
    property bool spacesHovered: false

    readonly property string screenName: screen?.name ?? ""
    readonly property var screenWorkspaces: {
        const _rev = NiriState.stateRevision;
        return NiriState.workspacesForOutput(screenName);
    }

    function openSpacesBar() {
        closeAllPopups("spaces");
        spacesBar.open();
    }

    function closeSpacesBar() {
        spacesBar.close();
    }

    function toggleSpacesBar() {
        if (spacesBar.isOpen)
            spacesBar.close();
        else
            openSpacesBar();
    }

    BackgroundEffect.blurRegion: Theme.effectsEnabled ? barBlurRegion : null

    Region {
        id: barBlurRegion
        x: 0
        y: 0
        width: barWindow.width
        height: barWindow.height
        radius: 0
    }

    function closeAllPopups(exceptId) {
        if (exceptId !== "power" && menuPopup.visible)
            menuPopup.closeMenu();
        if (exceptId !== "tray" && trayPopover.visible)
            trayPopover.closePopover();
        if (exceptId !== "network" && networkPopover.visible)
            networkPopover.closePopover();
        if (exceptId !== "sound" && soundPopover.visible)
            soundPopover.closePopover();
        if (exceptId !== "battery" && batteryPopover.visible)
            batteryPopover.closePopover();
        if (exceptId !== "calendar" && calendarPopover.visible)
            calendarPopover.closePopover();
        if (exceptId !== "todo" && todoPopover.visible)
            todoPopover.closePopover();
        if (exceptId !== "spaces")
            spacesBar.close();
    }

    function toggleMenuPopup(menuId, triggerItem, alignRight) {
        if (activePopupId === menuId && menuPopup.visible) {
            menuPopup.closeMenu();
            return;
        }
        closeAllPopups(menuId);
        const pos = triggerItem.mapToItem(barContent, 0, 0);
        activePopupId = menuId;
        menuPopup.openMenu(menuId, pos.x, buildMenuModel(menuId), !!alignRight);
    }

    function toggleStatusPopover(popupId, popObj, triggerItem) {
        if (activePopupId === popupId && popObj.visible) {
            popObj.closePopover();
            return;
        }
        closeAllPopups(popupId);
        const pos = triggerItem.mapToItem(barContent, 0, 0);
        activePopupId = popupId;
        popObj.openAt(pos.x);
    }

    function toggleTodoPopover() {
        toggleStatusPopover("todo", todoPopover, todoBtn);
    }

    function toggleTrayPopover(trayItem, triggerItem) {
        const trayId = "tray:" + (trayItem?.id ?? "");
        if (activePopupId === trayId && trayPopover.visible) {
            trayPopover.closePopover();
            return;
        }
        closeAllPopups("tray");
        const pos = triggerItem.mapToItem(barContent, 0, 0);
        activePopupId = trayId;
        trayPopover.openForItem(trayItem, pos.x);
    }

    function scheduleSpacesBarClose() {
        wsHoverCloseTimer.restart();
    }

    function cancelSpacesBarClose() {
        wsHoverCloseTimer.stop();
    }

    function buildMenuModel(menuId) {
        if (menuId === "power") {
            return [
                { label: "About & System Settings…", action: () => SystemState.dmsCall(["settings", "toggle"]) },
                {
                    label: SystemState.isDark ? "Switch to Light Appearance" : "Switch to Dark Appearance",
                    action: () => SystemState.toggleTheme()
                },
                { label: "Activity Monitor", action: () => SystemState.dmsCall(["processlist", "toggle"]) },
                { label: "Clipboard History", action: () => SystemState.dmsCall(["clipboard", "toggle"]) },
                { type: "separator" },
                { label: "Lock Screen", shortcut: "Mod+Shift+P", action: () => SystemState.dmsCall(["lock", "lock"]) },
                { label: "Sleep", action: () => SystemState.spawn(["systemctl", "suspend"]) },
                { label: "Restart…", action: () => SystemState.dmsCall(["powermenu", "toggle"]) },
                { label: "Shut Down…", action: () => SystemState.dmsCall(["powermenu", "toggle"]) },
                { type: "separator" },
                { label: "Log Out…", shortcut: "Mod+Shift+E", action: () => NiriState.runAction(["quit"]) }
            ];
        }
        return [];
    }

    Timer {
        id: wsHoverCloseTimer
        interval: 350
        repeat: false
        onTriggered: {
            if (!barWindow.spacesHovered && !spacesBar.hoveredInside)
                spacesBar.close();
        }
    }

    WorkspaceSpacesBar {
        id: spacesBar
        screenModel: barWindow.modelData
        onHoveredInsideChanged: {
            if (hoveredInside)
                barWindow.cancelSpacesBarClose();
            else
                barWindow.scheduleSpacesBarClose();
        }
    }

    MojaveMenuPopup {
        id: menuPopup
        parentWindow: barWindow
        onMenuClosed: {
            if (barWindow.activePopupId === "power")
                barWindow.activePopupId = "";
        }
    }

    MojaveTrayPopover {
        id: trayPopover
        parentWindow: barWindow
        onPopoverClosed: {
            if (barWindow.activePopupId.startsWith("tray:"))
                barWindow.activePopupId = "";
        }
    }

    NetworkPopover {
        id: networkPopover
        parentWindow: barWindow
        onPopoverClosed: {
            if (barWindow.activePopupId === "network")
                barWindow.activePopupId = "";
        }
    }

    SoundPopover {
        id: soundPopover
        parentWindow: barWindow
        onPopoverClosed: {
            if (barWindow.activePopupId === "sound")
                barWindow.activePopupId = "";
        }
    }

    BatteryPopover {
        id: batteryPopover
        parentWindow: barWindow
        onPopoverClosed: {
            if (barWindow.activePopupId === "battery")
                barWindow.activePopupId = "";
        }
    }

    CalendarPopover {
        id: calendarPopover
        parentWindow: barWindow
        onPopoverClosed: {
            if (barWindow.activePopupId === "calendar")
                barWindow.activePopupId = "";
        }
    }

    TodoPopover {
        id: todoPopover
        parentWindow: barWindow
        onPopoverClosed: {
            if (barWindow.activePopupId === "todo")
                barWindow.activePopupId = "";
        }
    }

    // Main Menu Bar Surface
    Rectangle {
        id: barContent
        anchors.fill: parent
        color: Theme.barBg

        // Bottom 1px hairline separator
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.barBorder
        }

        // Left: Background-less GNOME-style workspace switcher only
        Item {
            id: spacesContainer
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: spacesRow.implicitWidth + 10

            MouseArea {
                id: spacesContainerHover
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onEntered: {
                    barWindow.spacesHovered = true;
                    barWindow.cancelSpacesBarClose();
                    if (barWindow.activePopupId === "")
                        barWindow.openSpacesBar();
                }
                onExited: {
                    barWindow.spacesHovered = false;
                    barWindow.scheduleSpacesBarClose();
                }
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton)
                        NiriState.runAction(["toggle-overview"]);
                    else
                        barWindow.toggleSpacesBar();
                }
                onWheel: wheel => {
                    if (wheel.angleDelta.y > 0)
                        NiriState.runAction(["focus-workspace-up"]);
                    else if (wheel.angleDelta.y < 0)
                        NiriState.runAction(["focus-workspace-down"]);
                }
            }

            Row {
                id: spacesRow
                anchors.centerIn: parent
                spacing: 6

                Repeater {
                    model: barWindow.screenWorkspaces

                    delegate: Item {
                        required property var modelData
                        readonly property bool isActive: !!modelData.is_active
                        readonly property bool isUrgent: !!modelData.is_urgent
                        readonly property bool hasWin: {
                            const _r = NiriState.stateRevision;
                            return NiriState.hasWindowOnWorkspace(modelData.id);
                        }

                        width: isActive ? 24 : 7
                        height: Theme.barHeight

                        Behavior on width {
                            enabled: Theme.effectsEnabled
                            NumberAnimation {
                                duration: 160
                                easing.type: Easing.OutCubic
                            }
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: isActive ? 24 : 7
                            height: 7
                            radius: 3.5
                            color: {
                                if (isUrgent)
                                    return Theme.urgentColor;
                                if (isActive)
                                    return Theme.spaceDotActive;
                                if (dotMouse.containsMouse)
                                    return Theme.label;
                                if (hasWin)
                                    return Theme.spaceDotOccupied;
                                return Theme.spaceDotEmpty;
                            }

                            Behavior on width {
                                enabled: Theme.effectsEnabled
                                NumberAnimation {
                                    duration: 160
                                    easing.type: Easing.OutCubic
                                }
                            }

                            Behavior on color {
                                enabled: Theme.effectsEnabled
                                ColorAnimation {
                                    duration: 140
                                }
                            }
                        }

                        MouseArea {
                            id: dotMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onEntered: {
                                barWindow.spacesHovered = true;
                                barWindow.cancelSpacesBarClose();
                                if (barWindow.activePopupId === "")
                                    barWindow.openSpacesBar();
                            }
                            onExited: {
                                barWindow.spacesHovered = false;
                                barWindow.scheduleSpacesBarClose();
                            }
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) {
                                    spacesBar.close();
                                    NiriState.runAction(["toggle-overview"]);
                                } else if (isActive) {
                                    barWindow.toggleSpacesBar();
                                } else {
                                    spacesBar.close();
                                    NiriState.focusWorkspace(barWindow.screenName, modelData.idx);
                                }
                            }
                            onWheel: wheel => {
                                if (wheel.angleDelta.y > 0)
                                    NiriState.runAction(["focus-workspace-up"]);
                                else if (wheel.angleDelta.y < 0)
                                    NiriState.runAction(["focus-workspace-down"]);
                            }
                        }
                    }
                }
            }
        }

        // Right: Mojave Status Menu Extras + Power Menu (far right)
        // Authentic High Sierra / Mojave highlight: full bar height, radius 0, only when open.
        Row {
            id: rightCluster
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            spacing: 2

            // Native System Tray icons
            Row {
                height: parent.height
                spacing: 0

                Repeater {
                    model: SystemTray.items

                    delegate: Item {
                        id: traySlot
                        required property var modelData
                        readonly property bool active: barWindow.activePopupId === ("tray:" + (modelData?.id ?? ""))
                        width: 28
                        height: parent.height

                        Rectangle {
                            anchors.fill: parent
                            color: traySlot.active ? Theme.selectionBg : "transparent"
                        }

                        IconImage {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            source: modelData.icon
                            asynchronous: true
                            smooth: true
                            mipmap: true
                        }

                        MouseArea {
                            id: trayMouse
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.MiddleButton) {
                                    modelData.secondaryActivate();
                                } else if (mouse.button === Qt.LeftButton && !modelData.onlyMenu && !modelData.hasMenu) {
                                    modelData.activate();
                                } else if (modelData.hasMenu && modelData.menu) {
                                    barWindow.toggleTrayPopover(modelData, traySlot);
                                } else {
                                    modelData.activate();
                                }
                            }
                        }
                    }
                }
            }

            // Reminders / TODO list
            Item {
                id: todoBtn
                height: parent.height
                width: Math.max(28, todoRow.implicitWidth + 14)
                readonly property bool active: barWindow.activePopupId === "todo"

                Rectangle {
                    anchors.fill: parent
                    color: todoBtn.active ? Theme.selectionBg : "transparent"
                }

                Row {
                    id: todoRow
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\uf046"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.iconSize - 1
                        color: todoBtn.active ? Theme.selectionText : Theme.label
                    }

                    Text {
                        visible: TodoState.showCountInBar && TodoState.activeCount > 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: String(TodoState.activeCount)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.barFontSize - 1
                        color: todoBtn.active ? Theme.selectionText : Theme.label
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onPressed: barWindow.toggleTodoPopover()
                }
            }

            // Network status
            Item {
                id: netBtn
                height: parent.height
                width: 28
                readonly property bool active: barWindow.activePopupId === "network"

                Rectangle {
                    anchors.fill: parent
                    color: netBtn.active ? Theme.selectionBg : "transparent"
                }

                Text {
                    anchors.centerIn: parent
                    text: {
                        if (SystemState.networkType === "wifi")
                            return "\uf1eb";
                        if (SystemState.networkType === "ethernet")
                            return "\uf0e8";
                        return "\uf127";
                    }
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.iconSize
                    color: netBtn.active
                        ? Theme.selectionText
                        : (SystemState.networkType === "offline" ? Theme.labelSecondary : Theme.label)
                }

                MouseArea {
                    anchors.fill: parent
                    onPressed: barWindow.toggleStatusPopover("network", networkPopover, netBtn)
                }
            }

            // Volume status
            Item {
                id: volBtn
                height: parent.height
                width: 28
                readonly property bool active: barWindow.activePopupId === "sound"

                Rectangle {
                    anchors.fill: parent
                    color: volBtn.active ? Theme.selectionBg : "transparent"
                }

                Text {
                    anchors.centerIn: parent
                    text: {
                        if (SystemState.audioMuted || SystemState.volumePercent === 0)
                            return "\uf026";
                        if (SystemState.volumePercent <= 40)
                            return "\uf027";
                        return "\uf028";
                    }
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.iconSize
                    color: volBtn.active
                        ? Theme.selectionText
                        : (SystemState.audioMuted ? Theme.labelSecondary : Theme.label)
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.MiddleButton || mouse.button === Qt.RightButton)
                            SystemState.toggleMute();
                        else
                            barWindow.toggleStatusPopover("sound", soundPopover, volBtn);
                    }
                    onWheel: wheel => {
                        if (wheel.angleDelta.y > 0)
                            SystemState.stepVolume(5);
                        else if (wheel.angleDelta.y < 0)
                            SystemState.stepVolume(-5);
                    }
                }
            }

            // Battery status
            Item {
                id: batBtn
                visible: SystemState.hasBattery
                height: parent.height
                width: visible ? batRow.implicitWidth + 14 : 0
                readonly property bool active: barWindow.activePopupId === "battery"

                Rectangle {
                    anchors.fill: parent
                    color: batBtn.active ? Theme.selectionBg : "transparent"
                }

                Row {
                    id: batRow
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        visible: SystemState.powerProfile !== "balanced"
                        anchors.verticalCenter: parent.verticalCenter
                        text: SystemState.powerProfile === "power-saver" ? "\uf06c" : "\uf135"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.iconSize - 2
                        color: {
                            if (batBtn.active)
                                return Theme.selectionText;
                            if (SystemState.powerProfile === "power-saver")
                                return Theme.powerSaverColor;
                            return Theme.performanceColor;
                        }
                    }

                    Text {
                        visible: SystemState.showBatteryPercent
                        anchors.verticalCenter: parent.verticalCenter
                        text: String(SystemState.batteryPercent) + "%"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.barFontSize - 1
                        color: batBtn.active ? Theme.selectionText : Theme.label
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            if (SystemState.batteryCharging)
                                return "\uf0e7";
                            const p = SystemState.batteryPercent;
                            if (p >= 85)
                                return "\uf240";
                            if (p >= 60)
                                return "\uf241";
                            if (p >= 35)
                                return "\uf242";
                            if (p >= 15)
                                return "\uf243";
                            return "\uf244";
                        }
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.iconSize
                        color: batBtn.active
                            ? Theme.selectionText
                            : (SystemState.batteryPercent <= 15 && !SystemState.batteryCharging ? Theme.urgentColor : Theme.label)
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            barWindow.closeAllPopups("");
                            SystemState.togglePowerSaver();
                        } else if (mouse.button === Qt.MiddleButton) {
                            barWindow.closeAllPopups("");
                            SystemState.cyclePowerProfile();
                        } else {
                            barWindow.toggleStatusPopover("battery", batteryPopover, batBtn);
                        }
                    }
                }
            }

            // Spotlight (Vicinae)
            Item {
                height: parent.height
                width: 28

                Text {
                    anchors.centerIn: parent
                    text: "\uf002"
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.iconSize - 1
                    color: Theme.label
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        barWindow.closeAllPopups("");
                        SystemState.spawn(["vicinae", "toggle"]);
                    }
                }
            }

            // macOS Date & Time
            Item {
                id: clockBtn
                height: parent.height
                width: clockLabel.implicitWidth + 16
                readonly property bool active: barWindow.activePopupId === "calendar"

                Rectangle {
                    anchors.fill: parent
                    color: clockBtn.active ? Theme.selectionBg : "transparent"
                }

                Text {
                    id: clockLabel
                    anchors.centerIn: parent
                    text: SystemState.clockText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.barFontSize
                    font.weight: Font.Normal
                    color: clockBtn.active
                        ? Theme.selectionText
                        : (SystemState.dndEnabled ? Theme.labelSecondary : Theme.label)
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            SystemState.toggleDnd();
                        else
                            barWindow.toggleStatusPopover("calendar", calendarPopover, clockBtn);
                    }
                }
            }

            // Power & System Menu (far right)
            Item {
                id: powerBtn
                height: parent.height
                width: 30
                readonly property bool active: barWindow.activePopupId === "power"

                Rectangle {
                    anchors.fill: parent
                    color: powerBtn.active ? Theme.selectionBg : "transparent"
                }

                Text {
                    anchors.centerIn: parent
                    text: "\uf011"
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.iconSize
                    color: powerBtn.active ? Theme.selectionText : Theme.label
                }

                MouseArea {
                    anchors.fill: parent
                    onPressed: barWindow.toggleMenuPopup("power", powerBtn, true)
                }
            }
        }
    }
}
