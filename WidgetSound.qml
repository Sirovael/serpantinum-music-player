import QtQuick

// The sound, large, with the song in front of it
WidgetBase {
    id: root

    plannedWidth: 520
    plannedHeight: 200
    minWidth: 220
    minHeight: 90
    maxWidth: 1920
    maxHeight: 700
    minAspect: 1.4
    maxAspect: 9
    card: false
    property bool wave: false
    property bool words: true
    property bool flip: false
    property real bars: 0               // 0 takes the number from the player
    property real loud: 100

    face: Item {
        SoundBars {
            id: bars
            anchors.fill: parent
            anchors.margins: root.card ? root.u(12) : 0
            plugin: root.plugin
            live: root.live
            wave: root.wave
            count: root.bars > 0 ? root.bars : root.look.all.visCount
            tall: height * Math.min(0.92, 0.66 * root.look.all.visStrength * root.loud / 10000)
            transform: Scale { origin.y: bars.height / 2; yScale: root.flip ? -1 : 1 }
        }
        WidgetText {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: root.u(20)
            y: root.flip ? parent.height - height - root.u(14) : root.u(14)
            visible: root.words
            opacity: Math.max(0, Math.min(1, root.intro))
            widget: root
            size: root.u(24)
            align: Text.AlignHCenter
        }
        TapHandler { enabled: root.usable; onTapped: root.act() }
    }
}
