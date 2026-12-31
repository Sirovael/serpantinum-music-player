import QtQuick

// A record player: the disc turns, the arm moves, and the text is below
WidgetBase {
    id: root

    plannedWidth: 260
    plannedHeight: 320
    minWidth: 130
    minHeight: 160
    maxWidth: 640
    maxHeight: 780
    minAspect: 0.6
    maxAspect: 1.3
    property bool words: true
    property bool seek: false
    readonly property real below: (words ? 8 + 34 * textSize / 100 : 0) + (seek ? 26 : 0) + (controls ? 44 : 0) + 30

    face: Item {
        Vinyl {
            id: disc
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.u(16)
            width: Math.min(parent.width - root.u(44), parent.height - root.u(root.below))
            height: width
            plugin: root.plugin
            source: root.main.coverOf(root.song)
            turning: root.playing
            turnTime: Math.max(1500, Math.min(6000, root.look.turnTime))
            spin: (1 - root.intro) * -200
            scale: Math.max(0, 0.6 + 0.4 * root.intro) * (1 + (root.playing ? root.main.kick : 0) * 0.02)
            TapHandler { enabled: root.usable; onTapped: root.act() }
        }
        WidgetText {
            id: text
            anchors.top: disc.bottom
            anchors.topMargin: root.u(8)
            height: root.words ? implicitHeight : 0
            visible: root.words
            x: root.u(14)
            width: parent.width - 2 * x
            widget: root
            align: Text.AlignHCenter
        }
        SeekBar {
            id: line
            anchors.top: text.bottom
            anchors.topMargin: root.seek ? root.u(4) : 0
            x: root.u(18)
            width: parent.width - 2 * x
            height: root.seek ? root.u(22) : 0
            visible: root.seek
            enabled: root.usable
            plugin: root.plugin
            live: root.live
        }
        WidgetControls {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: line.bottom
            anchors.topMargin: root.u(5)
            room: parent.width - root.u(28)
            widget: root
            size: root.u(38)
        }
    }
}
