import QtQuick
import qs.reusables

// The outermost card of the popup or the widget. It follows the element opacity, wallpaper blur and
// liquid glass of the shell's theme settings, the same way the shell's own popups do.
Rectangle {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property color baseColor: look.base
    property real strength: 1       // the opacity that a widget has of its own
    property bool shown: true

    // The glass in buttons and cards looks for this name to know what lies behind them
    readonly property Item glassBackdropItem: blur

    color: Qt.alpha(baseColor, look.see * strength)
    radius: look.radius

    WallpaperBlur {
        id: blur
        z: -1
        anchors.fill: parent
        radius: root.radius
        opacity: root.strength
        surfaceEnabled: root.shown
    }
}
