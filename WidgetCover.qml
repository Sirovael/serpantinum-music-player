import QtQuick

// Only the cover, moving with the music. The buttons come up under the pointer.
WidgetBase {
    id: root

    plannedWidth: 280
    plannedHeight: 280
    minWidth: 100
    minHeight: 100
    maxWidth: 800
    maxHeight: 800
    minAspect: 0.7
    maxAspect: 1.4
    card: false
    buttonSet: "fewHover"
    property bool words: false

    face: Item {
        BigCover {
            id: cover
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width, parent.height - (root.words ? text.height : 0))
            height: width
            y: (parent.height - height - (root.words ? text.height : 0)) / 2
            plugin: root.plugin
            live: root.live
            intro: root.intro
            room: 1
            TapHandler { enabled: root.usable; onTapped: root.act() }
        }
        WidgetControls {
            anchors.horizontalCenter: parent.horizontalCenter
            y: cover.y + cover.height * 0.62 + (1 - shown) * root.u(18)
            widget: root
            size: root.u(50)
            room: cover.width * 0.94
        }
        WidgetText {
            id: text
            visible: root.words
            anchors.top: cover.bottom
            x: root.u(10)
            width: parent.width - 2 * x
            widget: root
            align: Text.AlignHCenter
        }
    }
}
