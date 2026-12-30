import QtQuick
import qs.reusables

// One line of text. A new text slides in from the side while the old one leaves on the other.
Item {
    id: root

    property var look: null
    property string text: ""
    property bool live: true
    property int way: 1
    property alias color: line.color
    property alias font: line.font
    property alias horizontalAlignment: line.horizontalAlignment
    property real travel: 28
    property string _next: text

    implicitHeight: line.implicitHeight
    implicitWidth: line.implicitWidth
    clip: true

    onTextChanged: {
        _next = text;
        if (!live) line.text = text;
        else if (line.text !== text) swap.restart();
    }

    MarqueeText {
        id: line
        width: root.width
        height: Math.ceil(root.height)
        active: root.live

        // A text that is too long runs through, and fades at the edges instead of being cut off
        layer.enabled: canMarquee
        layer.effect: Fade {
            readonly property real room: Math.min(line.height, line.width * 0.12)
            readonly property real ahead: line.scrollDistance + line.scrollX
            edges: Qt.vector4d(Math.max(0, Math.min(room, -line.scrollX, ahead)), 0, room, 0)
        }
        Component.onCompleted: text = root.text
    }

    SequentialAnimation {
        id: swap
        ParallelAnimation {
            NumberAnimation { target: line; property: "x"; to: -root.way * root.travel; duration: root.look.ms(150); easing.type: Easing.InCubic }
            NumberAnimation { target: line; property: "opacity"; to: 0; duration: root.look.ms(150); easing.type: Easing.InCubic }
        }
        ScriptAction {
            script: {
                line.text = root._next;
                line.x = root.way * root.travel;
            }
        }
        ParallelAnimation {
            NumberAnimation { target: line; property: "x"; to: 0; duration: root.look.ms(520); easing.type: Easing.OutBack; easing.overshoot: root.look.over(1.6) }
            NumberAnimation { target: line; property: "opacity"; to: 1; duration: root.look.ms(260); easing.type: Easing.OutCubic }
        }
    }
}
