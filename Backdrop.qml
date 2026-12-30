import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell.Widgets
import qs.reusables

// What lies behind the cover and the buttons: drifting lights, the blurred cover, or one glow that
// breathes with the bass
ClippingRectangle {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    readonly property var main: plugin.main
    property bool live: true
    property real intro: 1
    readonly property bool moving: live && visible && main.playing
    readonly property string kind: look.all.backdrop
    readonly property real strength: look.all.backdropStrength / 100

    color: "transparent"

    component Light: Shape {
        id: light
        property color tone: root.look.accent
        property real part: 1       // how strong this one is
        height: width
        opacity: root.strength * part * Math.max(0, Math.min(1, root.intro))
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: light.width / 2
                centerY: light.width / 2
                focalX: centerX
                focalY: centerY
                centerRadius: light.width / 2
                GradientStop { position: 0; color: Qt.alpha(light.tone, 0.85) }
                GradientStop { position: 0.45; color: Qt.alpha(light.tone, 0.32) }
                GradientStop { position: 1; color: Qt.alpha(light.tone, 0) }
            }
            PathAngleArc {
                centerX: light.width / 2
                centerY: light.width / 2
                radiusX: light.width / 2
                radiusY: light.width / 2
                sweepAngle: 360
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.kind === "aurora"
        sourceComponent: Item {
            id: sky
            property real t: 0
            readonly property real w: Math.max(width, height * 0.8)

            NumberAnimation on t {
                from: 0
                to: Math.PI * 2
                duration: Math.max(4000, root.look.ms(26000))
                loops: Animation.Infinite
                running: root.live && root.visible && root.look.moves
                paused: running && !root.moving
            }

            Light {
                width: sky.w * 1.25
                x: sky.width * (0.5 + 0.34 * Math.sin(sky.t)) - width / 2
                y: sky.height * (0.18 + 0.14 * Math.cos(sky.t * 2)) - height / 2
                scale: 1 + root.main.bass * 0.16
                Behavior on scale { SpringAnimation { spring: 3.6; damping: 0.4; epsilon: 0.001 } }
            }
            Light {
                width: sky.w * 1.05
                tone: root.look.second
                part: 0.8
                x: sky.width * (0.5 + 0.42 * Math.cos(sky.t + 1)) - width / 2
                y: sky.height * (0.62 + 0.2 * Math.sin(sky.t * 2 + 1)) - height / 2
            }
            Light {
                width: sky.w * 0.95
                tone: root.look.strong
                part: 0.75
                x: sky.width * (0.5 + 0.4 * Math.sin(sky.t * 2 + 3)) - width / 2
                y: sky.height * (0.95 + 0.12 * Math.cos(sky.t + 2)) - height / 2
                scale: 1 + root.main.kick * 0.14
                Behavior on scale { SpringAnimation { spring: 3.6; damping: 0.4; epsilon: 0.001 } }
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.kind === "glow"
        sourceComponent: Item {
            id: hearth
            Light {
                width: Math.max(hearth.width, hearth.height) * 1.35
                x: (hearth.width - width) / 2
                y: hearth.height * 0.36 - height / 2
                scale: 0.92 + root.main.bass * 0.26
                Behavior on scale { SpringAnimation { spring: 4; damping: 0.42; epsilon: 0.001 } }
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.kind === "cover"
        sourceComponent: Item {
            id: photo
            readonly property string wanted: root.main.coverOf(root.main.current)
            property bool second: false
            onWantedChanged: swap()
            Component.onCompleted: swap()

            // Two pictures take turns, so a new cover fades over the old one
            function swap() {
                second = !second;
                (second ? b : a).source = wanted;
            }

            component Blurred: Item {
                id: blurred
                property alias source: small.source
                anchors.fill: parent
                Behavior on opacity { NumberAnimation { duration: root.look.ms(900); easing.type: Easing.InOutQuad } }
                BoundedImage {
                    id: small
                    anchors.fill: parent
                    anchors.margins: -root.width * 0.12
                    fillMode: Image.PreserveAspectCrop
                    visible: false
                }
                MultiEffect {
                    anchors.fill: small
                    source: small
                    visible: small.status === Image.Ready
                    autoPaddingEnabled: false
                    blurEnabled: true
                    blur: 1
                    blurMax: 64
                    blurMultiplier: 1.4
                    saturation: 0.25
                    brightness: root.look.dark ? -0.08 : 0.12
                }
            }

            opacity: root.strength * Math.max(0, Math.min(1, root.intro))
            Blurred { id: a; opacity: photo.second ? 0 : 1 }
            Blurred { id: b; opacity: photo.second ? 1 : 0 }
        }
    }

    // Keeps the text readable, whatever the picture is
    Rectangle {
        anchors.fill: parent
        visible: root.kind !== "plain"
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(root.look.base, root.kind === "cover" ? 0.22 : 0.05) }
            GradientStop { position: 0.55; color: Qt.alpha(root.look.base, root.kind === "cover" ? 0.4 : 0.14) }
            GradientStop { position: 1; color: Qt.alpha(root.look.base, root.kind === "cover" ? 0.72 : 0.4) }
        }
    }
}
