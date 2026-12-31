import QtQuick
import qs.sdk

// Only the line that is sung right now, in large letters on the wallpaper
WidgetBase {
    id: root

    plannedWidth: 640
    plannedHeight: 130
    minWidth: 160
    minHeight: 40
    maxWidth: 1920
    maxHeight: 700
    minAspect: 0.8
    maxAspect: 24
    card: false
    needs: ["glances", "readers"]
    property string align: "middle"     // or "left", "right"
    property bool next: true
    property bool words: true
    property bool shade: true

    readonly property var lyrics: main ? main.lyrics : null
    readonly property bool sung: lyrics !== null && lyrics.timed === true && lyrics.path === main.path && lyrics.lines.length > 0
    readonly property int at: main ? main.lyricLine : -1
    readonly property int side: align === "left" ? Text.AlignLeft : align === "right" ? Text.AlignRight : Text.AlignHCenter
    function lineAt(index) {
        const line = sung ? lyrics.lines[index] : undefined;
        return line === undefined ? "" : line[1] !== "" ? line[1] : "♪";
    }
    readonly property string line: sung ? (at < 0 ? "♪" : lineAt(at)) : words && song ? song.title : ""

    face: Item {
        id: all

        function turn() {
            big.text = root.line;
            small.text = root.sung ? root.lineAt(root.at + 1) : root.line !== "" ? root.artist : "";
        }

        component Words: PluginText {
            x: root.u(12)
            width: parent.width - 2 * x
            horizontalAlignment: root.side
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            fontSizeMode: Text.Fit
            minimumPixelSize: 7
            style: root.shade ? Text.Outline : Text.Normal
            styleColor: Qt.alpha(root.look.base, 0.55)
        }

        Words {
            id: big
            property real slide: 0
            height: parent.height * (small.visible ? 0.64 : 1)
            y: slide * root.u(16)
            verticalAlignment: small.visible ? Text.AlignBottom : Text.AlignVCenter
            color: root.look.accentText
            font.pixelSize: Math.max(8, root.u(38) * root.textSize / 100)
            font.weight: Font.Black
            Component.onCompleted: all.turn()
        }
        Words {
            id: small
            anchors.top: big.bottom
            anchors.topMargin: root.u(4)
            height: parent.height * 0.36 - root.u(4)
            visible: root.next
            verticalAlignment: Text.AlignTop
            color: root.look.text
            opacity: 0.7
            font.pixelSize: Math.max(8, root.u(20) * root.textSize / 100)
            font.weight: Font.Bold
        }

        Connections {
            target: root
            function onLineChanged() { swap.restart(); }
        }
        SequentialAnimation {
            id: swap
            NumberAnimation { target: big; property: "opacity"; to: 0; duration: root.look.ms(110) }
            ScriptAction { script: all.turn() }
            ParallelAnimation {
                NumberAnimation { target: big; property: "opacity"; to: 1; duration: root.look.ms(220) }
                NumberAnimation { target: big; property: "slide"; from: 1; to: 0; duration: root.look.ms(420); easing.type: Easing.OutBack; easing.overshoot: root.look.over(1.4) }
            }
        }
        TapHandler { enabled: root.usable; onTapped: root.act() }
    }
}
