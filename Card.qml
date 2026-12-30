import QtQuick
import qs.reusables

// A card on a Surface: see-through like the shell's cards, or a pane of glass when that is on
Rectangle {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property color baseColor: look.surface0
    property real tint: 0.3
    property real press: 0
    property color _shown: baseColor
    Behavior on _shown { ColorAnimation { duration: root.look.ms(180) } }

    color: glass.active ? "transparent" : Qt.alpha(_shown, look.see)
    radius: look.radius

    GlassFill {
        id: glass
        z: -1
        anchors.fill: parent
        radius: root.radius
        tintColor: root._shown
        tintAmount: root.tint
        press: root.press
        Behavior on press { NumberAnimation { duration: root.look.ms(250); easing.type: Easing.OutCubic } }
        Behavior on tintAmount { NumberAnimation { duration: root.look.ms(180) } }
    }
}
