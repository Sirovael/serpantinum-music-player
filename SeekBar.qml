import QtQuick
import qs.reusables

// Where the song is: the shell's wave, a plain line, or blocks like a sound file
Loader {
    id: root

    property var plugin: null
    readonly property var main: plugin.main
    readonly property var look: main.look
    property bool live: true

    sourceComponent: look.all.seek === "blocks" ? blocks : look.all.seek === "line" ? line : wave

    Component {
        id: wave
        WavySeekBar {
            enabled: root.main.current !== null
            to: Math.max(1, root.main.length)
            value: root.main.position
            playing: root.main.playing
            active: root.live
            waveColor: root.look.accentText
            onMoved: value => root.main.seek(value)
        }
    }

    Component {
        id: line
        Item {
            Draggable {
                property real wanted: 0
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: root.plugin.s(10)
                enabled: root.main.current !== null
                from: 0
                to: Math.max(1, root.main.length)
                value: root.main.position
                accentColor: root.look.accent
                handleColor: root.look.text
                backgroundColor: Qt.alpha(root.look.surface2, root.look.see)
                valueFormatter: value => root.main.clock(value)
                onMoved: value => {
                    wanted = value;
                    if (!isDragging) root.main.seek(value);
                }
                onDragFinished: root.main.seek(wanted)
            }
        }
    }

    Component {
        id: blocks
        Item {
            id: strip
            readonly property int count: Math.max(12, Math.floor(width / root.plugin.s(6.5)))
            readonly property real part: root.main.length > 0 ? root.main.position / root.main.length : 0
            property real at: area.pressed ? Math.max(0, Math.min(1, area.mouseX / width)) : part

            // Not the real loudness of the song, but always the same picture for the same song
            readonly property var heights: {
                let seed = 7;
                for (const letter of root.main.path) seed = (seed * 31 + letter.charCodeAt(0)) % 2147483647;
                const out = [];
                for (let i = 0; i < count; i++) {
                    seed = seed * 48271 % 2147483647;
                    out.push(0.28 + 0.72 * Math.abs(Math.sin(i * 0.7 + seed % 7)) * (0.35 + 0.65 * (seed % 1000) / 1000));
                }
                return out;
            }

            Row {
                anchors.fill: parent
                spacing: Math.max(1, parent.width / strip.count * 0.36)
                Repeater {
                    model: strip.count
                    Rectangle {
                        required property int index
                        readonly property real own: (index + 0.5) / strip.count
                        readonly property bool here: Math.abs(own - strip.at) < 1.2 / strip.count
                        anchors.verticalCenter: parent.verticalCenter
                        width: strip.width / strip.count - parent.spacing
                        height: strip.height * strip.heights[index] * (here && root.main.playing ? 1.25 : area.containsMouse ? 1 : 0.86)
                        radius: width / 2
                        color: own <= strip.at ? root.look.accentText : Qt.alpha(root.look.text, 0.22)
                        Behavior on height { NumberAnimation { duration: root.look.ms(420); easing.type: Easing.OutBack } }
                        Behavior on color { ColorAnimation { duration: root.look.ms(200) } }
                    }
                }
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                enabled: root.main.current !== null
                cursorShape: Qt.PointingHandCursor
                onReleased: root.main.seek(Math.max(0, Math.min(1, mouseX / width)) * root.main.length)
            }
        }
    }
}
