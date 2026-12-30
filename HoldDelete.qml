import QtQuick
import qs.reusables
import "Icons.js" as Icons

// Fills up while it is held, so nothing goes with one stray click
Item {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property bool present: true
    property int size: Math.round(plugin.s(32))
    property color baseColor: look.surface1
    readonly property bool hovered: button.isHoveredOrHighlighted
    signal triggered()

    property real presence: present ? 1 : 0
    Behavior on presence { NumberAnimation { duration: root.present ? 440 : 150; easing.type: root.present ? Easing.OutBack : Easing.InCubic; easing.overshoot: root.look.over(2.2) } }

    implicitWidth: size * Math.min(1, presence)
    implicitHeight: size
    visible: presence > 0.02

    FillButton {
        id: button
        anchors.centerIn: parent
        width: root.size
        height: root.size
        scale: root.presence
        opacity: Math.min(1, root.presence)
        horizontalPadding: 0
        cornerRadius: Math.min(root.look.radius, root.size / 2)
        buttonIcon: Icons.trash
        iconFontSize: Math.round(root.size * 0.5)
        accentColor: root.look.red
        baseColor: root.baseColor
        hoverColor: root.look.surface2
        bgOpacity: root.look.buttonSee
        onTriggered: root.triggered()

        // shakes its head when the pointer arrives
        onIsHoveredOrHighlightedChanged: if (isHoveredOrHighlighted) shake.restart()
        SequentialAnimation {
            id: shake
            NumberAnimation { target: button; property: "rotation"; to: -11; duration: root.look.ms(80) }
            NumberAnimation { target: button; property: "rotation"; to: 9; duration: root.look.ms(90) }
            NumberAnimation { target: button; property: "rotation"; to: 0; duration: root.look.ms(360); easing.type: Easing.OutElastic }
        }
    }
}
