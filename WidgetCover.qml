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

    face: Item {
        HoverHandler { id: over; enabled: root.usable }

        BigCover {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height)
            height: width
            plugin: root.plugin
            live: root.live
            intro: root.intro
            room: 1
            TapHandler { enabled: root.usable; onTapped: root.openPlayer() }
        }
        WidgetControls {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.62 + (1 - shown) * root.u(18)
            property real shown: root.controls && over.hovered ? 1 : 0
            Behavior on shown { NumberAnimation { duration: root.look.ms(340); easing.type: Easing.OutBack } }
            opacity: Math.min(1, shown)
            visible: shown > 0.02
            widget: root
            size: root.u(50)
        }
    }
}
