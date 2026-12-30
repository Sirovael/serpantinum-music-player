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

    face: Item {
        SoundBars {
            anchors.fill: parent
            anchors.margins: root.card ? root.u(12) : 0
            plugin: root.plugin
            live: root.live
            wave: root.wave
            tall: height * Math.min(0.92, 0.66 * root.look.all.visStrength / 100)
        }
        WidgetText {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: root.u(20)
            y: root.u(14)
            opacity: Math.max(0, Math.min(1, root.intro))
            widget: root
            size: root.u(24)
            align: Text.AlignHCenter
        }
        TapHandler { enabled: root.usable; onTapped: root.openPlayer() }
    }
}
