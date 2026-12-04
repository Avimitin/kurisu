import QtQuick
import Quickshell
import Quickshell.Wayland

PopupWindow {
    id: root

    property var parentWindow: null
    property real triggerX: 0

    signal popoverClosed()

    readonly property real fixedWidth: 276
    readonly property real clampedX: Math.max(4, Math.min((parentWindow?.width ?? 1920) - fixedWidth - 4, triggerX))

    anchor.window: parentWindow
    anchor.rect: Qt.rect(Math.round(clampedX), Theme.barHeight, 1, 1)
    anchor.edges: Edges.Top | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip

    grabFocus: true
    color: "transparent"
    implicitWidth: cardClip.width
    implicitHeight: cardClip.height

    function openAt(xPos) {
        triggerX = xPos;
        SystemState.refreshWifiList();
        anchor.updateAnchor();
        visible = true;
        Qt.callLater(() => keyHandler.forceActiveFocus());
    }

    function closePopover() {
        if (!visible)
            return;
        visible = false;
        popoverClosed();
    }

    onVisibleChanged: {
        if (!visible)
            popoverClosed();
    }

    BackgroundEffect.blurRegion: (visible && Theme.effectsEnabled) ? blurReg : null

    Region {
        id: blurReg
        x: cardClip.x
        y: cardClip.y
        width: cardClip.width
        height: cardClip.height
        radius: Theme.menuRadius

        Region {
            x: 0
            y: 0
            width: cardClip.width
            height: Theme.menuRadius
            radius: 0
        }
    }

    FocusScope {
        id: keyHandler
        anchors.fill: parent
        focus: root.visible

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.closePopover();
                event.accepted = true;
            }
        }

        Item {
            id: cardClip
            width: card.width
            height: card.height - 1
            clip: true

            Rectangle {
                id: card
                y: -1
                width: root.fixedWidth
                height: mainCol.implicitHeight + 9
                topLeftRadius: 0
                topRightRadius: 0
                bottomLeftRadius: Theme.menuRadius
                bottomRightRadius: Theme.menuRadius
                color: Theme.menuBg
                border.width: 1
                border.color: Theme.menuBorder
                clip: true

                Column {
                    id: mainCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: 5
                    spacing: 0

                // Mojave Wi-Fi status line (non-interactive label)
                Item {
                    width: parent.width
                    height: Theme.menuRowHeight
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: SystemState.wifiEnabled
                            ? (SystemState.wifiScanning ? "Wi-Fi: Looking for Networks…" : (SystemState.wifiConnected ? ("Wi-Fi: Connected to " + SystemState.wifiSsid) : "Wi-Fi: On"))
                            : "Wi-Fi: Off"
                        elide: Text.ElideRight
                        width: parent.width - 38
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        color: Theme.labelDisabled
                    }
                }

                // Mojave Ethernet status line
                Item {
                    width: parent.width
                    height: Theme.menuRowHeight
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: SystemState.ethernetConnected
                            ? ("Ethernet: Connected (" + (SystemState.ethernetName || "Active") + ")")
                            : "Ethernet: Not Connected"
                        elide: Text.ElideRight
                        width: parent.width - 38
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        color: SystemState.ethernetConnected ? Theme.labelSecondary : Theme.labelDisabled
                    }
                }

                // Standard Mojave action row: Turn Wi-Fi Off / On
                Rectangle {
                    width: parent.width
                    height: Theme.menuRowHeight
                    color: wifiToggleMouse.containsMouse ? Theme.selectionBg : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: SystemState.wifiEnabled ? "Turn Wi-Fi Off" : "Turn Wi-Fi On"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        color: wifiToggleMouse.containsMouse ? Theme.selectionText : Theme.label
                    }

                    MouseArea {
                        id: wifiToggleMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: SystemState.toggleWifiRadio()
                    }
                }

                Item {
                    visible: SystemState.wifiEnabled
                    width: parent.width
                    height: visible ? 11 : 0
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: 1
                        color: Theme.menuSeparator
                    }
                }

                // Wi-Fi networks list
                Flickable {
                    visible: SystemState.wifiEnabled
                    width: parent.width
                    height: visible ? Math.min(220, Math.max(Theme.menuRowHeight, wifiCol.implicitHeight)) : 0
                    contentHeight: wifiCol.implicitHeight
                    clip: true

                    Column {
                        id: wifiCol
                        width: parent.width
                        spacing: 0

                        Item {
                            visible: SystemState.wifiNetworks.length === 0
                            width: parent.width
                            height: Theme.menuRowHeight
                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 24
                                anchors.verticalCenter: parent.verticalCenter
                                text: "No networks found"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.menuFontSize
                                color: Theme.labelDisabled
                            }
                        }

                        Repeater {
                            model: SystemState.wifiNetworks

                            delegate: Rectangle {
                                id: netRow
                                required property var modelData
                                readonly property bool hovered: netRowMouse.containsMouse
                                width: wifiCol.width
                                height: Theme.menuRowHeight
                                color: hovered ? Theme.selectionBg : "transparent"

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 4
                                    anchors.rightMargin: 14
                                    spacing: 2

                                    Text {
                                        width: 18
                                        height: parent.height
                                        verticalAlignment: Text.AlignVCenter
                                        horizontalAlignment: Text.AlignHCenter
                                        text: netRow.modelData.inUse ? "\u2713" : ""
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        color: netRow.hovered ? Theme.selectionText : Theme.label
                                    }

                                    Text {
                                        width: netRow.width - 4 - 18 - 2 - 48
                                        height: parent.height
                                        verticalAlignment: Text.AlignVCenter
                                        elide: Text.ElideRight
                                        text: netRow.modelData.ssid
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.menuFontSize
                                        color: netRow.hovered ? Theme.selectionText : Theme.label
                                    }

                                    Text {
                                        width: 14
                                        height: parent.height
                                        verticalAlignment: Text.AlignVCenter
                                        horizontalAlignment: Text.AlignHCenter
                                        text: netRow.modelData.security ? "\uf023" : ""
                                        font.family: Theme.iconFont
                                        font.pixelSize: 11
                                        color: netRow.hovered ? Theme.selectionText : Theme.labelSecondary
                                    }

                                    Text {
                                        width: 18
                                        height: parent.height
                                        verticalAlignment: Text.AlignVCenter
                                        horizontalAlignment: Text.AlignHCenter
                                        text: "\uf1eb"
                                        font.family: Theme.iconFont
                                        font.pixelSize: 12
                                        color: netRow.hovered ? Theme.selectionText : Theme.labelSecondary
                                    }
                                }

                                MouseArea {
                                    id: netRowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        SystemState.connectWifi(netRow.modelData.ssid);
                                        root.closePopover();
                                    }
                                }
                            }
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: 11
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: 1
                        color: Theme.menuSeparator
                    }
                }

                Rectangle {
                    visible: SystemState.wifiEnabled
                    width: parent.width
                    height: Theme.menuRowHeight
                    color: rescanMouse.containsMouse ? Theme.selectionBg : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Rescan Networks"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        color: rescanMouse.containsMouse ? Theme.selectionText : Theme.label
                    }

                    MouseArea {
                        id: rescanMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: SystemState.rescanWifi()
                    }
                }

                Rectangle {
                    width: parent.width
                    height: Theme.menuRowHeight
                    color: prefsMouse.containsMouse ? Theme.selectionBg : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Open Network Preferences…"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        color: prefsMouse.containsMouse ? Theme.selectionText : Theme.label
                    }

                    MouseArea {
                        id: prefsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            root.closePopover();
                            SystemState.dmsCall(["settings", "openWith", "network"]);
                        }
                    }
                }
            }
            }
        }
    }
}
