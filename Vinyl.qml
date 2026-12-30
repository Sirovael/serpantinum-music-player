import QtQuick
import QtQuick.Shapes

// A record with the cover as its label. The arm swings onto it when the music plays.
Item {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property alias source: label.source
    property alias icon: label.icon
    property bool turning: false
    property int turnTime: 4000
    property real spin: 0

    Item {
        id: disc
        anchors.fill: parent
        property real angle: 0
        rotation: angle + root.spin

        NumberAnimation on angle {
            from: 0
            to: 360
            duration: root.turnTime
            loops: Animation.Infinite
            running: root.visible && root.look.moves
            paused: running && !root.turning
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "#131318"
            border.width: Math.max(1, width * 0.008)
            border.color: Qt.alpha(root.look.accent, 0.35)
            antialiasing: true
        }

        Repeater {
            model: 7
            Rectangle {
                required property int index
                anchors.centerIn: parent
                width: disc.width * (0.54 + index * 0.062)
                height: width
                radius: width / 2
                color: "transparent"
                border.width: Math.max(1, disc.width * 0.0035)
                border.color: Qt.rgba(1, 1, 1, index % 2 ? 0.05 : 0.1)
                antialiasing: true
            }
        }

        CookieCover {
            id: label
            anchors.centerIn: parent
            width: disc.width * 0.47
            height: width
            plugin: root.plugin
            form: [1, 0]
        }

        Rectangle {
            anchors.centerIn: parent
            width: disc.width * 0.045
            height: width
            radius: width / 2
            color: root.look.base
            border.width: Math.max(1, width * 0.12)
            border.color: Qt.rgba(1, 1, 1, 0.25)
        }
    }

    // Light on the grooves stays where it is while the record turns
    Shape {
        anchors.fill: parent
        opacity: 0.9
        ShapePath {
            strokeWidth: -1
            fillGradient: ConicalGradient {
                centerX: root.width / 2
                centerY: root.height / 2
                angle: 40
                GradientStop { position: 0; color: "#00ffffff" }
                GradientStop { position: 0.09; color: "#26ffffff" }
                GradientStop { position: 0.18; color: "#00ffffff" }
                GradientStop { position: 0.5; color: "#00ffffff" }
                GradientStop { position: 0.59; color: "#1cffffff" }
                GradientStop { position: 0.68; color: "#00ffffff" }
                GradientStop { position: 1; color: "#00ffffff" }
            }
            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.width * 0.49
                radiusY: root.width * 0.49
                sweepAngle: 360
            }
            PathAngleArc {
                moveToStart: true
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.width * 0.24
                radiusY: root.width * 0.24
                sweepAngle: 360
            }
        }
    }

    Item {
        id: arm
        x: root.width * 0.94
        y: root.height * 0.04
        rotation: root.turning ? 24 : 2
        Behavior on rotation { NumberAnimation { duration: root.look.ms(900); easing.type: Easing.OutBack; easing.overshoot: root.look.over(1.2) } }

        Rectangle {
            x: -width / 2
            width: root.width * 0.022
            height: root.height * 0.5
            radius: width / 2
            color: root.look.sub
            antialiasing: true
        }
        Rectangle {
            x: -width / 2
            y: root.height * 0.46
            width: root.width * 0.05
            height: root.height * 0.09
            radius: width * 0.3
            color: root.look.accent
            antialiasing: true
        }
        Rectangle {
            x: -width / 2
            y: -width / 2
            width: root.width * 0.1
            height: width
            radius: width / 2
            color: root.look.surface2
            border.width: Math.max(1, width * 0.12)
            border.color: root.look.accent
            antialiasing: true
        }
    }
}
