import QtQuick
import qs.sdk
import qs.reusables
import "Icons.js" as Icons

// Only the buttons, lying or standing, with the volume beside them
WidgetBase {
    id: root

    plannedWidth: upright ? 64 : 380
    plannedHeight: upright ? 380 : 64
    minWidth: 40
    minHeight: 40
    maxWidth: 1200
    maxHeight: 1200
    minAspect: 0.08
    maxAspect: 14
    needs: []
    buttonSet: "all"
    property bool upright: false
    property bool volume: true

    face: Item {
        id: all
        readonly property real long: (root.upright ? height : width) - root.u(24)
        readonly property real part: root.volume ? 0.64 : 1

        Grid {
            anchors.centerIn: parent
            columns: root.upright ? 1 : 2
            spacing: root.u(12)
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter

            WidgetControls {
                widget: root
                upright: root.upright
                size: Math.min(all.width, all.height) * 0.72
                room: all.long * all.part
            }
            Grid {
                id: loud
                visible: root.volume
                columns: root.upright ? 1 : 2
                spacing: root.u(8)
                horizontalItemAlignment: Grid.AlignHCenter
                verticalItemAlignment: Grid.AlignVCenter
                readonly property real thick: root.u(12)

                PluginIcon {
                    text: root.main.volume > 0 ? Icons.volume : Icons.volumeOff
                    color: mute.hovered ? root.look.accentText : root.look.sub
                    font.pixelSize: Math.max(8, root.u(19))
                    HoverHandler { id: mute; enabled: root.usable; cursorShape: Qt.PointingHandCursor }
                    TapHandler { enabled: root.usable; onTapped: root.main.mute() }
                }
                Draggable {
                    readonly property real length: Math.max(1, all.long * (1 - all.part) - root.u(42))
                    width: root.upright ? loud.thick : length
                    height: root.upright ? length : loud.thick
                    vertical: root.upright
                    enabled: root.usable
                    from: 0
                    to: 100
                    value: root.main.volume
                    accentColor: root.look.accent
                    handleColor: root.look.text
                    backgroundColor: Qt.alpha(root.look.surface2, root.look.see)
                    onMoved: value => root.main.setVolume(Math.round(value))
                }
            }
        }
    }
}
