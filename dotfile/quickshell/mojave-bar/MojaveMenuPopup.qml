import QtQuick
import Quickshell
import Quickshell.Wayland

PopupWindow {
    id: root

    property var parentWindow: null
    property real triggerX: 0
    property bool alignRight: false
    property var itemsModel: []
    property string menuId: ""

    signal menuClosed()

    readonly property real targetWidth: Math.max(224, Math.min(320, menuCol.implicitWidth))
    readonly property real clampedX: alignRight
        ? Math.max(4, (parentWindow?.width ?? 1920) - targetWidth - 4)
        : Math.max(4, Math.min((parentWindow?.width ?? 1920) - targetWidth - 4, triggerX))

    anchor.window: parentWindow
    anchor.rect: Qt.rect(Math.round(clampedX), Theme.barHeight, 1, 1)
    anchor.edges: Edges.Top | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip

    grabFocus: true
    color: "transparent"
    implicitWidth: cardClip.width
    implicitHeight: cardClip.height

    property int selectedIndex: -1

    onTargetWidthChanged: {
        if (visible)
            anchor.updateAnchor();
    }

    function openMenu(id, xPos, model, rightAlign) {
        menuId = id;
        triggerX = xPos;
        alignRight = !!rightAlign;
        itemsModel = model || [];
        selectedIndex = -1;
        anchor.updateAnchor();
        visible = true;
        Qt.callLater(() => {
            anchor.updateAnchor();
            keyHandler.forceActiveFocus();
        });
    }

    function closeMenu() {
        if (!visible && menuId === "")
            return;
        visible = false;
        menuId = "";
        selectedIndex = -1;
        menuClosed();
    }

    function isInteractiveRow(row) {
        return row && row.type !== "separator" && row.type !== "header" && !row.disabled;
    }

    function moveSelection(step) {
        const len = itemsModel.length;
        if (len === 0)
            return;
        let idx = selectedIndex;
        for (let i = 0; i < len; i++) {
            idx = (idx + step + len) % len;
            if (isInteractiveRow(itemsModel[idx])) {
                selectedIndex = idx;
                return;
            }
        }
    }

    function activateItem(row) {
        if (!isInteractiveRow(row))
            return;
        const fn = row.action;
        closeMenu();
        if (typeof fn === "function")
            fn();
    }

    onVisibleChanged: {
        if (!visible && menuId !== "") {
            menuId = "";
            selectedIndex = -1;
            menuClosed();
        }
    }

    BackgroundEffect.blurRegion: (visible && Theme.effectsEnabled) ? menuBlurRegion : null

    Region {
        id: menuBlurRegion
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
                root.closeMenu();
                event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                root.moveSelection(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                root.moveSelection(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (root.selectedIndex >= 0 && root.selectedIndex < root.itemsModel.length)
                    root.activateItem(root.itemsModel[root.selectedIndex]);
                event.accepted = true;
            }
        }

        Item {
            id: cardClip
            width: menuCard.width
            height: menuCard.height - 1
            clip: true

            Rectangle {
                id: menuCard
                y: -1
                width: root.targetWidth
                height: menuCol.implicitHeight + 9
                topLeftRadius: 0
                topRightRadius: 0
                bottomLeftRadius: Theme.menuRadius
                bottomRightRadius: Theme.menuRadius
                color: Theme.menuBg
                border.width: 1
                border.color: Theme.menuBorder
                clip: true

                Column {
                    id: menuCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: 5
                    spacing: 0

                Repeater {
                    model: root.itemsModel

                    delegate: Item {
                        id: rowItem
                        required property var modelData
                        required property int index

                        readonly property string rowType: modelData.type || "item"
                        readonly property bool isInteractive: root.isInteractiveRow(modelData)
                        readonly property bool isHighlighted: isInteractive && (hoverArea.containsMouse || root.selectedIndex === index)

                        width: menuCol.width
                        implicitWidth: desiredWidth
                        height: rowType === "separator" ? 11 : Theme.menuRowHeight

                        Rectangle {
                            visible: rowItem.rowType === "separator"
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 1
                            color: Theme.menuSeparator
                        }

                        Rectangle {
                            visible: rowItem.isHighlighted
                            anchors.fill: parent
                            color: Theme.selectionBg
                        }

                        Row {
                            id: rowContent
                            visible: rowItem.rowType !== "separator"
                            anchors.fill: parent
                            anchors.leftMargin: 4
                            anchors.rightMargin: 14
                            spacing: 2

                            // 20px leading state column
                            Text {
                                width: 18
                                height: parent.height
                                verticalAlignment: Text.AlignVCenter
                                horizontalAlignment: Text.AlignHCenter
                                text: rowItem.modelData.checked ? "\u2713" : ""
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: rowItem.isHighlighted ? Theme.selectionText : Theme.label
                            }

                            Text {
                                height: parent.height
                                verticalAlignment: Text.AlignVCenter
                                text: rowItem.modelData.label || ""
                                elide: Text.ElideRight
                                width: Math.min(240, implicitWidth)
                                font.family: Theme.fontFamily
                                font.pixelSize: rowItem.rowType === "header" ? 12 : Theme.menuFontSize
                                font.weight: rowItem.rowType === "header" ? Font.DemiBold : Font.Normal
                                color: {
                                    if (rowItem.rowType === "header")
                                        return Theme.labelSecondary;
                                    if (rowItem.modelData.disabled)
                                        return Theme.labelDisabled;
                                    return rowItem.isHighlighted ? Theme.selectionText : Theme.label;
                                }
                            }
                        }

                        Text {
                            id: shortcutText
                            visible: rowItem.rowType !== "separator" && !!(rowItem.modelData.shortcut)
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: rowItem.modelData.shortcut || ""
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: {
                                if (rowItem.modelData.disabled)
                                    return Theme.labelDisabled;
                                return rowItem.isHighlighted ? Theme.selectionText : Theme.labelSecondary;
                            }
                        }

                        TextMetrics {
                            id: labelMetrics
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.menuFontSize
                            text: rowItem.modelData.label || ""
                        }
                        TextMetrics {
                            id: shortcutMetrics
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            text: rowItem.modelData.shortcut || ""
                        }
                        readonly property real desiredWidth: 4 + 18 + 2 + Math.min(240, labelMetrics.width) + (shortcutMetrics.width > 0 ? 22 + shortcutMetrics.width : 0) + 16

                        MouseArea {
                            id: hoverArea
                            anchors.fill: parent
                            hoverEnabled: rowItem.isInteractive
                            enabled: rowItem.isInteractive
                            onEntered: root.selectedIndex = rowItem.index
                            onExited: {
                                if (root.selectedIndex === rowItem.index)
                                    root.selectedIndex = -1;
                            }
                            onClicked: root.activateItem(rowItem.modelData)
                        }
                    }
                }
            }
            }
        }
    }
}
