import QtQuick
import qs.sdk

// A round player button. Petals open behind it under the pointer and stay open while it is on.
Item {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property int size: Math.round(plugin.s(32))
    property alias icon: button.icon
    property alias pressed: button.pressed
    property bool on: false
    property int nudge: 0           // which way the icon jumps: -1 left, 1 right
    property int spin: 0            // how far the button turns when it is clicked
    readonly property bool hovered: button.isHoveredOrHighlighted
    signal clicked()

    implicitWidth: size
    implicitHeight: size

    property real open: hovered ? 1 : on ? 0.7 : 0
    Behavior on open { NumberAnimation { duration: root.look.ms(520); easing.type: Easing.OutBack; easing.overshoot: root.look.over(2.4) } }

    Cookie {
        anchors.centerIn: parent
        width: root.size * (0.9 + 0.36 * root.open)
        height: width
        visible: root.open > 0.01
        color: Qt.alpha(root.look.accent, 0.38)
        form: [8, 0.1]

        RotationAnimation on rotation {
            running: root.visible && root.look.moves && root.hovered
            loops: Animation.Infinite
            from: 0
            to: 360
            duration: root.look.ms(7000)
        }
    }

    PluginIconButton {
        id: button
        anchors.fill: parent
        size: root.size
        iconFontSize: Math.round(root.size * 0.52)
        cornerRadius: root.size / 2
        accentColor: root.on ? root.look.accent : root.look.surface1
        textColor: root.on ? root.look.ink : root.look.text
        bgOpacity: root.look.buttonSee
        onClicked: {
            if (root.nudge !== 0) jump.restart();
            if (root.spin !== 0) turn.restart();
            root.clicked();
        }
    }

    SequentialAnimation {
        id: jump
        NumberAnimation { target: button; property: "iconOffsetX"; to: root.nudge * root.size * 0.2; duration: root.look.ms(110); easing.type: Easing.OutQuad }
        NumberAnimation { target: button; property: "iconOffsetX"; to: 0; duration: root.look.ms(520); easing.type: Easing.OutElastic }
    }

    NumberAnimation {
        id: turn
        target: button
        property: "rotation"
        from: 0
        to: root.spin
        duration: root.look.ms(640)
        easing.type: Easing.OutBack
        onFinished: button.rotation = 0
    }
}
