pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property bool isDark: SystemState.isDark
    readonly property bool effectsEnabled: SystemState.niriEffectsEnabled

    // Mojave / High Sierra metrics scaled for 4K @ 1.5x clarity
    readonly property int barHeight: 30
    readonly property int barFontSize: 14
    readonly property int menuFontSize: 13
    readonly property int menuRowHeight: 22
    readonly property int menuRadius: 5
    readonly property int iconSize: 15

    readonly property string fontFamily: "SF Pro"
    readonly property string monoFontFamily: "SF Pro"
    readonly property string iconFont: "Symbols Nerd Font"

    // Translucent frosted menu bar surface (opaque when effects are disabled)
    readonly property color barBg: effectsEnabled
        ? (isDark ? Qt.rgba(0.145, 0.145, 0.153, 0.74) : Qt.rgba(0.955, 0.955, 0.960, 0.80))
        : (isDark ? "#252527" : "#F3F3F5")
    readonly property color barBorder: isDark ? Qt.rgba(1.0, 1.0, 1.0, 0.11) : Qt.rgba(0.0, 0.0, 0.0, 0.12)

    // Semantic labels (HIG: visual-design/color)
    readonly property color label: isDark ? Qt.rgba(1.0, 1.0, 1.0, 0.92) : Qt.rgba(0.0, 0.0, 0.0, 0.88)
    readonly property color labelSecondary: isDark ? Qt.rgba(1.0, 1.0, 1.0, 0.56) : Qt.rgba(0.0, 0.0, 0.0, 0.52)
    readonly property color labelDisabled: isDark ? Qt.rgba(1.0, 1.0, 1.0, 0.30) : Qt.rgba(0.0, 0.0, 0.0, 0.30)

    // Mojave Accent & Selection (HIG: visual-design/dark-mode)
    readonly property color accent: isDark ? "#0A84FF" : "#007AFF"
    readonly property color selectionBg: isDark ? "#0058D0" : "#0063E1"
    readonly property color selectionText: "#FFFFFF"
    readonly property color urgentColor: isDark ? "#FF453A" : "#FF3B30"
    readonly property color powerSaverColor: isDark ? "#30D158" : "#248A3D"
    readonly property color performanceColor: isDark ? "#FF9F0A" : "#C93400"

    // Vibrant NSMenu & Mojave Control surfaces
    readonly property color menuBg: effectsEnabled
        ? (isDark ? Qt.rgba(0.149, 0.149, 0.157, 0.84) : Qt.rgba(0.965, 0.965, 0.970, 0.86))
        : (isDark ? "#262628" : "#F6F6F8")
    readonly property color menuBorder: isDark ? Qt.rgba(1.0, 1.0, 1.0, 0.15) : Qt.rgba(0.0, 0.0, 0.0, 0.16)
    readonly property color menuSeparator: isDark ? Qt.rgba(1.0, 1.0, 1.0, 0.11) : Qt.rgba(0.0, 0.0, 0.0, 0.10)
    readonly property color controlBg: isDark ? Qt.rgba(1.0, 1.0, 1.0, 0.18) : "#FFFFFF"
    readonly property color controlPressedBg: isDark ? Qt.rgba(1.0, 1.0, 1.0, 0.28) : "#E8E8E8"
    readonly property color controlBorder: isDark ? Qt.rgba(1.0, 1.0, 1.0, 0.12) : Qt.rgba(0.0, 0.0, 0.0, 0.18)
    readonly property color sliderTrackBg: isDark ? Qt.rgba(1.0, 1.0, 1.0, 0.18) : Qt.rgba(0.0, 0.0, 0.0, 0.16)
    readonly property color sliderThumbBg: isDark ? "#D4D4D4" : "#FFFFFF"

    // Full-width Mission Control Spaces bar surface
    readonly property color spacesBarBg: effectsEnabled
        ? (isDark ? Qt.rgba(0.11, 0.12, 0.14, 0.72) : Qt.rgba(0.88, 0.90, 0.93, 0.72))
        : (isDark ? "#1C1E24" : "#E0E4EB")

    // Background-less GNOME-style workspace indicator dots
    readonly property color spaceDotActive: label
    readonly property color spaceDotOccupied: labelSecondary
    readonly property color spaceDotEmpty: labelDisabled
}
