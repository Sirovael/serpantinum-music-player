import QtQuick
import QtQuick.Layouts
import qs.sdk
import qs.reusables
import "Icons.js" as Icons

// One song in a list. Buttons that belong to the list go inside and show at the right.
Rise {
    id: root

    default property alias actions: buttons.data

    property var main: null
    property var song: null
    property string note: ""        // replaces the artist, for messages
    property bool warning: false
    property bool current: false
    property real progress: -1      // of a download, 0 to 1
    readonly property bool hovered: hover.hovered
    property bool heart: true       // whether the row has a heart
    readonly property real k: plugin.s(1) * look.rowScale
    signal menuRequested(real x, real y)
    signal clicked(real x, real y)

    property bool _full: false      // a download just ended: the water fills up and fades

    function celebrate() {
        _full = progress >= 0;
        burst.go();
        hop.restart();
    }

    onProgressChanged: if (progress >= 0) _full = false

    implicitHeight: Math.round(56 * k)

    content: [
        Card {
            id: card
            anchors.fill: parent
            plugin: root.plugin
            baseColor: root.current ? root.look.chosen : root.hovered ? root.look.surface1 : root.look.surface0
            tint: root.current ? 0.5 : root.hovered ? 0.42 : 0.3
            press: area.pressed ? 1 : root.hovered ? 0.25 : 0
            scale: area.pressed ? 0.97 : 1
            Behavior on scale { NumberAnimation { duration: root.look.ms(260); easing.type: Easing.OutBack } }

            HoverHandler { id: hover }

            // The download fills the row like water
            Loader {
                anchors.fill: parent
                property real level: root.progress >= 0 ? Math.max(0.04, root.progress) : root._full ? 1 : 0
                Behavior on level { NumberAnimation { duration: root.look.ms(480); easing.type: Easing.OutCubic } }
                active: level > 0.001 && opacity > 0.01
                visible: active
                opacity: root._full ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: root.look.ms(900); easing.type: Easing.InQuad } }

                sourceComponent: FluidWave {
                    radius: card.radius
                    fillLevel: parent ? parent.level : 0
                    waveAmp: Math.min(root.plugin.s(7), root.width * Math.min(fillLevel, 1 - fillLevel) * 0.5)
                    vertical: 0
                    color1: Qt.alpha(root.look.accent, 0.28)
                    color2: Qt.alpha(root.look.accent, 0.6)
                    NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 900; loops: Animation.Infinite; running: root.visible && root.look.moves }
                }
            }

            Item {
                anchors.fill: parent
                clip: true
                visible: ring.running

                Cookie {
                    id: ripple
                    property real t: 0
                    property point from: Qt.point(0, 0)
                    width: root.width * 1.7
                    height: width
                    x: from.x - width / 2
                    y: from.y - height / 2
                    scale: t
                    opacity: (1 - t) * 0.32
                    rotation: t * 40
                    color: root.look.accent
                    form: [10, 0.055]
                    NumberAnimation { id: ring; target: ripple; property: "t"; from: 0; to: 1; duration: root.look.ms(720); easing.type: Easing.OutCubic }
                }
            }

            MouseArea {
                id: area
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) {
                        root.menuRequested(mouse.x, mouse.y);
                        return;
                    }
                    ripple.from = Qt.point(mouse.x, mouse.y);
                    if (root.look.effects) ring.restart();
                    root.clicked(mouse.x, mouse.y);
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: root.plugin.s(8)
                anchors.rightMargin: root.plugin.s(10)
                spacing: root.plugin.s(11)

                Item {
                    Layout.preferredWidth: Math.round(42 * root.k)
                    Layout.preferredHeight: Math.round(42 * root.k)

                    CookieCover {
                        id: cover
                        anchors.fill: parent
                        plugin: root.plugin
                        source: root.main.coverOf(root.song)
                        form: root.current && root.main.playing ? [9, 0.09] : root.look.form(root.order)
                        tile: root.look.all.coverStyle === "tile"
                        turning: root.hovered || (root.current && root.main.playing)
                        turnTime: 9000
                        spin: (1 - root.enter) * -120
                        property real beat: root.current && root.main.playing ? 1 + root.main.kick * 0.1 : 1
                        scale: (area.pressed ? 0.88 : root.hovered ? 1.09 : 1) * beat
                        Behavior on scale { NumberAnimation { duration: root.look.ms(260); easing.type: Easing.OutBack } }
                    }
                    Burst {
                        id: burst
                        look: root.look
                        anchors.fill: parent
                        color: root.look.accent
                        reach: root.plugin.s(46)
                    }
                    SequentialAnimation {
                        id: hop
                        NumberAnimation { target: cover; property: "y"; to: -root.plugin.s(7); duration: root.look.ms(140); easing.type: Easing.OutQuad }
                        NumberAnimation { target: cover; property: "y"; to: 0; duration: root.look.ms(560); easing.type: Easing.OutBounce }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.plugin.s(1)

                    transform: Translate {
                        x: root.hovered ? root.plugin.s(4) : 0
                        Behavior on x { NumberAnimation { duration: root.look.ms(320); easing.type: Easing.OutBack } }
                    }

                    PluginText {
                        Layout.fillWidth: true
                        text: root.song ? root.song.title : ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        color: root.current ? root.look.accentText : root.look.text
                        Behavior on color { ColorAnimation { duration: root.look.ms(250) } }
                        font.pixelSize: root.look.f(13.5)
                        font.weight: Font.Bold
                    }

                    PluginText {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: root.note !== "" ? root.note : root.song ? root.song.artist : ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        color: root.warning ? root.look.red : root.look.sub
                        Behavior on color { ColorAnimation { duration: root.look.ms(200) } }
                        font.pixelSize: root.look.f(11.5)
                    }
                }

                // Real sound bars beside the song that plays
                Loader {
                    Layout.preferredWidth: root.plugin.s(20) * presence
                    Layout.preferredHeight: root.plugin.s(18)
                    property real presence: root.current && root.main.playing ? 1 : 0
                    Behavior on presence { NumberAnimation { duration: root.look.ms(420); easing.type: Easing.OutBack } }
                    active: presence > 0.01
                    visible: active
                    scale: presence

                    sourceComponent: SoundBars {
                        plugin: root.plugin
                        small: true
                    }
                }

                PluginIcon {
                    id: heart
                    readonly property bool loved: root.song !== null && root.song.loved === true
                    property real presence: root.heart && root.song && root.song.path && (loved || root.hovered) ? 1 : 0
                    Behavior on presence { NumberAnimation { duration: root.look.ms(380); easing.type: Easing.OutBack; easing.overshoot: root.look.over(2.4) } }
                    visible: presence > 0.02
                    text: loved ? Icons.heart : Icons.heartOff
                    color: loved ? root.look.red : root.look.sub
                    scale: presence * (heartArea.containsMouse ? 1.2 : 1)
                    font.pixelSize: root.look.f(16)
                    MouseArea {
                        id: heartArea
                        anchors.fill: parent
                        anchors.margins: -root.plugin.s(5)
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.main.love(root.song)
                    }
                }

                PluginText {
                    visible: root.song !== null && root.song.seconds > 0
                    text: root.song ? root.main.clock(root.song.seconds) : ""
                    color: root.look.sub
                    font.pixelSize: root.look.f(11.5)
                }

                RowLayout {
                    id: buttons
                    spacing: root.plugin.s(5)
                }
            }
        }
    ]
}
