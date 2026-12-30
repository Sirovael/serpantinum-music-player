import QtQuick
import qs.sdk

// A small button that pops in and out and makes room for itself while it does
Item {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property bool present: true
    property int size: Math.round(plugin.s(32))
    property alias icon: button.icon
    property bool accent: false
    property color baseColor: look.surface1
    property bool bounce: false     // for buttons that point down, such as download
    signal clicked()

    property real presence: present ? 1 : 0
    Behavior on presence { NumberAnimation { duration: root.look.ms(root.present ? 380 : 150); easing.type: root.present ? Easing.OutBack : Easing.InCubic; easing.overshoot: root.look.over(2.2) } }

    implicitWidth: size * Math.min(1, presence)
    implicitHeight: size
    visible: presence > 0.02

    PluginIconButton {
        id: button
        anchors.centerIn: parent
        size: root.size
        iconFontSize: Math.round(root.size * 0.5)
        scale: root.presence
        opacity: Math.min(1, root.presence)
        cornerRadius: Math.min(root.look.radius, size / 2)
        accentColor: root.accent ? root.look.accent : root.baseColor
        textColor: root.accent ? root.look.ink : root.look.text
        bgOpacity: root.accent ? 1 : root.look.buttonSee
        onClicked: {
            if (root.bounce) drop.restart();
            root.clicked();
        }
        onIsHoveredOrHighlightedChanged: if (isHoveredOrHighlighted && root.bounce) drop.restart()
    }

    SequentialAnimation {
        id: drop
        NumberAnimation { target: button; property: "iconOffsetY"; to: root.size * 0.16; duration: root.look.ms(130); easing.type: Easing.OutQuad }
        NumberAnimation { target: button; property: "iconOffsetY"; to: 0; duration: root.look.ms(480); easing.type: Easing.OutBounce }
    }
}
