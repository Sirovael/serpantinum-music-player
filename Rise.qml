import QtQuick

// The base of every list row. Rows come in one after another when their list opens.
Item {
    id: root

    default property alias content: holder.data
    property var plugin: null
    readonly property var look: plugin.main.look
    property int order: 0
    property var list: ListView.view || GridView.view
    property real enter: look.moves ? 0 : 1
    readonly property string kind: look.all.entrance

    function rise() {
        if (!look.moves) {
            enter = 1;
            return;
        }
        enter = 0;
        rising.restart();
    }

    Component.onCompleted: rise()

    Connections {
        target: root.list
        ignoreUnknownSignals: true
        function onCascade() { root.rise(); }
    }

    // Plain x, y and scale, because the shell's glass follows those and not a transform
    Item {
        id: holder
        readonly property real toGo: 1 - root.enter
        width: root.width
        height: root.height
        x: root.kind === "slide" ? toGo * root.plugin.s(44) : 0
        y: root.kind === "rise" ? toGo * root.plugin.s(46) : 0
        scale: root.kind === "pop" ? 0.5 + 0.5 * root.enter : root.kind === "fade" ? 1 : 0.9 + 0.1 * root.enter
        rotation: root.kind === "turn" ? toGo * (root.order % 2 ? 9 : -9) : 0
        opacity: Math.max(0, Math.min(1, root.enter * 1.4))
    }

    SequentialAnimation {
        id: rising
        PauseAnimation { duration: root.list && root.list.fresh ? root.look.ms(Math.max(0, Math.min(14, root.order - root.list.firstRow)) * 42) : 0 }
        NumberAnimation { target: root; property: "enter"; from: 0; to: 1; duration: root.look.ms(560); easing.type: Easing.OutBack; easing.overshoot: root.look.over(1.1) }
    }
}
