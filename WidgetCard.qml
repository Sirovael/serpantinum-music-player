import QtQuick
import QtQuick.Layouts
import qs.sdk

// The player as a Material card
WidgetBase {
    id: root

    minWidth: 260
    minHeight: 110
    maxWidth: 860
    maxHeight: 360
    minAspect: 1.8
    maxAspect: 4

    face: Item {
        Splats {
            anchors.fill: parent
            visible: root.card && root.look.all.splats
            radius: root.look.radius
            plugin: root.plugin
            live: root.live
            intro: root.intro
            unit: root.u(1)
        }
        RowLayout {
            anchors.fill: parent
            anchors.margins: root.u(16)
            anchors.leftMargin: root.u(12)
            spacing: root.u(12)

            BigCover {
                Layout.preferredWidth: root.u(138)
                Layout.preferredHeight: root.u(138)
                Layout.alignment: Qt.AlignVCenter
                Layout.topMargin: -root.u(6)
                Layout.bottomMargin: -root.u(6)
                plugin: root.plugin
                live: root.live
                intro: root.intro
                TapHandler { enabled: root.usable; onTapped: root.openPlayer() }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: root.u(3)

                WidgetText {
                    Layout.fillWidth: true
                    Layout.rightMargin: root.u(34)
                    widget: root
                }
                SeekBar {
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.u(24)
                    enabled: root.usable
                    plugin: root.plugin
                    live: root.live
                }
                RowLayout {
                    Layout.topMargin: root.u(4)
                    WidgetControls { visible: root.controls; widget: root }
                    Item { Layout.fillWidth: true }
                    PluginText {
                        visible: root.song !== null
                        text: root.main.clock(root.main.position) + " / " + root.main.clock(root.main.length)
                        color: root.look.sub
                        font.pixelSize: Math.max(8, root.u(11))
                    }
                }
            }
        }
    }
}
