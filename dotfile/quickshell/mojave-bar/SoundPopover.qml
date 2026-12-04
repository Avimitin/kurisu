import QtQuick
import Quickshell
import Quickshell.Wayland

PopupWindow {
    id: root

    property var parentWindow: null
    property real triggerX: 0

    signal popoverClosed()

    readonly property real fixedWidth: 272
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

                // Dimmed Mojave section label: Output
                Item {
                    width: parent.width
                    height: Theme.menuRowHeight
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: SystemState.audioMuted ? "Output (Muted)" : ("Output (" + String(SystemState.volumePercent) + "%)")
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Theme.labelDisabled
                    }
                }

                // Authentic Mojave linear volume slider flanked by min/max speaker icons
                Item {
                    width: parent.width
                    height: 28

                    Text {
                        id: minSpk
                        anchors.left: parent.left
                        anchors.leftMargin: 20
                        anchors.verticalCenter: parent.verticalCenter
                        text: SystemState.audioMuted ? "\uf026" : "\uf027"
                        font.family: Theme.iconFont
                        font.pixelSize: 13
                        color: SystemState.audioMuted ? Theme.labelSecondary : Theme.label
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            onClicked: SystemState.toggleMute()
                        }
                    }

                    Item {
                        id: outSlider
                        anchors.left: minSpk.right
                        anchors.leftMargin: 8
                        anchors.right: maxSpk.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        height: 22

                        readonly property real ratio: Math.max(0, Math.min(1, SystemState.volumePercent / 100.0))

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 4
                            radius: 2
                            color: Theme.sliderTrackBg

                            Rectangle {
                                width: Math.round(parent.width * outSlider.ratio)
                                height: parent.height
                                radius: 2
                                color: SystemState.audioMuted ? Theme.labelSecondary : Theme.accent
                            }
                        }

                        Rectangle {
                            width: 16
                            height: 16
                            radius: 8
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.round((outSlider.width - width) * outSlider.ratio)
                            color: Theme.sliderThumbBg
                            border.width: 1
                            border.color: Qt.rgba(0, 0, 0, 0.35)
                        }

                        MouseArea {
                            anchors.fill: parent
                            function updateFromX(mx) {
                                const r = Math.max(0, Math.min(1, mx / width));
                                SystemState.setSinkVolume(Math.round(r * 100));
                            }
                            onPressed: mouse => updateFromX(mouse.x)
                            onPositionChanged: mouse => {
                                if (pressed)
                                    updateFromX(mouse.x);
                            }
                        }
                    }

                    Text {
                        id: maxSpk
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\uf028"
                        font.family: Theme.iconFont
                        font.pixelSize: 13
                        color: Theme.label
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

                Item {
                    width: parent.width
                    height: Theme.menuRowHeight
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Output Device:"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Theme.labelDisabled
                    }
                }

                Repeater {
                    model: SystemState.outputDevices

                    delegate: Rectangle {
                        id: devRow
                        required property var modelData
                        readonly property bool isCurrent: SystemState.defaultSink && modelData && SystemState.defaultSink.id === modelData.id
                        readonly property bool hovered: devMouse.containsMouse
                        width: mainCol.width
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
                                text: devRow.isCurrent ? "\u2713" : ""
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: devRow.hovered ? Theme.selectionText : Theme.label
                            }

                            Text {
                                width: devRow.width - 38
                                height: parent.height
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                                text: SystemState.nodeLabel(devRow.modelData)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.menuFontSize
                                color: devRow.hovered ? Theme.selectionText : Theme.label
                            }
                        }

                        MouseArea {
                            id: devMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: SystemState.setDefaultSink(devRow.modelData)
                        }
                    }
                }

                // Input Microphone section
                Item {
                    visible: !!SystemState.defaultSource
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

                Item {
                    visible: !!SystemState.defaultSource
                    width: parent.width
                    height: visible ? Theme.menuRowHeight : 0

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: SystemState.sourceMuted ? "Input (Muted)" : ("Input (" + String(SystemState.sourceVolumePercent) + "%)")
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Theme.labelDisabled
                    }
                }

                Item {
                    visible: !!SystemState.defaultSource
                    width: parent.width
                    height: visible ? 28 : 0

                    Text {
                        id: minMic
                        anchors.left: parent.left
                        anchors.leftMargin: 21
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\uf131"
                        font.family: Theme.iconFont
                        font.pixelSize: 13
                        color: SystemState.sourceMuted ? Theme.labelSecondary : Theme.label
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            onClicked: SystemState.toggleSourceMute()
                        }
                    }

                    Item {
                        id: inSlider
                        anchors.left: minMic.right
                        anchors.leftMargin: 9
                        anchors.right: maxMic.left
                        anchors.rightMargin: 9
                        anchors.verticalCenter: parent.verticalCenter
                        height: 22

                        readonly property real ratio: Math.max(0, Math.min(1, SystemState.sourceVolumePercent / 100.0))

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 4
                            radius: 2
                            color: Theme.sliderTrackBg

                            Rectangle {
                                width: Math.round(parent.width * inSlider.ratio)
                                height: parent.height
                                radius: 2
                                color: SystemState.sourceMuted ? Theme.labelSecondary : Theme.accent
                            }
                        }

                        Rectangle {
                            width: 16
                            height: 16
                            radius: 8
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.round((inSlider.width - width) * inSlider.ratio)
                            color: Theme.sliderThumbBg
                            border.width: 1
                            border.color: Qt.rgba(0, 0, 0, 0.35)
                        }

                        MouseArea {
                            anchors.fill: parent
                            function updateFromX(mx) {
                                const r = Math.max(0, Math.min(1, mx / width));
                                SystemState.setSourceVolume(Math.round(r * 100));
                            }
                            onPressed: mouse => updateFromX(mouse.x)
                            onPositionChanged: mouse => {
                                if (pressed)
                                    updateFromX(mouse.x);
                            }
                        }
                    }

                    Text {
                        id: maxMic
                        anchors.right: parent.right
                        anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\uf130"
                        font.family: Theme.iconFont
                        font.pixelSize: 13
                        color: Theme.label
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
                    color: prefsMouse.containsMouse ? Theme.selectionBg : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Open Sound Preferences…"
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
                            SystemState.dmsCall(["settings", "openWith", "audio"]);
                        }
                    }
                }
            }
            }
        }
    }
}
