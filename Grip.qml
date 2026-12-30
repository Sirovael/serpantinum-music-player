import QtQuick
import qs.sdk
import "Icons.js" as Icons

// The handle of a row that can be dragged to another place. `pane.dragged` holds the order meanwhile,
// and near an edge the list scrolls along.
PluginIcon {
    id: root

    property var look: null
    property var pane: null         // has `dragged`: null, or the keys in their order while a row is moved
    property Item row: null
    property var list: null
    property string key: ""
    property var order: []          // the keys as they are now
    readonly property alias pressed: area.pressed
    signal dropped(int index, var order)

    text: Icons.grip
    color: area.pressed || area.containsMouse ? look.accentText : look.sub
    font.pixelSize: look.f(18)

    function follow() {
        if (!area.pressed || !pane.dragged) return;
        const y = area.mapToItem(list.contentItem, area.mouseX, area.mouseY).y;
        const to = Math.max(0, Math.min(list.count - 1, Math.floor((y - list.originY) / (row.height + list.spacing))));
        const from = pane.dragged.indexOf(key);
        if (from < 0 || from === to) return;
        const next = pane.dragged.slice();
        next.splice(to, 0, next.splice(from, 1)[0]);
        pane.dragged = next;
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -root.look.f(7)
        hoverEnabled: true
        preventStealing: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: root.pane.dragged = root.order.slice()
        onPositionChanged: root.follow()
        onReleased: {
            const now = root.pane.dragged, to = now ? now.indexOf(root.key) : -1;
            if (to >= 0 && to !== root.order.indexOf(root.key)) root.dropped(to, now);
            root.pane.dragged = null;
        }
        onCanceled: root.pane.dragged = null
    }

    Timer {
        interval: 16
        repeat: true
        running: area.pressed && root.list.contentHeight > root.list.height
        onTriggered: {
            const y = area.mapToItem(root.list, area.mouseX, area.mouseY).y, edge = root.row.height * 0.8;
            const step = y < edge ? y - edge : y > root.list.height - edge ? y - root.list.height + edge : 0;
            if (step === 0) return;
            const top = root.list.originY, last = top + root.list.contentHeight - root.list.height;
            root.list.contentY = Math.max(top, Math.min(last, root.list.contentY + step * 0.2));
            root.follow();
        }
    }
}
