import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    property var parentWindow: null
    property real triggerX: 0
    property int draftPriority: 0
    property string editingId: ""

    signal popoverClosed()

    readonly property real fixedWidth: 312
    readonly property real clampedX: Math.max(4, Math.min((parentWindow?.width ?? 1920) - fixedWidth - 4, triggerX))

    screen: parentWindow?.screen ?? null
    visible: false
    color: "transparent"

    anchors {
        top: true
        left: true
    }

    margins.top: 0
    margins.left: Math.round(clampedX)
    exclusiveZone: 0
    implicitWidth: cardClip.width
    implicitHeight: cardClip.height

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "mojave:popover"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    PanelWindow {
        id: backdropWin

        screen: root.parentWindow?.screen ?? null
        visible: root.visible
        color: "transparent"

        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }

        margins.top: 0
        exclusiveZone: 0

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "mojave:popover-backdrop"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onPressed: root.closePopover()
        }
    }

    function priorityColor(p) {
        if (p === 3)
            return Theme.urgentColor;
        if (p === 2)
            return Theme.performanceColor;
        if (p === 1)
            return Theme.accent;
        return Theme.labelSecondary;
    }

    function priorityMarks(p) {
        if (p === 3)
            return "!!!";
        if (p === 2)
            return "!!";
        if (p === 1)
            return "!";
        return "";
    }

    function escapeHtml(str) {
        return String(str ?? "")
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;")
            .replace(/"/g, "&quot;");
    }

    function openAt(xPos) {
        editingId = "";
        triggerX = xPos;
        visible = true;
        Qt.callLater(() => addInput.forceActiveFocus());
    }

    function closePopover() {
        editingId = "";
        if (!visible)
            return;
        visible = false;
        popoverClosed();
    }

    onVisibleChanged: {
        if (!visible) {
            editingId = "";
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
                if (root.editingId.length > 0) {
                    root.editingId = "";
                    addInput.forceActiveFocus();
                } else {
                    root.closePopover();
                }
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

                    // Mojave header: Reminders + remaining counter
                    Item {
                        width: parent.width
                        height: Theme.menuRowHeight

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Reminders"
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: Theme.label
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: TodoState.activeCount === 0
                                ? "All Done"
                                : (String(TodoState.activeCount) + " remaining")
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Theme.labelSecondary
                        }
                    }

                    // Mojave NSSegmentedControl filter bar
                    Item {
                        width: parent.width
                        height: 30

                        Rectangle {
                            id: segControl
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            height: 21
                            radius: 5
                            color: Theme.controlBg
                            border.width: 1
                            border.color: Theme.controlBorder
                            clip: true

                            readonly property real innerWidth: width - 2

                            Row {
                                anchors.fill: parent
                                anchors.margins: 1
                                spacing: 0

                                Repeater {
                                    model: [
                                        {
                                            id: "active",
                                            label: TodoState.activeCount > 0
                                                ? ("Active (" + String(TodoState.activeCount) + ")")
                                                : "Active"
                                        },
                                        {
                                            id: "done",
                                            label: TodoState.completedCount > 0
                                                ? ("Done (" + String(TodoState.completedCount) + ")")
                                                : "Done"
                                        },
                                        {
                                            id: "all",
                                            label: "All"
                                        }
                                    ]

                                    delegate: Item {
                                        required property var modelData
                                        required property int index

                                        readonly property bool selected: TodoState.filterMode === modelData.id
                                        readonly property real segW: index === 2
                                            ? (segControl.innerWidth - Math.floor(segControl.innerWidth / 3) * 2)
                                            : Math.floor(segControl.innerWidth / 3)

                                        width: segW
                                        height: parent.height

                                        Rectangle {
                                            anchors.fill: parent
                                            color: {
                                                if (selected)
                                                    return Theme.accent;
                                                if (segMouse.pressed)
                                                    return Theme.controlPressedBg;
                                                return "transparent";
                                            }
                                        }

                                        Rectangle {
                                            visible: index > 0 && !selected && TodoState.filterMode !== (index === 1 ? "active" : "done")
                                            anchors.left: parent.left
                                            anchors.top: parent.top
                                            anchors.bottom: parent.bottom
                                            width: 1
                                            color: Theme.controlBorder
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            font.weight: selected ? Font.DemiBold : Font.Normal
                                            color: selected ? "#FFFFFF" : Theme.label
                                        }

                                        MouseArea {
                                            id: segMouse
                                            anchors.fill: parent
                                            onClicked: TodoState.setFilterMode(modelData.id)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Mojave NSTextField quick-add bar
                    Item {
                        width: parent.width
                        height: 34

                        Rectangle {
                            id: addFieldBox
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            height: 26
                            radius: 5
                            color: Theme.isDark ? Qt.rgba(0, 0, 0, 0.24) : "#FFFFFF"
                            border.width: addInput.activeFocus ? 1.5 : 1
                            border.color: addInput.activeFocus ? Theme.accent : Theme.controlBorder

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 6
                                spacing: 6

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "+"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                    color: addInput.activeFocus ? Theme.accent : Theme.labelSecondary
                                }

                                Item {
                                    id: inputWrap
                                    height: parent.height
                                    width: addFieldBox.width - 14 - 14 - 6 - priCycleBtn.width - (addSubmitBtn.visible ? (addSubmitBtn.width + 4) : 0) - 8

                                    Text {
                                        anchors.fill: parent
                                        verticalAlignment: Text.AlignVCenter
                                        text: "New reminder…"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.menuFontSize
                                        color: Theme.labelDisabled
                                        visible: addInput.text.length === 0
                                    }

                                    TextInput {
                                        id: addInput
                                        anchors.fill: parent
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.menuFontSize
                                        color: Theme.label
                                        selectionColor: Theme.selectionBg
                                        selectedTextColor: Theme.selectionText
                                        selectByMouse: true
                                        clip: true

                                        onAccepted: {
                                            if (TodoState.addItem(text, root.draftPriority)) {
                                                text = "";
                                                root.draftPriority = 0;
                                            }
                                            forceActiveFocus();
                                        }

                                        Keys.onEscapePressed: event => {
                                            root.closePopover();
                                            event.accepted = true;
                                        }
                                    }
                                }

                                // Optional priority toggle button (! / !! / !!!)
                                Rectangle {
                                    id: priCycleBtn
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 24
                                    height: 18
                                    radius: 4
                                    color: priCycleMouse.containsMouse
                                        ? (Theme.isDark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.08))
                                        : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: root.draftPriority > 0 ? root.priorityMarks(root.draftPriority) : "!"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: Font.Bold
                                        color: root.draftPriority > 0
                                            ? root.priorityColor(root.draftPriority)
                                            : Theme.labelDisabled
                                    }

                                    MouseArea {
                                        id: priCycleMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: {
                                            root.draftPriority = (root.draftPriority + 1) % 4;
                                            addInput.forceActiveFocus();
                                        }
                                    }
                                }

                                // Submit pill shown while composing
                                Rectangle {
                                    id: addSubmitBtn
                                    visible: addInput.text.trim().length > 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 22
                                    height: 18
                                    radius: 4
                                    color: addSubmitMouse.pressed ? Theme.selectionBg : Theme.accent

                                    Text {
                                        anchors.centerIn: parent
                                        text: "\u21B5"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        color: "#FFFFFF"
                                    }

                                    MouseArea {
                                        id: addSubmitMouse
                                        anchors.fill: parent
                                        onClicked: {
                                            if (TodoState.addItem(addInput.text, root.draftPriority)) {
                                                addInput.text = "";
                                                root.draftPriority = 0;
                                            }
                                            addInput.forceActiveFocus();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Hairline separator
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

                    // Scrollable Mojave Reminders list
                    Item {
                        width: parent.width
                        height: Math.min(280, Math.max(46, todoListCol.implicitHeight))

                        Flickable {
                            id: listFlick
                            anchors.fill: parent
                            contentWidth: width
                            contentHeight: todoListCol.implicitHeight
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds

                            Column {
                                id: todoListCol
                                width: listFlick.width
                                spacing: 0

                                // Empty state
                                Item {
                                    visible: TodoState.filteredItems.length === 0
                                    width: parent.width
                                    height: 46

                                    Text {
                                        anchors.centerIn: parent
                                        text: {
                                            if (TodoState.filterMode === "done")
                                                return "No Completed Reminders";
                                            if (TodoState.filterMode === "active" && TodoState.totalCount > 0)
                                                return "All Reminders Completed";
                                            return "No Reminders";
                                        }
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        color: Theme.labelDisabled
                                    }
                                }

                                Repeater {
                                    model: TodoState.filteredItems

                                    delegate: Item {
                                        id: taskRow
                                        required property var modelData
                                        required property int index

                                        readonly property bool isDone: !!modelData.done
                                        readonly property int priority: modelData.priority || 0
                                        readonly property bool isEditing: root.editingId === modelData.id
                                        readonly property bool isLast: index === (TodoState.filteredItems.length - 1)

                                        width: todoListCol.width
                                        height: Math.max(30, contentArea.implicitHeight + 10)

                                        HoverHandler {
                                            id: taskHover
                                        }

                                        Rectangle {
                                            anchors.fill: parent
                                            color: (taskHover.hovered || taskRow.isEditing)
                                                ? (Theme.isDark ? Qt.rgba(1.0, 1.0, 1.0, 0.06) : Qt.rgba(0.0, 0.0, 0.0, 0.05))
                                                : "transparent"
                                        }

                                        // Mojave radio-circle checkbox
                                        Item {
                                            id: checkBtn
                                            anchors.left: parent.left
                                            anchors.leftMargin: 12
                                            anchors.top: parent.top
                                            anchors.topMargin: 4
                                            width: 22
                                            height: 22

                                            Rectangle {
                                                anchors.centerIn: parent
                                                width: 15
                                                height: 15
                                                radius: 7.5
                                                color: "transparent"
                                                border.width: 1.5
                                                border.color: {
                                                    if (taskRow.isDone)
                                                        return Theme.accent;
                                                    if (checkMouse.containsMouse)
                                                        return Theme.accent;
                                                    if (taskRow.priority > 0)
                                                        return root.priorityColor(taskRow.priority);
                                                    return Theme.labelSecondary;
                                                }

                                                Behavior on border.color {
                                                    enabled: Theme.effectsEnabled
                                                    ColorAnimation { duration: 120 }
                                                }

                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    width: taskRow.isDone ? 9 : 0
                                                    height: width
                                                    radius: width / 2
                                                    color: Theme.accent
                                                    visible: width > 0

                                                    Behavior on width {
                                                        enabled: Theme.effectsEnabled
                                                        NumberAnimation {
                                                            duration: 120
                                                            easing.type: Easing.OutCubic
                                                        }
                                                    }
                                                }
                                            }

                                            MouseArea {
                                                id: checkMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                onClicked: TodoState.toggleItem(taskRow.modelData.id)
                                            }
                                        }

                                        // Title display or inline editor
                                        Item {
                                            id: contentArea
                                            anchors.left: checkBtn.right
                                            anchors.leftMargin: 6
                                            anchors.right: actionBtns.visible ? actionBtns.left : parent.right
                                            anchors.rightMargin: actionBtns.visible ? 6 : 14
                                            anchors.verticalCenter: parent.verticalCenter
                                            implicitHeight: taskRow.isEditing ? 22 : Math.max(20, titleLabel.implicitHeight)

                                            Text {
                                                id: titleLabel
                                                visible: !taskRow.isEditing
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter
                                                textFormat: Text.StyledText
                                                text: {
                                                    const marks = root.priorityMarks(taskRow.priority);
                                                    const safeTitle = root.escapeHtml(taskRow.modelData.title);
                                                    if (marks.length > 0 && !taskRow.isDone) {
                                                        const col = root.priorityColor(taskRow.priority);
                                                        return "<font color=\"" + col + "\"><b>" + marks + "</b></font> " + safeTitle;
                                                    }
                                                    return (marks.length > 0 ? (marks + " ") : "") + safeTitle;
                                                }
                                                wrapMode: Text.Wrap
                                                maximumLineCount: 3
                                                elide: Text.ElideRight
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.menuFontSize
                                                font.strikeout: taskRow.isDone
                                                color: taskRow.isDone ? Theme.labelDisabled : Theme.label
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                enabled: !taskRow.isEditing
                                                acceptedButtons: Qt.LeftButton
                                                onDoubleClicked: {
                                                    editInput.text = taskRow.modelData.title;
                                                    root.editingId = taskRow.modelData.id;
                                                    Qt.callLater(() => {
                                                        editInput.forceActiveFocus();
                                                        editInput.selectAll();
                                                    });
                                                }
                                            }

                                            Rectangle {
                                                visible: taskRow.isEditing
                                                anchors.fill: parent
                                                radius: 4
                                                color: Theme.isDark ? Qt.rgba(0, 0, 0, 0.30) : "#FFFFFF"
                                                border.width: 1
                                                border.color: Theme.accent

                                                TextInput {
                                                    id: editInput
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 6
                                                    anchors.rightMargin: 6
                                                    verticalAlignment: TextInput.AlignVCenter
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.menuFontSize
                                                    color: Theme.label
                                                    selectionColor: Theme.selectionBg
                                                    selectedTextColor: Theme.selectionText
                                                    selectByMouse: true
                                                    clip: true

                                                    onAccepted: {
                                                        TodoState.updateTitle(taskRow.modelData.id, text);
                                                        root.editingId = "";
                                                        addInput.forceActiveFocus();
                                                    }

                                                    Keys.onEscapePressed: event => {
                                                        root.editingId = "";
                                                        addInput.forceActiveFocus();
                                                        event.accepted = true;
                                                    }
                                                }
                                            }
                                        }

                                        // Hover action buttons (Priority cycle + Delete)
                                        Row {
                                            id: actionBtns
                                            visible: taskHover.hovered && !taskRow.isEditing
                                            anchors.right: parent.right
                                            anchors.rightMargin: 10
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 2

                                            Rectangle {
                                                width: 20
                                                height: 20
                                                radius: 4
                                                color: rowPriMouse.containsMouse
                                                    ? (Theme.isDark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.08))
                                                    : "transparent"

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: taskRow.priority > 0 ? root.priorityMarks(taskRow.priority) : "!"
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 11
                                                    font.weight: Font.Bold
                                                    color: taskRow.priority > 0
                                                        ? root.priorityColor(taskRow.priority)
                                                        : Theme.labelSecondary
                                                }

                                                MouseArea {
                                                    id: rowPriMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    onClicked: TodoState.cyclePriority(taskRow.modelData.id)
                                                }
                                            }

                                            Rectangle {
                                                width: 20
                                                height: 20
                                                radius: 4
                                                color: delMouse.containsMouse
                                                    ? (Theme.isDark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.08))
                                                    : "transparent"

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "\u00D7"
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 14
                                                    color: delMouse.containsMouse ? Theme.urgentColor : Theme.labelSecondary
                                                }

                                                MouseArea {
                                                    id: delMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    onClicked: TodoState.removeItem(taskRow.modelData.id)
                                                }
                                            }
                                        }

                                        // Inset hairline separator
                                        Rectangle {
                                            visible: !taskRow.isLast
                                            anchors.left: parent.left
                                            anchors.leftMargin: 42
                                            anchors.right: parent.right
                                            anchors.rightMargin: 12
                                            anchors.bottom: parent.bottom
                                            height: 1
                                            color: Theme.menuSeparator
                                        }
                                    }
                                }
                            }
                        }

                        // Thin macOS-style right-edge scroll indicator
                        Rectangle {
                            visible: listFlick.contentHeight > listFlick.height
                            anchors.right: parent.right
                            anchors.rightMargin: 3
                            width: 4
                            radius: 2
                            y: Math.round((listFlick.contentY / Math.max(1, listFlick.contentHeight)) * listFlick.height) + 2
                            height: Math.max(18, Math.round((listFlick.height / Math.max(1, listFlick.contentHeight)) * listFlick.height) - 4)
                            color: Theme.isDark ? Qt.rgba(1, 1, 1, 0.28) : Qt.rgba(0, 0, 0, 0.24)
                        }
                    }

                    // Hairline separator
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

                    // Mojave checkable menu row: Show Count in Menu Bar
                    Rectangle {
                        width: parent.width
                        height: Theme.menuRowHeight
                        color: countMouse.containsMouse ? Theme.selectionBg : "transparent"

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
                                text: TodoState.showCountInBar ? "\u2713" : ""
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: countMouse.containsMouse ? Theme.selectionText : Theme.label
                            }

                            Text {
                                height: parent.height
                                verticalAlignment: Text.AlignVCenter
                                text: "Show Count in Menu Bar"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.menuFontSize
                                color: countMouse.containsMouse ? Theme.selectionText : Theme.label
                            }
                        }

                        MouseArea {
                            id: countMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: TodoState.toggleShowCountInBar()
                        }
                    }

                    // Mojave action row: Clear Completed
                    Rectangle {
                        readonly property bool hasCompleted: TodoState.completedCount > 0
                        readonly property bool hovered: hasCompleted && clearMouse.containsMouse

                        width: parent.width
                        height: Theme.menuRowHeight
                        color: hovered ? Theme.selectionBg : "transparent"

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 24
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.hasCompleted
                                ? ("Clear Completed (" + String(TodoState.completedCount) + ")")
                                : "Clear Completed"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.menuFontSize
                            color: {
                                if (!parent.hasCompleted)
                                    return Theme.labelDisabled;
                                return parent.hovered ? Theme.selectionText : Theme.label;
                            }
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: parent.hasCompleted
                            enabled: parent.hasCompleted
                            onClicked: TodoState.clearCompleted()
                        }
                    }
                }
            }
        }
    }
}
