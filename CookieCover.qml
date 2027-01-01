import QtQuick
import qs.sdk
import qs.reusables
import "Icons.js" as Icons

// A cover cut out in a Material shape, or in a rounded square. The shape turns while the picture stays upright.
Item {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property string source: ""
    property string icon: Icons.note
    property var form: [10, 0.055]
    property bool tile: false
    property bool turning: false
    property int turnTime: 24000
    property real spin: 0           // an extra turn of the shape, for one-off whirls
    property color color: look.accent
    readonly property bool ready: source !== "" && picture.status === Image.Ready

    property real angle: 0
    readonly property real turn: tile || form[1] < 0 ? 0 : angle + spin       // the straight square stays straight
    readonly property alias cookie: shape
    readonly property real corner: Math.min(width / 2, Math.max(look.radius, width * 0.07))

    NumberAnimation on angle {
        from: 0
        to: 360
        duration: root.turnTime
        loops: Animation.Infinite
        running: root.visible && root.look.moves && !root.tile
        paused: running && !root.turning
    }

    // Seen until there is a picture. The shape also carries the change from one form to the next, which
    // the picture and the sound around it follow.
    Cookie {
        id: shape
        anchors.fill: parent
        visible: !root.ready && !root.tile
        rotation: root.turn
        color: root.color
        form: root.form
    }

    Rectangle {
        anchors.fill: parent
        visible: !root.ready && root.tile
        color: root.color
        radius: root.corner
        antialiasing: true
    }

    PluginIcon {
        anchors.centerIn: parent
        visible: !root.ready
        text: root.icon
        color: root.look.ink
        font.pixelSize: Math.max(1, root.width * 0.38)
    }

    BoundedImage {
        id: picture
        anchors.fill: parent
        source: root.source
        fillMode: Image.PreserveAspectCrop
        visible: false
        onStatusChanged: if (status === Image.Ready) pop.restart()
    }

    ShaderEffect {
        id: cut
        anchors.fill: parent
        visible: root.ready

        property var source: picture.image
        readonly property real wide: root.ready && picture.image.implicitHeight > 0 ? picture.image.implicitWidth / picture.image.implicitHeight : 1
        readonly property vector2d crop: wide > 1 ? Qt.vector2d(1 / wide, 1) : Qt.vector2d(1, wide)
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property vector4d forms: Qt.vector4d(shape.from[0], shape.from[1], shape.to[0], shape.to[1])
        readonly property real part: shape.part
        readonly property real turn: root.turn * Math.PI / 180
        readonly property real corner: root.tile ? root.corner : -1
        fragmentShader: Qt.resolvedUrl("shaders/cover.frag.qsb")
    }

    ParallelAnimation {
        id: pop
        NumberAnimation { target: cut; property: "scale"; from: 0.8; to: 1; duration: root.look.ms(560); easing.type: Easing.OutBack; easing.overshoot: root.look.over(1.7) }
        NumberAnimation { target: cut; property: "opacity"; from: 0; to: 1; duration: root.look.ms(250); easing.type: Easing.OutCubic }
    }
}
