import QtQuick
import Quickshell
import Quickshell.Wayland

PopupWindow {
    id: root

    property var parentWindow: null
    property real triggerX: 0

    signal popoverClosed()

    readonly property real fixedWidth: 252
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

    BackgroundEffect.blurRegion: visible ? blurReg : null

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

                // Mojave Battery status rows (non-interactive disabled menu rows)
                Item {
                    width: parent.width
                    height: Theme.menuRowHeight
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: String(SystemState.batteryPercent) + "% — " + SystemState.batteryStateText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        color: Theme.labelDisabled
                    }
                }

                Item {
                    width: parent.width
                    height: Theme.menuRowHeight
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Power Source: " + (SystemState.batteryPluggedIn ? "Power Adapter" : "Battery")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        color: Theme.labelDisabled
                    }
                }

                Item {
                    visible: SystemState.batteryTimeRemainingText.length > 0
                    width: parent.width
                    height: visible ? Theme.menuRowHeight : 0
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: (SystemState.batteryCharging ? "Time Until Full: " : "Time Remaining: ") + SystemState.batteryTimeRemainingText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        color: Theme.labelDisabled
                    }
                }

                Item {
                    visible: SystemState.batteryEnergyCapacity > 0
                    width: parent.width
                    height: visible ? Theme.menuRowHeight : 0
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Capacity: " + SystemState.batteryEnergy.toFixed(1) + " / " + SystemState.batteryEnergyCapacity.toFixed(1) + " Wh"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        color: Theme.labelDisabled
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

                // Authentic Mojave "Show Percentage" checkable menu item
                Rectangle {
                    width: parent.width
                    height: Theme.menuRowHeight
                    color: pctMouse.containsMouse ? Theme.selectionBg : "transparent"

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
                            text: SystemState.showBatteryPercent ? "\u2713" : ""
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: pctMouse.containsMouse ? Theme.selectionText : Theme.label
                        }

                        Text {
                            height: parent.height
                            verticalAlignment: Text.AlignVCenter
                            text: "Show Percentage"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.menuFontSize
                            color: pctMouse.containsMouse ? Theme.selectionText : Theme.label
                        }
                    }

                    MouseArea {
                        id: pctMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: SystemState.showBatteryPercent = !SystemState.showBatteryPercent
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
                    width: parent.width
                    height: Theme.menuRowHeight
                    color: settingsMouse.containsMouse ? Theme.selectionBg : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Open Energy Saver Preferences…"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        color: settingsMouse.containsMouse ? Theme.selectionText : Theme.label
                    }

                    MouseArea {
                        id: settingsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            root.closePopover();
                            SystemState.dmsCall(["settings", "toggle"]);
                        }
                    }
                }
            }
            }
        }
    }
}
