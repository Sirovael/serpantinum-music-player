import QtQuick
import qs.sdk
import "Icons.js" as Icons

// The cover with the song running around it
WidgetBase {
    id: root

    plannedWidth: 220
    plannedHeight: 260
    minWidth: 80
    minHeight: 80
    maxWidth: 800
    maxHeight: 900
    minAspect: 0.5
    maxAspect: 1.6
    card: false
    controls: false
    needs: sound ? ["watchers"] : ["glances"]
    property bool words: true
    property string time: "none"        // or "both", "left"
    property bool button: true
    property bool sound: false
    property real thick: 100

    face: Item {
        id: all
        readonly property real below: text.visible || clock.visible ? words.height + root.u(6) : 0

        CookieCover {
            id: cover
            anchors.horizontalCenter: parent.horizontalCenter
            y: (parent.height - all.below - height) / 2
            width: Math.max(1, Math.min(parent.width, parent.height - all.below)) * (root.sound ? 0.68 : 0.84)
            height: width
            plugin: root.plugin
            source: root.main.coverOf(root.song)
            icon: button.shown ? "" : Icons.note
            form: root.look.form(0)
            tile: root.look.all.coverStyle === "tile"
            turning: root.playing && root.look.all.spin === true
            turnTime: root.look.turnTime
            spin: (1 - root.intro) * -140
            scale: Math.max(0, 0.6 + 0.4 * root.intro) * (1 + (root.sound && root.playing ? root.main.kick : 0) * 0.05)
            TapHandler { enabled: root.usable; onTapped: root.act() }
        }
        Loader {
            anchors.fill: cover
            active: root.sound && root.live
            sourceComponent: SoundRing {
                plugin: root.plugin
                active: root.playing
                cookie: cover.cookie
                tile: cover.tile
                degrees: cover.turn
            }
        }
        SongRing {
            anchors.fill: cover
            widget: root
            target: cover
            strong: root.thick / 100
        }
        PlayButton {
            id: button
            readonly property bool shown: root.button && (root.hovered || !root.playing)
            anchors.centerIn: cover
            width: cover.width * 0.34
            height: width
            visible: opacity > 0.01
            opacity: shown ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: root.look.ms(220) } }
            enabled: root.usable && root.button
            plugin: root.plugin
            playing: root.playing
            onClicked: root.main.toggle()
        }
        Column {
            id: words
            anchors.bottom: parent.bottom
            x: root.u(8)
            width: parent.width - 2 * x
            WidgetText {
                id: text
                width: parent.width
                visible: root.words
                widget: root
                align: Text.AlignHCenter
            }
            PluginText {
                id: clock
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                visible: text !== ""
                text: root.clock(root.time)
                color: root.look.sub
                font.pixelSize: Math.max(8, root.u(12) * root.textSize / 100)
            }
        }
    }
}
