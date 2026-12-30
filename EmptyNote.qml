import QtQuick
import qs.sdk
import qs.reusables

// What a list shows when it has nothing: a shape that keeps changing, a line and a hint
Column {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property string icon: ""
    property string title: ""
    property string more: ""
    property bool busy: false
    property real pop: 1

    spacing: plugin.s(8)

    onVisibleChanged: if (visible) appear.restart()
    onTitleChanged: if (visible) appear.restart()

    NumberAnimation { id: appear; target: root; property: "pop"; from: 0; to: 1; duration: root.look.ms(700); easing.type: Easing.OutBack }

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.plugin.s(96)
        height: width
        scale: 0.6 + 0.4 * root.pop

        Loader {
            anchors.fill: parent
            active: root.busy && root.visible
            sourceComponent: LoaderIcon {
                accentColor: root.look.accent
                running: true
            }
        }

        Cookie {
            id: shape
            readonly property var forms: [[9, 0.06], [5, 0.1], [7, 0.07], [4, 0.09], [12, 0.05]]
            property int kind: 0
            anchors.fill: parent
            visible: !root.busy
            color: Qt.alpha(root.look.surface1, Math.max(0.35, root.look.see))
            form: forms[kind]

            RotationAnimation on rotation {
                running: root.visible && root.look.moves && !root.busy
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: root.look.ms(19000)
            }
            Timer {
                interval: 1900
                repeat: true
                running: root.visible && root.look.moves && !root.busy
                onTriggered: shape.kind = (shape.kind + 1) % shape.forms.length
            }
        }

        PluginIcon {
            id: glyph
            anchors.horizontalCenter: parent.horizontalCenter
            y: (parent.height - height) / 2 + lift
            property real lift: 0
            visible: !root.busy
            text: root.icon
            color: root.look.accentText
            font.pixelSize: root.look.f(36)

            SequentialAnimation on lift {
                running: root.visible && root.look.moves && !root.busy
                loops: Animation.Infinite
                NumberAnimation { to: -root.plugin.s(4); duration: root.look.ms(1100); easing.type: Easing.InOutSine }
                NumberAnimation { to: root.plugin.s(4); duration: root.look.ms(1100); easing.type: Easing.InOutSine }
            }
        }
    }

    PluginText {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        visible: text !== ""
        opacity: Math.min(1, root.pop)
        text: root.title
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        maximumLineCount: 3
        elide: Text.ElideRight
        font.pixelSize: root.look.f(16)
        font.weight: Font.Black
    }

    PluginText {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        visible: text !== ""
        opacity: Math.min(1, root.pop)
        text: root.more
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: root.look.sub
        font.pixelSize: root.look.f(12)
    }
}
