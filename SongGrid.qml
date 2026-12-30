import QtQuick
import Quickshell
import qs.reusables

// The same as SongList, but with covers side by side
GridView {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property var keys: []
    property bool live: true
    property bool fresh: true
    property int firstRow: 0
    readonly property int columns: Math.max(2, Math.floor(width / (plugin.s(132) * look.rowScale)))
    signal cascade()

    function open() {
        firstRow = Math.max(0, indexAt(1, contentY + 1));
        fresh = true;
        settled.restart();
        cascade();
    }

    onLiveChanged: if (live) open()
    Timer { id: settled; interval: 600; running: true; onTriggered: root.fresh = false }

    model: ScriptModel { values: root.keys }
    clip: true
    layer.enabled: contentHeight > height + 1
    layer.effect: Fade { view: root; room: root.plugin.s(26) }
    cellWidth: width / columns
    cellHeight: cellWidth + root.look.f(13) * 2.9
    boundsBehavior: Flickable.DragAndOvershootBounds
    cacheBuffer: plugin.s(200)

    remove: Transition { NumberAnimation { properties: "opacity,scale"; to: 0; duration: root.look.ms(180) } }
    displaced: Transition {
        NumberAnimation { properties: "x,y"; duration: root.look.ms(520); easing.type: Easing.OutBack; easing.overshoot: root.look.over(0.8) }
        NumberAnimation { properties: "opacity,scale"; to: 1; duration: root.look.ms(150) }
    }

    StyledScrollBar {
        parent: root.parent
        anchors.top: root.top
        anchors.bottom: root.bottom
        anchors.left: root.right
        anchors.leftMargin: root.plugin.s(3)
        orientation: Qt.Vertical
        size: root.visibleArea.heightRatio
        position: root.visibleArea.yPosition
        hoveredActive: root.moving || hovered || pressed
        visible: root.visible && size < 1
        onPositionChanged: if (pressed) root.contentY = position * root.contentHeight + root.originY
    }
}
