import QtQuick
import Quickshell.Widgets

// The loose shapes that Material cards have in their corners. They grow in, sway, and move with the music.
ClippingRectangle {
    id: root

    property var plugin: null
    readonly property var main: plugin.main
    readonly property var look: main.look
    property real unit: plugin.s(1)
    property bool live: true
    property real intro: 1
    readonly property bool moving: live && visible && main.playing
    readonly property real bass: moving ? main.bass : 0

    color: "transparent"
    visible: look.all.splats === true

    property real sway: 0
    SequentialAnimation on sway {
        running: root.live && root.visible && root.look.moves
        paused: running && !root.moving
        loops: Animation.Infinite
        NumberAnimation { from: 0; to: 1; duration: Math.max(1000, root.look.ms(5200)); easing.type: Easing.InOutSine }
        NumberAnimation { from: 1; to: 0; duration: Math.max(1000, root.look.ms(5200)); easing.type: Easing.InOutSine }
    }

    component Splat: Cookie {
        id: splat
        property real delay: 0
        property real beat: 1 + root.bass * 0.16
        Behavior on beat { SpringAnimation { spring: 4.2; damping: 0.4; epsilon: 0.001 } }
        height: width
        scale: beat * Math.max(0, Math.min(1.2, root.intro * (1 + delay) - delay))
        color: root.look.strong
    }

    Splat {
        width: root.unit * 92
        x: root.width - width * 0.58
        y: -height * 0.44
        rotation: 24 + root.sway * 34
        form: [3, 0.17]
    }

    Splat {
        delay: 0.5
        width: root.unit * 9
        x: root.width - root.unit * (72 + 5 * root.sway)
        y: root.unit * (7 + 4 * root.sway)
        form: [1, 0]
    }

    Splat {
        delay: 0.9
        width: root.unit * 6
        x: root.width - root.unit * (15 - 4 * root.sway)
        y: root.unit * (58 + 7 * root.sway)
        form: [1, 0]
    }

    Splat {
        delay: 0.3
        width: root.unit * 54
        x: root.width - root.unit * (40 + 6 * root.sway)
        y: root.height - height * 0.34
        rotation: 40 - root.sway * 46
        color: Qt.alpha(root.look.accent, 0.32)
        form: [3, 0.16]
    }
}
