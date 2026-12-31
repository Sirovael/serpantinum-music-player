import QtQuick
import "Icons.js" as Icons

// Previous, play and next for the widgets, and shuffle, repeat and love when there should be more. They
// get smaller when they don't fit into `room`, and keep their place while they hide.
Grid {
    id: root

    property var widget: null
    readonly property var main: widget.main
    readonly property bool more: widget.moreControls
    property bool upright: false
    property real size: widget.u(42)
    property real room: 100000
    readonly property real fit: Math.max(8, Math.min(size, room / (more ? 5.8 : 2.92)))

    property real shown: widget.showControls ? 1 : 0
    Behavior on shown { NumberAnimation { duration: root.widget.look.ms(340); easing.type: Easing.OutBack } }
    visible: widget.controls
    opacity: Math.max(0, Math.min(1, shown))
    enabled: widget.usable && shown > 0.5
    scale: 0.85 + 0.15 * shown

    columns: upright ? 1 : 6
    spacing: fit * 0.2
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter

    component Small: RoundButton {
        plugin: root.widget.plugin
        size: Math.round(root.fit * 0.76)
    }

    Small {
        visible: root.more
        icon: Icons.shuffle
        on: root.main.shuffle
        onClicked: root.main.setShuffle(!root.main.shuffle)
    }
    Small {
        icon: Icons.previous
        nudge: -1
        onClicked: root.main.previous()
    }
    PlayButton {
        width: root.fit
        height: root.fit
        plugin: root.widget.plugin
        playing: root.widget.playing
        kick: root.widget.playing ? root.main.kick : 0
        onClicked: root.main.toggle()
    }
    Small {
        icon: Icons.next
        nudge: 1
        onClicked: root.main.next()
    }
    Small {
        visible: root.more
        icon: root.main.repeat === "one" ? Icons.repeatOne : Icons.repeat
        on: root.main.repeat !== "off"
        spin: 180
        onClicked: root.main.nextRepeat()
    }
    Small {
        readonly property var song: root.widget.song
        visible: root.more
        icon: on ? Icons.heart : Icons.heartOff
        on: song !== null && song.loved === true
        spin: 360
        onClicked: root.main.love(song)
    }
}
