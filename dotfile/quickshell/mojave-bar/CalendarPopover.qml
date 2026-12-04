import QtQuick
import Quickshell
import Quickshell.Wayland

PopupWindow {
    id: root

    property var parentWindow: null
    property real triggerX: 0

    signal popoverClosed()

    readonly property real fixedWidth: 268
    readonly property real clampedX: Math.max(4, Math.min((parentWindow?.width ?? 1920) - fixedWidth - 4, triggerX))

    property int viewYear: 2026
    property int viewMonth: 0

    anchor.window: parentWindow
    anchor.rect: Qt.rect(Math.round(clampedX), Theme.barHeight, 1, 1)
    anchor.edges: Edges.Top | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip

    grabFocus: true
    color: "transparent"
    implicitWidth: cardClip.width
    implicitHeight: cardClip.height

    function jumpToToday() {
        const d = SystemState.clockDate;
        viewYear = d.getFullYear();
        viewMonth = d.getMonth();
    }

    function prevMonth() {
        if (viewMonth === 0) {
            viewMonth = 11;
            viewYear -= 1;
        } else {
            viewMonth -= 1;
        }
    }

    function nextMonth() {
        if (viewMonth === 11) {
            viewMonth = 0;
            viewYear += 1;
        } else {
            viewMonth += 1;
        }
    }

    readonly property var calendarCells: {
        const firstDay = new Date(viewYear, viewMonth, 1);
        const startWeekday = firstDay.getDay();
        const daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate();
        const prevMonthDays = new Date(viewYear, viewMonth, 0).getDate();

        const today = SystemState.clockDate;
        const ty = today.getFullYear();
        const tm = today.getMonth();
        const td = today.getDate();

        const cells = [];
        for (let i = 0; i < 42; i++) {
            const offset = i - startWeekday;
            let dayNum = 1;
            let inMonth = false;
            let isToday = false;
            if (offset < 0) {
                dayNum = prevMonthDays + offset + 1;
            } else if (offset >= daysInMonth) {
                dayNum = offset - daysInMonth + 1;
            } else {
                dayNum = offset + 1;
                inMonth = true;
                isToday = (viewYear === ty && viewMonth === tm && dayNum === td);
            }
            cells.push({ day: dayNum, inMonth: inMonth, isToday: isToday });
        }
        return cells;
    }

    function openAt(xPos) {
        jumpToToday();
        triggerX = xPos;
        SystemState.calendarOpen = true;
        anchor.updateAnchor();
        visible = true;
        Qt.callLater(() => keyHandler.forceActiveFocus());
    }

    function closePopover() {
        if (!visible)
            return;
        SystemState.calendarOpen = false;
        visible = false;
        popoverClosed();
    }

    onVisibleChanged: {
        if (!visible) {
            SystemState.calendarOpen = false;
            popoverClosed();
        }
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

                // Dimmed Mojave status header: Full date + live seconds
                Item {
                    width: parent.width
                    height: Theme.menuRowHeight

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: SystemState.fullDateText
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: Theme.labelDisabled
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: SystemState.secondsClockText
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: Theme.labelSecondary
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

                // Month navigation with Mojave 21px textured-rounded controls
                Item {
                    width: parent.width
                    height: 28

                    Rectangle {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24
                        height: 21
                        radius: 5
                        color: prevMouse.pressed ? Theme.controlPressedBg : Theme.controlBg
                        border.width: 1
                        border.color: Theme.controlBorder

                        Text {
                            anchors.centerIn: parent
                            text: "\u2039"
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            color: Theme.label
                        }

                        MouseArea {
                            id: prevMouse
                            anchors.fill: parent
                            onClicked: root.prevMonth()
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: Qt.formatDate(new Date(root.viewYear, root.viewMonth, 1), "MMMM yyyy")
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: monthMouse.containsMouse ? Theme.accent : Theme.label

                        MouseArea {
                            id: monthMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.jumpToToday()
                        }
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24
                        height: 21
                        radius: 5
                        color: nextMouse.pressed ? Theme.controlPressedBg : Theme.controlBg
                        border.width: 1
                        border.color: Theme.controlBorder

                        Text {
                            anchors.centerIn: parent
                            text: "\u203A"
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            color: Theme.label
                        }

                        MouseArea {
                            id: nextMouse
                            anchors.fill: parent
                            onClicked: root.nextMonth()
                        }
                    }
                }

                // Weekday headers
                Grid {
                    anchors.horizontalCenter: parent.horizontalCenter
                    columns: 7
                    columnSpacing: 4

                    Repeater {
                        model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
                        delegate: Item {
                            required property var modelData
                            width: 30
                            height: 20
                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                color: Theme.labelSecondary
                            }
                        }
                    }
                }

                // 6x7 graphical date picker grid
                Grid {
                    anchors.horizontalCenter: parent.horizontalCenter
                    columns: 7
                    columnSpacing: 4
                    rowSpacing: 2

                    Repeater {
                        model: root.calendarCells
                        delegate: Item {
                            required property var modelData
                            width: 30
                            height: 24

                            Rectangle {
                                visible: modelData.isToday
                                anchors.centerIn: parent
                                width: 22
                                height: 22
                                radius: 11
                                color: Theme.accent
                            }

                            Text {
                                anchors.centerIn: parent
                                text: String(modelData.day)
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: modelData.isToday ? Font.Bold : Font.Normal
                                color: {
                                    if (modelData.isToday)
                                        return "#FFFFFF";
                                    if (modelData.inMonth)
                                        return Theme.label;
                                    return Theme.labelDisabled;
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

                // Do Not Disturb checkable menu row
                Rectangle {
                    width: parent.width
                    height: Theme.menuRowHeight
                    color: dndMouse.containsMouse ? Theme.selectionBg : "transparent"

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
                            text: SystemState.dndEnabled ? "\u2713" : ""
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: dndMouse.containsMouse ? Theme.selectionText : Theme.label
                        }

                        Text {
                            height: parent.height
                            verticalAlignment: Text.AlignVCenter
                            text: "Do Not Disturb"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.menuFontSize
                            color: dndMouse.containsMouse ? Theme.selectionText : Theme.label
                        }
                    }

                    MouseArea {
                        id: dndMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: SystemState.toggleDnd()
                    }
                }

                Rectangle {
                    width: parent.width
                    height: Theme.menuRowHeight
                    color: notifMouse.containsMouse ? Theme.selectionBg : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Open Notification Center"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        color: notifMouse.containsMouse ? Theme.selectionText : Theme.label
                    }

                    MouseArea {
                        id: notifMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            root.closePopover();
                            SystemState.dmsCall(["notifications", "toggle"]);
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: Theme.menuRowHeight
                    color: dtMouse.containsMouse ? Theme.selectionBg : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Open Date & Time Preferences…"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        color: dtMouse.containsMouse ? Theme.selectionText : Theme.label
                    }

                    MouseArea {
                        id: dtMouse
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
