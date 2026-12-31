import QtQuick
import qs.sdk
import "Icons.js" as Icons

// The cover of the opened playlist. A click chooses a picture for it, the cross takes that picture away again.
Item {
    id: root

    property var plugin: null
    property var playlist: null
    readonly property var main: plugin.main
    readonly property var look: main.look
    readonly property bool own: playlist !== null && !!playlist.cover
    // Without a picture of its own it shows the first song that has one
    readonly property var wanted: !playlist ? null : own ? main.coverOf(playlist) : main.coverOf(main.songsOf(playlist).find(song => song.cover))
    property string picture: ""     // stays while the page slides away
    onWantedChanged: if (wanted !== null) picture = wanted
    signal choose()
    signal clear()

    HoverHandler { id: over }

    CookieCover {
        anchors.fill: parent
        plugin: root.plugin
        source: root.picture
        icon: Icons.playlist
        tile: root.look.all.coverStyle === "tile"
        turning: over.hovered
        turnTime: 12000
        scale: area.pressed ? 0.9 : over.hovered ? 1.04 : 1
        Behavior on scale { NumberAnimation { duration: root.look.ms(320); easing.type: Easing.OutBack; easing.overshoot: root.look.over(2) } }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.choose()
    }

    Cookie {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: root.plugin.s(28)
        height: width
        color: root.picture === "" ? root.look.surface2 : root.look.accent      // seen on the plain shape too
        form: [8, 0.08]
        scale: over.hovered ? 1.15 : 1
        Behavior on scale { NumberAnimation { duration: root.look.ms(420); easing.type: Easing.OutBack; easing.overshoot: root.look.over(3) } }

        PluginIcon {
            anchors.centerIn: parent
            text: Icons.image
            color: root.picture === "" ? root.look.text : root.look.ink
            font.pixelSize: root.look.f(14)
        }
    }

    TileButton {
        anchors.right: parent.right
        anchors.top: parent.top
        plugin: root.plugin
        size: Math.round(root.plugin.s(26))
        present: root.own && over.hovered
        icon: Icons.close
        baseColor: root.look.surface2
        onClicked: root.clear()
    }
}
