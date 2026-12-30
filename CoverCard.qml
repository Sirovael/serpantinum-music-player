import QtQuick
import qs.sdk
import "Icons.js" as Icons

// One song as a cover with its name below, for the home page and the grid
Rise {
    id: root

    property var main: plugin.main
    property var song: null
    readonly property bool current: song !== null && song.path === main.path
    readonly property bool hovered: hover.hovered
    signal clicked()
    signal menuRequested(real x, real y)

    content: [
        Item {
            id: card
            anchors.fill: parent
            anchors.margins: root.plugin.s(5)

            HoverHandler { id: hover }

            Rectangle {
                anchors.fill: parent
                anchors.margins: -root.plugin.s(3)
                radius: root.look.radius
                color: Qt.alpha(root.current ? root.look.accent : root.look.surface1, root.current ? 0.2 : root.hovered ? Math.max(0.35, root.look.see) : 0)
                Behavior on color { ColorAnimation { duration: root.look.ms(200) } }
            }

            Item {
                id: art
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.plugin.s(4)
                width: parent.width - root.plugin.s(10)
                height: width
                scale: area.pressed ? 0.92 : root.hovered ? 1.04 : 1
                Behavior on scale { NumberAnimation { duration: root.look.ms(320); easing.type: Easing.OutBack; easing.overshoot: root.look.over(2) } }

                CookieCover {
                    anchors.fill: parent
                    plugin: root.plugin
                    source: root.main.coverOf(root.song)
                    form: root.look.form(root.order)
                    tile: root.look.all.coverStyle === "tile"
                    color: root.song && root.song.colour ? root.look.fit(Qt.color(root.song.colour)) : root.look.accent
                    turning: root.hovered || (root.current && root.main.playing)
                    turnTime: 12000
                    spin: (1 - root.enter) * -90
                }

                // The play mark comes up under the pointer
                Item {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    width: parent.width * 0.32
                    height: width
                    scale: root.hovered || root.current ? 1 : 0
                    visible: scale > 0.02
                    Behavior on scale { NumberAnimation { duration: root.look.ms(380); easing.type: Easing.OutBack; easing.overshoot: root.look.over(2.2) } }
                    Cookie {
                        anchors.fill: parent
                        color: root.look.accent
                        form: root.current && root.main.playing ? [8, 0.08] : [4, 0.09]
                        rotation: root.hovered ? 90 : 0
                        Behavior on rotation { NumberAnimation { duration: root.look.ms(600); easing.type: Easing.OutBack } }
                    }
                    PluginIcon {
                        anchors.centerIn: parent
                        text: root.current && root.main.playing ? Icons.pause : Icons.play
                        color: root.look.ink
                        font.pixelSize: Math.max(1, parent.width * 0.5)
                    }
                }
                PluginIcon {
                    x: parent.width * 0.02
                    y: 0
                    text: Icons.heart
                    color: root.look.red
                    scale: root.song && root.song.loved ? 1 : 0
                    visible: scale > 0.02
                    Behavior on scale { NumberAnimation { duration: root.look.ms(420); easing.type: Easing.OutBack; easing.overshoot: root.look.over(3) } }
                    font.pixelSize: root.look.f(17)
                }
            }

            PluginText {
                id: title
                anchors.top: art.bottom
                anchors.topMargin: root.plugin.s(5)
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.song ? root.song.title : ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                color: root.current ? root.look.accentText : root.look.text
                font.pixelSize: root.look.f(12)
                font.weight: Font.Bold
            }
            PluginText {
                anchors.top: title.bottom
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.song ? root.song.artist : ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                color: root.look.sub
                font.pixelSize: root.look.f(10.5)
            }

            MouseArea {
                id: area
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => mouse.button === Qt.RightButton ? root.menuRequested(mouse.x, mouse.y) : root.clicked()
            }
        }
    ]
}
