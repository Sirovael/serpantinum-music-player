import QtQuick
import qs.sdk
import qs.reusables

// What a list shows when it has nothing: a shape, a line and a hint. It may stay on the desktop
// for hours, so nothing in it moves after it has appeared.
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
            anchors.fill: parent
            visible: !root.busy
            color: Qt.alpha(root.look.surface1, Math.max(0.35, root.look.see))
            form: [9, 0.06]
        }

        PluginIcon {
            anchors.centerIn: parent
            visible: !root.busy
            text: root.icon
            color: root.look.accentText
            font.pixelSize: root.look.f(36)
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
