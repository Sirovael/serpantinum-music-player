import QtQuick
import QtQuick.Layouts
import qs.sdk

// One thin line for the edge of the screen
WidgetBase {
    id: root

    plannedWidth: 460
    plannedHeight: 72
    minWidth: 220
    minHeight: 44
    maxWidth: 1600
    maxHeight: 140
    minAspect: 3.4
    maxAspect: 20
    property bool seek: true
    property bool sound: true
    property string time: "none"        // or "both", "left"

    face: Item {
        SoundLine {
            visible: root.sound
            anchors.fill: parent
            anchors.margins: root.u(2)
            plugin: root.plugin
            live: root.live
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: root.u(10)
            anchors.rightMargin: root.u(14)
            spacing: root.u(12)

            CookieCover {
                Layout.preferredWidth: root.u(54)
                Layout.preferredHeight: root.u(54)
                plugin: root.plugin
                source: root.main.coverOf(root.song)
                form: root.look.form(0)
                tile: root.look.all.coverStyle === "tile"
                turning: root.playing
                turnTime: root.look.turnTime
                scale: Math.max(0, root.intro) * (1 + (root.playing ? root.main.kick : 0) * 0.06)
                TapHandler { enabled: root.usable; onTapped: root.act() }
            }
            WidgetText {
                Layout.preferredWidth: root.u(150)
                Layout.fillWidth: true
                widget: root
                size: root.u(15)
            }
            SeekBar {
                visible: root.seek
                Layout.preferredWidth: root.u(110)
                Layout.fillWidth: true
                Layout.preferredHeight: root.u(22)
                enabled: root.usable
                plugin: root.plugin
                live: root.live
            }
            PluginText {
                visible: text !== ""
                text: root.clock(root.time)
                color: root.look.sub
                font.pixelSize: Math.max(8, root.u(12) * root.textSize / 100)
            }
            WidgetControls {
                widget: root
                size: root.u(36)
            }
        }
    }
}
