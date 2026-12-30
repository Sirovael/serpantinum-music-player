import QtQuick
import QtQuick.Layouts
import qs.sdk
import qs.reusables
import "Icons.js" as Icons

// Lyrics and queue, side by side when there is room, and the quick switches for sleep, speed and bass
Item {
    id: root

    property var plugin: null
    property var main: null
    property var host: null
    readonly property var look: main.look
    property bool live: true
    property int part: 0
    readonly property bool wide: width > plugin.s(720)
    readonly property var naps: [0, 15, 30, 45, 60, 90, -1]
    readonly property var speeds: [100, 125, 150, 200, 75]

    function after(list, value) { return list[(list.indexOf(value) + 1) % list.length]; }
    property int nap: 0

    // The timer can also end by itself
    readonly property bool sleepy: main.sleepAt > 0 || main.sleepSong
    onSleepyChanged: if (!sleepy) nap = 0

    ColumnLayout {
        anchors.fill: parent
        spacing: root.plugin.s(10)

        Flow {
            Layout.fillWidth: true
            spacing: root.plugin.s(8)

            Chip {
                plugin: root.plugin
                visible: !root.wide
                on: root.part === 0
                icon: Icons.lyrics
                text: root.plugin.t("lyrics", "Lyrics")
                onClicked: root.part = 0
            }
            Chip {
                plugin: root.plugin
                visible: !root.wide
                on: root.part === 1
                icon: Icons.queue
                text: root.plugin.t("queue", "Queue")
                onClicked: root.part = 1
            }
            Rectangle {
                visible: !root.wide
                width: 1
                height: root.plugin.s(30)
                color: Qt.alpha(root.look.text, 0.15)
            }
            Chip {
                plugin: root.plugin
                on: root.sleepy
                icon: Icons.sleep
                text: root.main.sleepSong ? root.plugin.t("sleep_song", "After this song") : root.main.sleepAt > 0 ? root.main.clock(root.main.sleepLeft) : root.plugin.t("sleep", "Sleep")
                onClicked: {
                    root.nap = root.after(root.naps, root.nap);
                    root.main.sleepIn(root.nap);
                }
            }
            Chip {
                plugin: root.plugin
                on: root.look.all.playSpeed !== 100
                icon: Icons.speed
                text: (root.look.all.playSpeed / 100) + "×"
                onClicked: root.look.set("playSpeed", root.after(root.speeds, root.look.all.playSpeed))
            }
            Chip {
                plugin: root.plugin
                on: root.look.all.bassGain > 0
                icon: Icons.equalizer
                text: root.plugin.t("bass", "Bass")
                onClicked: root.look.set("bassGain", root.look.all.bassGain > 0 ? 0 : 6)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: root.plugin.s(14)

            Card {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                visible: root.wide || root.part === 0
                plugin: root.plugin
                LyricsPane {
                    anchors.fill: parent
                    anchors.margins: root.plugin.s(6)
                    plugin: root.plugin
                    live: root.live && parent.visible
                }
            }
            QueuePane {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                visible: root.wide || root.part === 1
                plugin: root.plugin
                host: root.host
                live: root.live && visible
            }
        }
    }
}
