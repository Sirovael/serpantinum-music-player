import QtQuick
import Quickshell
import qs.reusables

// A list that keeps its place and lets rows glide when songs come and go
ListView {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property var keys: []
    property bool live: true        // seen right now; turning true plays the entrance of the rows
    property bool fresh: true
    property int firstRow: 0
    signal cascade()

    function open() {
        firstRow = Math.max(0, indexAt(1, contentY + 1));
        fresh = true;
        settled.restart();
        cascade();
    }

    onLiveChanged: if (live) open()
    onKeysChanged: {
        if (count === 0) {
            firstRow = 0;
            fresh = true;
            settled.restart();
        }
    }

    Timer {
        id: settled
        interval: 600
        running: true
        onTriggered: root.fresh = false
    }

    model: ScriptModel { values: root.keys }
    clip: true
    layer.enabled: contentHeight > height + 1
    layer.effect: Fade { view: root; room: root.plugin.s(26) }
    spacing: Math.round(plugin.s(6) * look.rowScale)
    boundsBehavior: Flickable.DragAndOvershootBounds
    cacheBuffer: plugin.s(200)
    rebound: Transition { NumberAnimation { properties: "x,y"; duration: root.look.ms(520); easing.type: Easing.OutBack } }

    remove: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; to: 0; duration: root.look.ms(180); easing.type: Easing.InCubic }
            NumberAnimation { property: "scale"; to: 0.8; duration: root.look.ms(180); easing.type: Easing.InBack }
        }
    }
    move: Transition { NumberAnimation { property: "y"; duration: root.look.ms(360); easing.type: Easing.OutBack; easing.overshoot: root.look.over(0.8) } }
    displaced: Transition {
        ParallelAnimation {
            NumberAnimation { property: "y"; duration: root.look.ms(460); easing.type: Easing.OutBack; easing.overshoot: root.look.over(0.8) }
            NumberAnimation { property: "opacity"; to: 1; duration: root.look.ms(150) }
            NumberAnimation { property: "scale"; to: 1; duration: root.look.ms(150) }
        }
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
        opacity: root.opacity
        onPositionChanged: if (pressed) root.contentY = position * root.contentHeight + root.originY
    }
}
