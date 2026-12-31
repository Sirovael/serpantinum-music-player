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
    property bool seek: true
    property string time: "both"        // or "left", "none"
    property bool coverRight: false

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
            anchors.leftMargin: root.u(root.coverRight ? 16 : 12)
            spacing: root.u(12)
            layoutDirection: root.coverRight ? Qt.RightToLeft : Qt.LeftToRight

            BigCover {
                Layout.preferredWidth: root.u(138)
                Layout.preferredHeight: root.u(138)
                Layout.alignment: Qt.AlignVCenter
                Layout.topMargin: -root.u(6)
                Layout.bottomMargin: -root.u(6)
                plugin: root.plugin
                live: root.live
                intro: root.intro
                TapHandler { enabled: root.usable; onTapped: root.act() }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: root.u(3)

                WidgetText {
                    Layout.fillWidth: true
                    Layout.rightMargin: root.u(root.coverRight ? 0 : 34)
                    widget: root
                }
                SeekBar {
                    visible: root.seek
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.u(24)
                    enabled: root.usable
                    plugin: root.plugin
                    live: root.live
                }
                RowLayout {
                    Layout.topMargin: root.u(4)
                    WidgetControls {
                        widget: root
                        room: root.width - root.u(16 + 12 + 138 + 12) - (clock.visible ? clock.implicitWidth + root.u(8) : 0)
                    }
                    Item { Layout.fillWidth: true }
                    PluginText {
                        id: clock
                        visible: text !== ""
                        text: root.clock(root.time)
                        color: root.look.sub
                        font.pixelSize: Math.max(8, root.u(11) * root.textSize / 100)
                    }
                }
            }
        }
    }
}
