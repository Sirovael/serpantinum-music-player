import QtQuick
import "Icons.js" as Icons

// Previous, play and next for the widgets
Row {
    id: root

    property var widget: null
    property real size: widget.u(42)
    property bool love: false
    spacing: size * 0.2

    RoundButton {
        anchors.verticalCenter: parent.verticalCenter
        plugin: root.widget.plugin
        size: Math.round(root.size * 0.76)
        icon: Icons.previous
        nudge: -1
        enabled: root.widget.usable
        onClicked: root.widget.main.previous()
    }
    PlayButton {
        width: root.size
        height: root.size
        plugin: root.widget.plugin
        playing: root.widget.playing
        kick: root.widget.playing ? root.widget.main.kick : 0
        enabled: root.widget.usable
        onClicked: root.widget.main.toggle()
    }
    RoundButton {
        anchors.verticalCenter: parent.verticalCenter
        plugin: root.widget.plugin
        size: Math.round(root.size * 0.76)
        icon: Icons.next
        nudge: 1
        enabled: root.widget.usable
        onClicked: root.widget.main.next()
    }
    RoundButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.love && root.widget.song !== null
        plugin: root.widget.plugin
        size: Math.round(root.size * 0.76)
        icon: on ? Icons.heart : Icons.heartOff
        on: root.widget.song !== null && root.widget.song.loved === true
        spin: 360
        enabled: root.widget.usable
        onClicked: root.widget.main.love(root.widget.song)
    }
}
