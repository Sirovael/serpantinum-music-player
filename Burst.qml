import QtQuick

// Little shapes that fly out once, when a song is saved or put in a playlist
Item {
    id: root

    property var look: null
    property color color: "white"
    property real reach: 40
    property int count: 9
    property real _t: 1

    function go() { if (look.effects) flight.restart(); }

    NumberAnimation {
        id: flight
        target: root
        property: "_t"
        from: 0
        to: 1
        duration: root.look.ms(900)
        easing.type: Easing.OutQuart
    }

    Repeater {
        model: flight.running ? root.count : 0

        Cookie {
            required property int index
            readonly property real way: (index / root.count + 0.03 * (index % 3)) * Math.PI * 2
            readonly property real far: root.reach * (0.7 + 0.3 * (index % 2)) * root._t

            width: root.reach * (index % 2 ? 0.2 : 0.3)
            height: width
            x: root.width / 2 + Math.cos(way) * far - width / 2
            y: root.height / 2 + Math.sin(way) * far - height / 2
            rotation: 260 * root._t
            scale: 1 - root._t
            opacity: 1 - root._t * root._t
            color: root.color
            form: index % 2 ? [1, 0] : [5, 0.12]
        }
    }
}
