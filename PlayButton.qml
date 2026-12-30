import QtQuick
import qs.sdk
import "Icons.js" as Icons

// The big play button. Its shape changes between playing and paused, and a press sends out a wave.
Item {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property bool playing: false
    property real kick: 0
    property real pop: 1
    property real wave: 1
    signal clicked()

    implicitWidth: plugin.s(56)
    implicitHeight: implicitWidth

    scale: (area.pressed ? 0.88 : area.containsMouse ? 1.08 : 1) * pop
    Behavior on scale { NumberAnimation { duration: root.look.ms(280); easing.type: Easing.OutBack } }

    SequentialAnimation {
        id: popping
        NumberAnimation { target: root; property: "pop"; to: 1.14; duration: root.look.ms(110); easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "pop"; to: 1; duration: root.look.ms(620); easing.type: Easing.OutElastic }
    }

    NumberAnimation {
        id: waving
        target: root
        property: "wave"
        from: 0
        to: 1
        duration: root.look.ms(760)
        easing.type: Easing.OutQuart
    }

    onPlayingChanged: {
        flip.restart();
        waving.restart();
    }

    Repeater {
        model: waving.running ? 2 : 0
        Cookie {
            required property int index
            anchors.fill: parent
            color: root.look.accent
            form: [8, 0.07]
            rotation: root.wave * 60
            scale: 1 + root.wave * (0.45 + 0.35 * index)
            opacity: (1 - root.wave) * (0.4 - 0.15 * index)
        }
    }

    Cookie {
        id: shape
        anchors.fill: parent
        color: area.containsMouse ? Qt.lighter(root.look.accent, 1.1) : root.look.accent
        form: root.playing ? [8, 0.07] : [4, 0.09]
        property real beat: root.playing ? 1 + root.kick * 0.07 : 1
        scale: beat
        rotation: turned + angle
        property real turned: root.playing ? 0 : 45
        property real angle: 0
        Behavior on turned { NumberAnimation { duration: root.look.ms(700); easing.type: Easing.OutBack } }
        Behavior on color { ColorAnimation { duration: root.look.ms(150) } }

        NumberAnimation on angle {
            running: root.visible && root.look.moves && root.playing
            loops: Animation.Infinite
            from: 0
            to: 360
            duration: root.look.ms(16000)
            onRunningChanged: if (!running) settle.restart()
        }
        NumberAnimation {
            id: settle
            target: shape
            property: "angle"
            to: shape.angle > 180 ? 360 : 0
            duration: root.look.ms(520)
            easing.type: Easing.OutBack
            onFinished: shape.angle = 0
        }
    }

    PluginIcon {
        id: glyph
        anchors.centerIn: parent
        text: root.playing ? Icons.pause : Icons.play
        color: root.look.ink
        font.pixelSize: Math.max(1, root.width * 0.46)
    }

    ParallelAnimation {
        id: flip
        NumberAnimation { target: glyph; property: "scale"; from: 0.3; to: 1; duration: root.look.ms(420); easing.type: Easing.OutBack; easing.overshoot: root.look.over(2.6) }
        NumberAnimation { target: glyph; property: "rotation"; from: -90; to: 0; duration: root.look.ms(420); easing.type: Easing.OutQuart }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            popping.restart();
            root.clicked();
        }
    }
}
