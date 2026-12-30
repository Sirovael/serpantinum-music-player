import QtQuick
import QtQuick.Layouts
import qs.sdk
import qs.reusables
import "Icons.js" as Icons

// The left side of the player: cover, song, seek bar and buttons
Card {
    id: root

    property var main: null
    property bool shown: false
    property string size: "player"
    readonly property bool roomy: size !== "player"
    property real introCover: 1
    property real introText: 1
    property real introControls: 1


    // The buttons come in one after another
    function stage(order) { return Math.max(0, Math.min(1.15, introControls * (1 + order * 0.35) - order * 0.35)); }

    baseColor: look.panel

    Backdrop {
        anchors.fill: parent
        radius: root.radius
        plugin: root.plugin
        live: root.shown
        intro: root.introText
    }

    SoundLine {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: parent.height * 0.42
        plugin: root.plugin
        live: root.shown
    }

    Splats {
        anchors.fill: parent
        radius: root.radius
        plugin: root.plugin
        live: root.shown
        intro: root.introCover
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.plugin.s(18)
        spacing: 0

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            BigCover {
                anchors.centerIn: parent
                // The buttons in the corner make the top look fuller than it is
                anchors.verticalCenterOffset: Math.max(0, Math.min(root.plugin.s(14), (parent.height - height) / 2))
                width: Math.min(parent.width, parent.height, root.plugin.s(root.size === "large" ? 340 : 270))
                height: width
                plugin: root.plugin
                live: root.shown
                intro: root.introCover
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: root.plugin.s(8)
            spacing: root.plugin.s(2)
            opacity: root.introText
            transform: Translate { y: (1 - root.introText) * root.plugin.s(16) }

            SlidingText {
                Layout.fillWidth: true
                look: root.look
                text: root.main.current ? root.main.plain(root.main.current.title) : root.plugin.t("nothing_playing", "Nothing playing")
                live: root.shown
                way: root.main.way
                horizontalAlignment: Text.AlignHCenter
                color: root.look.text
                font.family: root.plugin.theme.fontFamily
                font.pixelSize: root.look.f(root.roomy ? 22 : 19)
                font.weight: Font.Black
            }

            SlidingText {
                Layout.fillWidth: true
                look: root.look
                text: root.main.current ? root.main.plain(root.main.current.artist) : root.plugin.t("nothing_playing_more", "Pick a song")
                live: root.shown
                way: root.main.way
                travel: 46
                horizontalAlignment: Text.AlignHCenter
                color: root.look.sub
                font.family: root.plugin.theme.fontFamily
                font.pixelSize: root.look.f(13)
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: root.plugin.s(8)
            spacing: root.plugin.s(2)
            opacity: Math.min(1, root.introControls)

            SeekBar {
                Layout.fillWidth: true
                Layout.preferredHeight: root.plugin.s(28)
                plugin: root.plugin
                live: root.shown
                transform: Scale { origin.x: 0; xScale: Math.min(1, root.introControls) }
            }

            RowLayout {
                Layout.fillWidth: true

                PluginText {
                    text: root.main.current ? root.main.clock(root.main.position) : "—"
                    color: root.look.sub
                    font.pixelSize: root.look.f(11)
                }
                Item { Layout.fillWidth: true }
                PluginText {
                    text: !root.main.current ? "—" : root.look.all.timeLeft ? "-" + root.main.clock(root.main.length - root.main.position) : root.main.clock(root.main.length)
                    color: timeArea.containsMouse ? root.look.accentText : root.look.sub
                    font.pixelSize: root.look.f(11)
                    MouseArea {
                        id: timeArea
                        anchors.fill: parent
                        anchors.margins: -root.plugin.s(6)
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.look.set("timeLeft", !root.look.all.timeLeft)
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: root.plugin.s(4)
                spacing: root.plugin.s(8)

                RoundButton {
                    plugin: root.plugin
                    scale: root.stage(2)
                    icon: Icons.shuffle
                    on: root.main.shuffle
                    spin: 180
                    onClicked: root.main.setShuffle(!root.main.shuffle)
                }
                RoundButton {
                    plugin: root.plugin
                    scale: root.stage(1)
                    size: Math.round(root.plugin.s(38))
                    icon: Icons.previous
                    nudge: -1
                    onClicked: root.main.previous()
                }
                PlayButton {
                    Layout.preferredWidth: root.plugin.s(60)
                    Layout.preferredHeight: root.plugin.s(60)
                    plugin: root.plugin
                    playing: root.main.playing
                    kick: root.main.kick
                    opacity: root.stage(0)
                    onClicked: root.main.toggle()
                }
                RoundButton {
                    plugin: root.plugin
                    scale: root.stage(1)
                    size: Math.round(root.plugin.s(38))
                    icon: Icons.next
                    nudge: 1
                    onClicked: root.main.next()
                }
                RoundButton {
                    plugin: root.plugin
                    scale: root.stage(2)
                    icon: root.main.repeat === "one" ? Icons.repeatOne : Icons.repeat
                    on: root.main.repeat !== "off"
                    spin: 360
                    onClicked: root.main.nextRepeat()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: root.plugin.s(12)
                spacing: root.plugin.s(10)
                visible: root.look.all.showVolume === true

                PluginIcon {
                    id: speaker
                    text: root.main.volume > 0 ? Icons.volume : Icons.volumeOff
                    color: speakerArea.containsMouse ? root.look.accentText : root.look.sub
                    font.pixelSize: root.look.f(16)
                    scale: 0.85 + root.main.volume / 100 * 0.25
                    Behavior on scale { NumberAnimation { duration: root.look.ms(260); easing.type: Easing.OutBack } }
                    onTextChanged: wobble.restart()

                    MouseArea {
                        id: speakerArea
                        anchors.fill: parent
                        anchors.margins: -root.plugin.s(5)
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.main.mute()
                    }

                    SequentialAnimation {
                        id: wobble
                        NumberAnimation { target: speaker; property: "rotation"; to: -20; duration: root.look.ms(80) }
                        NumberAnimation { target: speaker; property: "rotation"; to: 0; duration: root.look.ms(620); easing.type: Easing.OutElastic }
                    }
                }
                Draggable {         // not PluginSlider: after one drag that no longer follows its value
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.plugin.s(14)
                    backgroundColor: Qt.alpha(root.look.surface1, root.look.see)
                    accentColor: root.look.accent
                    handleColor: root.look.text
                    from: 0
                    to: 100
                    value: root.main.volume
                    transform: Scale { origin.x: 0; xScale: Math.min(1, root.introControls) }
                    onMoved: value => root.main.setVolume(value)
                }
            }
        }
    }

    // Love on the left; smaller and bigger next to it, since the corner on the right has the shapes
    Row {
        x: root.plugin.s(10)
        y: root.plugin.s(10)
        spacing: root.plugin.s(5)
        opacity: Math.min(1, root.introControls)

        RoundButton {
            plugin: root.plugin
            size: Math.round(root.plugin.s(30))
            visible: root.main.current !== null
            icon: root.main.current && root.main.current.loved ? Icons.heart : Icons.heartOff
            on: root.main.current !== null && root.main.current.loved === true
            spin: 360
            onClicked: {
                if (!on) loveBurst.go();
                root.main.love(root.main.current);
            }
            Burst {
                id: loveBurst
                anchors.fill: parent
                look: root.look
                color: root.look.red
                reach: root.plugin.s(48)
            }
        }
        RoundButton {
            plugin: root.plugin
            size: Math.round(root.plugin.s(30))
            visible: root.size !== "mini"
            icon: Icons.shrink
            onClicked: root.main.resize(root.size === "large" ? "player" : "mini")
        }
        RoundButton {
            plugin: root.plugin
            size: Math.round(root.plugin.s(30))
            visible: root.size !== "large"
            icon: Icons.expand
            onClicked: root.main.resize(root.size === "mini" ? "player" : "large")
        }
    }
}
