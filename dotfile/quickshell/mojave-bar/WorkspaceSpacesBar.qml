import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: root

    required property var screenModel
    screen: screenModel

    readonly property string screenName: screenModel?.name ?? ""
    readonly property real screenLogicalWidth: Math.max(1, screenModel?.width ?? 1920)
    property bool isOpen: false
    readonly property bool hoveredInside: barHover.hovered

    signal closedByUser()

    readonly property var workspacesModel: {
        const _rev = NiriState.stateRevision;
        return NiriState.workspacesForOutput(screenName);
    }

    readonly property int cardWidth: 204
    readonly property int cardHeight: 115

    anchors {
        top: true
        left: true
        right: true
    }

    // Niri automatically places exclusiveZone: 0 below mojave:menubar's exclusiveZone: 30
    margins.top: 0
    implicitHeight: 162
    exclusiveZone: 0
    color: "transparent"
    visible: isOpen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "mojave:spacesbar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    BackgroundEffect.blurRegion: (visible && Theme.effectsEnabled) ? spacesBlurReg : null

    Region {
        id: spacesBlurReg
        x: 0
        y: 0
        width: root.width
        height: root.height
        radius: 0
    }

    function open() {
        isOpen = true;
    }

    function close() {
        if (!isOpen)
            return;
        isOpen = false;
        closedByUser();
    }

    function toggle() {
        if (isOpen)
            close();
        else
            open();
    }

    function appIconFor(appId) {
        if (!appId)
            return Quickshell.iconPath("application-x-executable");
        const entry = DesktopEntries.heuristicLookup(appId);
        if (entry && entry.icon)
            return Quickshell.iconPath(entry.icon, "application-x-executable");
        return Quickshell.iconPath(appId.toLowerCase(), "application-x-executable");
    }

    function windowColorFor(appId) {
        const low = (appId || "").toLowerCase();
        if (low === "kitty" || low === "foot" || low === "alacritty" || low === "wezterm")
            return "#12151C";
        if (low.indexOf("firefox") !== -1 || low.indexOf("chrome") !== -1)
            return "#1E222A";
        if (low.indexOf("telegram") !== -1)
            return "#17212B";
        if (low.indexOf("nautilus") !== -1)
            return "#24262B";
        return Theme.isDark ? "#1B1E26" : "#F2F3F5";
    }

    Rectangle {
        id: barSurface
        anchors.fill: parent
        color: Theme.spacesBarBg

        HoverHandler {
            id: barHover
        }

        WheelHandler {
            onWheel: event => {
                if (event.angleDelta.y > 0)
                    NiriState.runAction(["focus-workspace-up"]);
                else if (event.angleDelta.y < 0)
                    NiriState.runAction(["focus-workspace-down"]);
            }
        }

        // Bottom 1px hairline separator
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.menuBorder
        }

        // Centered horizontal scrollable strip of desktop Space cards
        Flickable {
            id: stripFlick
            anchors.left: parent.left
            anchors.right: addSpaceBtn.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.leftMargin: 28
            anchors.rightMargin: 14
            contentWidth: Math.max(width, cardsRow.implicitWidth)
            contentHeight: height
            clip: true

            Row {
                id: cardsRow
                anchors.centerIn: parent
                spacing: 18

                Repeater {
                    model: root.workspacesModel

                    delegate: Column {
                        id: spaceCol
                        required property var modelData
                        readonly property bool isActive: !!modelData.is_active
                        readonly property bool isUrgent: !!modelData.is_urgent
                        readonly property var winEntries: {
                            const _rev = NiriState.stateRevision;
                            return NiriState.windowsForWorkspace(modelData.id);
                        }

                        spacing: 6

                        Item {
                            width: root.cardWidth
                            height: root.cardHeight

                            ClippingRectangle {
                                id: desktopFrame
                                anchors.fill: parent
                                radius: 4
                                color: Theme.isDark ? "#18202C" : "#6D93BE"
                                border.width: spaceCol.isActive ? 2 : (cardHover.hovered ? 2 : 1)
                                border.color: {
                                    if (spaceCol.isUrgent)
                                        return Theme.urgentColor;
                                    if (spaceCol.isActive)
                                        return "#FFFFFF";
                                    if (cardHover.hovered)
                                        return Qt.rgba(1.0, 1.0, 1.0, 0.72);
                                    return Qt.rgba(1.0, 1.0, 1.0, 0.22);
                                }

                                HoverHandler {
                                    id: cardHover
                                }

                                // Real desktop wallpaper backdrop
                                Image {
                                    anchors.fill: parent
                                    anchors.margins: desktopFrame.border.width
                                    source: SystemState.wallpaperPath ? ("file://" + SystemState.wallpaperPath) : ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                    smooth: true
                                }

                                // Subtle vignette for crisp window contrast
                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: desktopFrame.border.width
                                    color: Qt.rgba(0, 0, 0, 0.12)
                                }

                                // Miniature top menu bar strip inside preview
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: desktopFrame.border.width
                                    height: 4
                                    color: Theme.isDark ? Qt.rgba(0.14, 0.14, 0.15, 0.86) : Qt.rgba(0.95, 0.95, 0.96, 0.86)
                                }

                                // Click background to switch to this Space
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        NiriState.focusWorkspace(root.screenName, spaceCol.modelData.idx);
                                        root.close();
                                    }
                                }

                                // Proportional miniature Mojave windows inside this Space
                                Row {
                                    visible: spaceCol.winEntries.length > 0
                                    anchors.fill: parent
                                    anchors.topMargin: 8
                                    anchors.bottomMargin: 6
                                    anchors.leftMargin: 6
                                    anchors.rightMargin: 6
                                    spacing: 4

                                    Repeater {
                                        model: spaceCol.winEntries.slice(0, 4)

                                        delegate: Item {
                                            id: winSlot
                                            required property var modelData
                                            readonly property int winCount: Math.min(4, spaceCol.winEntries.length)
                                            readonly property real rawW: modelData.layout?.window_size ? modelData.layout.window_size[0] : 0
                                            readonly property real propShare: rawW > 0 ? Math.max(0.28, Math.min(1.0, rawW / root.screenLogicalWidth)) : (1.0 / winCount)
                                            readonly property real evenShare: (parent.width - (winCount - 1) * 4) / winCount

                                            width: winCount === 1
                                                ? Math.max(46, Math.round(parent.width * propShare))
                                                : Math.max(28, Math.floor(evenShare))
                                            height: parent.height

                                            ClippingRectangle {
                                                anchors.fill: parent
                                                radius: 3
                                                color: root.windowColorFor(winSlot.modelData.app_id)
                                                border.width: 1
                                                border.color: winSlot.modelData.is_focused
                                                    ? Theme.accent
                                                    : (winHover.hovered ? Qt.rgba(1, 1, 1, 0.65) : Qt.rgba(1, 1, 1, 0.24))

                                                HoverHandler {
                                                    id: winHover
                                                }

                                                // Miniature macOS Mojave window chrome
                                                Column {
                                                    anchors.fill: parent
                                                    spacing: 0

                                                    // Titlebar with traffic lights & window title
                                                    Rectangle {
                                                        width: parent.width
                                                        height: 12
                                                        color: Theme.isDark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.06)

                                                        Row {
                                                            anchors.left: parent.left
                                                            anchors.leftMargin: 4
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            spacing: 2

                                                            Rectangle { width: 4; height: 4; radius: 2; color: winSlot.modelData.is_focused ? "#FF5F57" : Qt.rgba(1,1,1,0.25) }
                                                            Rectangle { width: 4; height: 4; radius: 2; color: winSlot.modelData.is_focused ? "#FEBC2E" : Qt.rgba(1,1,1,0.25) }
                                                            Rectangle { width: 4; height: 4; radius: 2; color: winSlot.modelData.is_focused ? "#28C840" : Qt.rgba(1,1,1,0.25) }
                                                        }

                                                        Text {
                                                            anchors.left: parent.left
                                                            anchors.leftMargin: 24
                                                            anchors.right: parent.right
                                                            anchors.rightMargin: 4
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            elide: Text.ElideRight
                                                            text: NiriState.friendlyAppName(winSlot.modelData)
                                                            font.family: Theme.fontFamily
                                                            font.pixelSize: 8
                                                            font.weight: winSlot.modelData.is_focused ? Font.DemiBold : Font.Normal
                                                            color: Qt.rgba(1, 1, 1, 0.82)
                                                        }
                                                    }

                                                    // Window body: real App Icon + concise title
                                                    Item {
                                                        width: parent.width
                                                        height: parent.height - 12

                                                        Column {
                                                            anchors.centerIn: parent
                                                            width: parent.width - 8
                                                            spacing: 3

                                                            IconImage {
                                                                anchors.horizontalCenter: parent.horizontalCenter
                                                                width: winSlot.winCount >= 3 ? 20 : 26
                                                                height: width
                                                                source: root.appIconFor(winSlot.modelData.app_id)
                                                                asynchronous: true
                                                                smooth: true
                                                                mipmap: true
                                                            }

                                                            Text {
                                                                width: parent.width
                                                                horizontalAlignment: Text.AlignHCenter
                                                                elide: Text.ElideRight
                                                                text: (winSlot.modelData.title || "").trim()
                                                                font.family: Theme.fontFamily
                                                                font.pixelSize: 8
                                                                color: Qt.rgba(1, 1, 1, 0.56)
                                                            }
                                                        }
                                                    }
                                                }

                                                Rectangle {
                                                    anchors.fill: parent
                                                    color: winHover.hovered ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    onClicked: {
                                                        NiriState.focusWindow(winSlot.modelData.id);
                                                        root.close();
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Space title below thumbnail
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: spaceCol.modelData.name ? spaceCol.modelData.name : ("Desktop " + String(spaceCol.modelData.idx))
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: spaceCol.isActive ? Font.DemiBold : Font.Normal
                            color: spaceCol.isActive ? "#FFFFFF" : Qt.rgba(1.0, 1.0, 1.0, 0.72)
                        }
                    }
                }
            }
        }

        // Far-right '+' button (macOS Mission Control Add Desktop)
        Rectangle {
            id: addSpaceBtn
            anchors.right: parent.right
            anchors.rightMargin: 22
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -8
            width: 34
            height: 34
            radius: 17
            color: addHover.hovered ? Qt.rgba(1.0, 1.0, 1.0, 0.22) : Qt.rgba(1.0, 1.0, 1.0, 0.10)
            border.width: 1
            border.color: Qt.rgba(1.0, 1.0, 1.0, 0.20)

            HoverHandler {
                id: addHover
            }

            Text {
                anchors.centerIn: parent
                text: "+"
                font.family: Theme.fontFamily
                font.pixelSize: 18
                font.weight: Font.Light
                color: "#FFFFFF"
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    NiriState.createNewWorkspace(root.screenName);
                    root.close();
                }
            }
        }
    }
}
