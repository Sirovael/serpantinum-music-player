import QtQuick
import Quickshell
import qs.sdk

// The time on the cover, with the song or the sound running around it
WidgetBase {
    id: root

    plannedWidth: 260
    plannedHeight: 260
    minWidth: 110
    minHeight: 110
    maxWidth: 900
    maxHeight: 900
    minAspect: 0.7
    maxAspect: 1.4
    card: false
    needs: around === "sound" ? ["watchers"] : around === "song" ? ["glances"] : []
    property string hours: "24"         // or "12", and with "s" behind it also the seconds
    readonly property bool seconds: hours.endsWith("s")
    property bool date: true
    property bool words: true
    property bool picture: true
    property string around: "song"      // or "sound", "none"

    face: Item {
        SystemClock {
            id: now
            enabled: root.live
            precision: root.seconds ? SystemClock.Seconds : SystemClock.Minutes
        }

        Item {
            id: dial
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height) * (root.around === "sound" ? 0.72 : 0.88)
            height: width
            scale: Math.max(0, 0.6 + 0.4 * root.intro)
            readonly property real letter: width / 100 * root.textSize / 100

            CookieCover {
                id: cover
                anchors.fill: parent
                visible: root.picture && ready
                opacity: root.surfaceOpacity
                plugin: root.plugin
                source: root.main.coverOf(root.song)
                form: root.look.form(0)
                tile: root.look.all.coverStyle === "tile"
                turning: root.playing && root.look.all.spin === true
                turnTime: root.look.turnTime
            }
            // Keeps the time readable on every cover
            Cookie {
                anchors.fill: parent
                visible: !cover.tile
                rotation: cover.turn
                form: cover.form
                color: Qt.alpha(root.look.base, (cover.visible ? 0.6 : root.look.see) * root.surfaceOpacity)
            }
            Rectangle {
                anchors.fill: parent
                visible: cover.tile
                radius: cover.corner
                color: Qt.alpha(root.look.base, (cover.visible ? 0.6 : root.look.see) * root.surfaceOpacity)
            }
            Loader {
                anchors.fill: parent
                active: root.around === "song"
                sourceComponent: SongRing { widget: root; target: cover }
            }
            Loader {
                anchors.fill: parent
                active: root.around === "sound" && root.live
                sourceComponent: SoundRing {
                    plugin: root.plugin
                    active: root.playing
                    cookie: cover.cookie
                    tile: cover.tile
                    degrees: cover.turn
                }
            }

            Column {
                anchors.centerIn: parent
                width: parent.width * 0.76

                PluginText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    visible: root.date
                    text: now.date.toLocaleDateString(Qt.locale(), "ddd d MMM")
                    color: root.look.accentText
                    font.pixelSize: Math.max(7, 7.5 * dial.letter)
                    font.weight: Font.Bold
                }
                PluginText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    // Qt counts to 12 only when AM or PM is asked for too
                    text: root.hours.startsWith("12") ? Qt.formatTime(now.date, root.seconds ? "h:mm:ss AP" : "h:mm AP").split(" ")[0] : Qt.formatTime(now.date, root.seconds ? "HH:mm:ss" : "HH:mm")
                    color: root.look.text
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 7
                    font.pixelSize: Math.max(8, 27 * dial.letter)
                    font.weight: Font.Black
                    font.features: ({ "tnum": 1 })
                }
                WidgetText {
                    width: parent.width
                    visible: root.words && root.song !== null
                    widget: root
                    size: dial.width * 0.075
                    align: Text.AlignHCenter
                }
            }
            TapHandler { enabled: root.usable; onTapped: root.act() }
        }
    }
}
