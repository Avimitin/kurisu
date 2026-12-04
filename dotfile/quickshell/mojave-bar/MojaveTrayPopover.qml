import QtQuick
import Quickshell
import Quickshell.Wayland

PopupWindow {
    id: root

    property var parentWindow: null
    property real triggerX: 0
    property var trayItem: null

    signal popoverClosed()

    readonly property real fixedWidth: 244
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

    ListModel {
        id: entryStack
    }

    function topEntry() {
        return entryStack.count > 0 ? entryStack.get(entryStack.count - 1).handle : null;
    }

    function openForItem(item, xPos) {
        entryStack.clear();
        trayItem = item;
        triggerX = xPos;
        if (item && item.menu && typeof item.menu.updateLayout === "function")
            item.menu.updateLayout();
        anchor.updateAnchor();
        visible = true;
        Qt.callLater(() => keyHandler.forceActiveFocus());
    }

    function closePopover() {
        if (!visible)
            return;
        visible = false;
        entryStack.clear();
        popoverClosed();
    }

    onVisibleChanged: {
        if (!visible) {
            entryStack.clear();
            popoverClosed();
        }
    }

    QsMenuOpener {
        id: rootOpener
        menu: root.trayItem?.menu ?? null
    }

    QsMenuOpener {
        id: subOpener
        menu: {
            const e = root.topEntry();
            return e ? (e.menu || e) : null;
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
                if (entryStack.count > 0)
                    entryStack.remove(entryStack.count - 1);
                else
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
                height: Math.min(481, menuCol.implicitHeight + 9)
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

                // Header (root level)
                Rectangle {
                    visible: entryStack.count === 0
                    width: parent.width
                    height: Theme.menuRowHeight
                    color: headerArea.containsMouse && root.trayItem && !root.trayItem.onlyMenu ? Theme.selectionBg : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 24
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: {
                            const t = root.trayItem?.tooltipTitle || root.trayItem?.title || root.trayItem?.id || "Tray Item";
                            return (root.trayItem && !root.trayItem.onlyMenu) ? ("Open " + t) : t;
                        }
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        font.weight: (root.trayItem && !root.trayItem.onlyMenu) ? Font.Normal : Font.DemiBold
                        color: {
                            if (root.trayItem && !root.trayItem.onlyMenu)
                                return headerArea.containsMouse ? Theme.selectionText : Theme.label;
                            return Theme.labelSecondary;
                        }
                    }

                    MouseArea {
                        id: headerArea
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !!(root.trayItem && !root.trayItem.onlyMenu)
                        onClicked: {
                            const it = root.trayItem;
                            root.closePopover();
                            if (it)
                                it.activate();
                        }
                    }
                }

                // Back button (submenu level)
                Rectangle {
                    visible: entryStack.count > 0
                    width: parent.width
                    height: Theme.menuRowHeight
                    color: backArea.containsMouse ? Theme.selectionBg : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\u2039  Back"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.menuFontSize
                        font.weight: Font.DemiBold
                        color: backArea.containsMouse ? Theme.selectionText : Theme.label
                    }

                    MouseArea {
                        id: backArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: entryStack.remove(entryStack.count - 1)
                    }
                }

                // Divider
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

                // Live menu entries
                Repeater {
                    model: entryStack.count > 0
                        ? (subOpener.children ? subOpener.children : (root.topEntry()?.children || []))
                        : rootOpener.children

                    delegate: Item {
                        id: entryRow
                        required property var modelData
                        readonly property bool isSep: !!modelData?.isSeparator
                        readonly property bool isEnabled: !isSep && (modelData?.enabled !== false)
                        readonly property bool hovered: isEnabled && entryMouse.containsMouse

                        width: menuCol.width
                        height: isSep ? 11 : Theme.menuRowHeight

                        Rectangle {
                            visible: entryRow.isSep
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 1
                            color: Theme.menuSeparator
                        }

                        Rectangle {
                            visible: entryRow.hovered
                            anchors.fill: parent
                            color: Theme.selectionBg
                        }

                        Row {
                            visible: !entryRow.isSep
                            anchors.fill: parent
                            anchors.leftMargin: 4
                            anchors.rightMargin: 14
                            spacing: 2

                            Text {
                                width: 18
                                height: parent.height
                                verticalAlignment: Text.AlignVCenter
                                horizontalAlignment: Text.AlignHCenter
                                text: (entryRow.modelData && entryRow.modelData.checkState === Qt.Checked) ? "\u2713" : ""
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: entryRow.hovered ? Theme.selectionText : Theme.label
                            }

                            Text {
                                width: entryRow.width - 4 - 18 - 2 - (entryRow.modelData?.hasChildren ? 20 : 14)
                                height: parent.height
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                                text: entryRow.modelData?.text || ""
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.menuFontSize
                                color: {
                                    if (!entryRow.isEnabled)
                                        return Theme.labelDisabled;
                                    return entryRow.hovered ? Theme.selectionText : Theme.label;
                                }
                            }
                        }

                        Text {
                            visible: !entryRow.isSep && !!entryRow.modelData?.hasChildren
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\u25B8"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: entryRow.hovered ? Theme.selectionText : Theme.labelSecondary
                        }

                        MouseArea {
                            id: entryMouse
                            anchors.fill: parent
                            hoverEnabled: entryRow.isEnabled
                            enabled: entryRow.isEnabled
                            onClicked: {
                                const e = entryRow.modelData;
                                if (!e || e.isSeparator)
                                    return;
                                if (e.hasChildren) {
                                    entryStack.append({ handle: e });
                                    const h = e.menu || e;
                                    if (h && typeof h.updateLayout === "function")
                                        h.updateLayout();
                                    return;
                                }
                                if (typeof e.triggered === "function")
                                    e.triggered();
                                else if (typeof e.activate === "function")
                                    e.activate();
                                root.closePopover();
                            }
                        }
                    }
                }
            }
            }
        }
    }
}
