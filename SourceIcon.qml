import QtQuick
import qs.sdk
import "Icons.js" as Icons

// The logo of the place a song comes from: youtube, music (YouTube Music) or soundcloud
Item {
    id: root

    property string kind: ""
    property real size: 18
    property color color: "white"
    property color back: "black"    // seen through the logo of YouTube Music, which the icon font doesn't have

    implicitWidth: size * 1.2
    implicitHeight: size

    PluginIcon {
        anchors.centerIn: parent
        visible: root.kind !== "music"
        text: root.kind === "soundcloud" ? Icons.soundcloud : Icons.youtube
        color: root.color
        font.pixelSize: root.size
    }

    Rectangle {
        anchors.centerIn: parent
        visible: root.kind === "music"
        width: Math.round(root.size * 0.92)
        height: width
        radius: width / 2
        color: root.color

        Rectangle {
            anchors.centerIn: parent
            width: Math.round(parent.width * 0.68)
            height: width
            radius: width / 2
            color: "transparent"
            border.width: Math.max(1, parent.width * 0.07)
            border.color: root.back
        }
        PluginIcon {
            anchors.centerIn: parent
            text: Icons.play
            color: root.back
            font.pixelSize: Math.round(parent.width * 0.5)
        }
    }
}
