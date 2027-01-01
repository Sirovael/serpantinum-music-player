import QtQuick
import qs.sdk

// A small choice: round, with an icon, a text or both. The chosen one has the main colour.
Rectangle {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property string icon: ""
    property string source: ""      // or the logo of a place that songs come from
    property string text: ""
    property bool on: false
    property real size: plugin.s(30)
    property real textSize: 11.5
    signal clicked()

    implicitWidth: Math.max(size, content.implicitWidth + size * 0.8)
    implicitHeight: size
    radius: Math.min(height / 2, Math.max(plugin.s(8), look.radius))
    color: on ? look.accent : look.glass ? Qt.rgba(1, 1, 1, area.containsMouse ? 0.2 : 0.09) : Qt.alpha(area.containsMouse ? look.surface2 : look.surface1, look.see)
    Behavior on color { ColorAnimation { duration: root.look.ms(200) } }
    scale: (area.pressed ? 0.92 : area.containsMouse ? 1.04 : 1) * pop
    Behavior on scale { NumberAnimation { duration: root.look.ms(280); easing.type: Easing.OutBack; easing.overshoot: root.look.over(2) } }
    property real pop: 1

    onOnChanged: if (on) popping.restart()
    SequentialAnimation {
        id: popping
        NumberAnimation { target: root; property: "pop"; to: 1.1; duration: root.look.ms(90) }
        NumberAnimation { target: root; property: "pop"; to: 1; duration: root.look.ms(460); easing.type: Easing.OutBack; easing.overshoot: root.look.over(3) }
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: root.plugin.s(6)
        Loader {
            anchors.verticalCenter: parent.verticalCenter
            active: root.source !== ""
            visible: active
            sourceComponent: SourceIcon {
                kind: root.source
                size: root.look.f(root.textSize + 4)
                color: root.on ? root.look.ink : root.look.text
                back: root.on ? root.look.accent : root.look.surface1
            }
        }
        PluginIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: root.icon
            color: root.on ? root.look.ink : root.look.text
            font.pixelSize: root.look.f(root.textSize + 3)
        }
        PluginText {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: root.text
            textFormat: Text.PlainText
            color: root.on ? root.look.ink : root.look.text
            font.pixelSize: root.look.f(root.textSize)
            font.weight: root.on ? Font.Black : Font.Bold
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
