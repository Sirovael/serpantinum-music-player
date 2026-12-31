import QtQuick
import Quickshell
import qs.sdk
import "Icons.js" as Icons

// Songs or playlists on the desktop, as covers or as a list. Each of `items` has a key, a title, a second
// line (more), a cover, and whether it plays now (on).
Item {
    id: root

    property var widget: null
    property var items: []
    property bool covers: true          // covers side by side, or else a list
    property bool art: true             // covers in the list
    property bool names: true
    property string heading: ""
    property string icon: Icons.note
    property string empty: ""
    property real size: 100
    readonly property var look: widget.look
    readonly property real letter: widget.u(widget.textSize / 100)
    readonly property var byKey: {
        const map = {};
        for (const item of items) map[item.key] = item;
        return map;
    }
    signal picked(int index)

    // Not inside the list, whose own content has no height while it lies on its side
    WheelHandler {
        enabled: grid.low && grid.interactive
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const end = grid.originX + grid.contentWidth - grid.width;
            glide.to = Math.max(grid.originX, Math.min(end, (glide.running ? glide.to : grid.contentX) - (event.angleDelta.y + event.angleDelta.x) / 120 * grid.cellWidth));
            glide.restart();
        }
    }

    PluginText {
        id: top
        x: root.widget.u(6)
        width: parent.width - 2 * x
        visible: root.heading !== ""
        text: root.heading
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.look.accentText
        font.pixelSize: Math.max(8, 15 * root.letter)
        font.weight: Font.Black
    }

    GridView {
        id: grid
        anchors.fill: parent
        anchors.topMargin: top.visible ? top.implicitHeight + root.widget.u(6) : 0
        readonly property real under: root.names ? 17 * root.letter : 0
        readonly property real wanted: root.widget.u(96 * root.size / 100)
        readonly property int columns: root.covers ? Math.max(1, Math.round(width / wanted)) : 1
        readonly property real pad: root.widget.u(5)
        // A wide shelf scrolls sideways, and small covers make more rows on it
        readonly property bool low: root.covers && (width > 2.2 * height || height < 1.7 * (wanted + under))
        readonly property int rows: Math.max(1, Math.round(100 / root.size))
        readonly property bool longer: low ? contentWidth > width + 1 : contentHeight > height + 1

        model: ScriptModel { values: root.items.map(item => item.key) }
        clip: true
        flow: low ? GridView.FlowTopToBottom : GridView.FlowLeftToRight
        interactive: root.widget.usable && longer
        boundsBehavior: Flickable.StopAtBounds
        layer.enabled: longer
        layer.effect: Fade { view: grid; room: root.widget.u(18) }
        cellWidth: Math.max(1, low ? cellHeight - under : width / columns)
        cellHeight: Math.max(1, low ? height / rows : root.covers ? width / columns + under : Math.max((root.names ? 34 : 22) * root.letter, root.widget.u(42 * root.size / 100)))

        NumberAnimation { id: glide; target: grid; property: "contentX"; duration: root.look.ms(320); easing.type: Easing.OutCubic }

        // Only while the size stays: a cell that still glides would end up where it was in the old size
        property bool calm: false
        onCellWidthChanged: calming.restart()
        onCellHeightChanged: calming.restart()
        Timer { id: calming; interval: 900; running: true; onRunningChanged: grid.calm = !running }

        remove: Transition { NumberAnimation { properties: "opacity,scale"; to: 0; duration: root.look.ms(180) } }
        displaced: Transition {
            enabled: grid.calm
            NumberAnimation { properties: "x,y"; duration: root.look.ms(480); easing.type: Easing.OutBack; easing.overshoot: root.look.over(0.8) }
            NumberAnimation { properties: "opacity,scale"; to: 1; duration: root.look.ms(150) }
        }

        delegate: Item {
            id: cell
            required property string modelData
            required property int index
            readonly property var item: root.byKey[modelData] || null
            readonly property bool on: item !== null && item.on === true
            width: grid.cellWidth
            height: grid.cellHeight

            HoverHandler { id: over; enabled: root.widget.usable; cursorShape: Qt.PointingHandCursor }
            TapHandler { id: tap; enabled: root.widget.usable; onTapped: root.picked(cell.index) }

            Rectangle {
                anchors.fill: parent
                anchors.margins: root.widget.u(1.5)
                radius: Math.min(root.look.radius, height / 3)
                color: cell.on ? Qt.alpha(root.look.accent, 0.2) : Qt.alpha(root.look.surface1, over.hovered ? Math.max(0.35, root.look.see) : 0)
                Behavior on color { ColorAnimation { duration: root.look.ms(200) } }
            }

            CookieCover {
                id: cover
                visible: root.covers || root.art
                x: grid.pad
                y: grid.pad
                width: root.covers ? cell.width - 2 * grid.pad : cell.height - 2 * grid.pad
                height: width
                plugin: root.widget.plugin
                source: cell.item ? cell.item.cover : ""
                icon: root.icon
                form: root.look.form(cell.index)
                tile: root.look.all.coverStyle === "tile"
                turning: over.hovered || (cell.on && root.widget.playing)
                turnTime: 12000
                scale: tap.pressed ? 0.9 : over.hovered ? 1.04 : 1
                Behavior on scale { NumberAnimation { duration: root.look.ms(320); easing.type: Easing.OutBack; easing.overshoot: root.look.over(2) } }
            }

            // The play mark on a cover comes up under the pointer
            Cookie {
                width: cover.width * 0.34
                height: width
                x: cover.x + cover.width - width
                y: cover.y + cover.height - height
                color: root.look.accent
                form: cell.on && root.widget.playing ? [8, 0.08] : [4, 0.09]
                scale: root.covers && (over.hovered || cell.on) ? 1 : 0
                visible: scale > 0.02
                Behavior on scale { NumberAnimation { duration: root.look.ms(380); easing.type: Easing.OutBack; easing.overshoot: root.look.over(2.2) } }
                PluginIcon {
                    anchors.centerIn: parent
                    text: cell.on && root.widget.playing ? Icons.pause : Icons.play
                    color: root.look.ink
                    font.pixelSize: Math.max(1, parent.width * 0.5)
                }
            }

            Column {
                visible: !root.covers || root.names
                x: root.covers ? grid.pad : cover.visible ? cover.x + cover.width + root.widget.u(9) : root.widget.u(10)
                width: cell.width - x - grid.pad
                y: root.covers ? cover.y + cover.height + root.widget.u(1) : (cell.height - height) / 2

                PluginText {
                    width: parent.width
                    horizontalAlignment: root.covers ? Text.AlignHCenter : Text.AlignLeft
                    text: cell.item ? cell.item.title : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: cell.on ? root.look.accentText : root.look.text
                    font.pixelSize: Math.max(7, (root.covers ? 11.5 : 13) * root.letter)
                    font.weight: Font.Bold
                }
                PluginText {
                    width: parent.width
                    visible: !root.covers && root.names && text !== ""
                    text: cell.item ? cell.item.more : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: root.look.sub
                    font.pixelSize: Math.max(7, 10.5 * root.letter)
                }
            }
        }
    }

    Column {
        anchors.centerIn: parent
        width: parent.width * 0.86
        visible: root.items.length === 0
        spacing: root.widget.u(6)
        PluginIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.icon
            color: root.look.accentText
            font.pixelSize: Math.max(8, root.widget.u(30))
        }
        PluginText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: root.empty
            color: root.look.sub
            font.pixelSize: Math.max(8, 12 * root.letter)
        }
    }
}
