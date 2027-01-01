import QtQuick
import QtQuick.Shapes

// A Material shape: a circle with soft bumps. A new `form` springs into place, like the shell's loader.
Item {
    id: root

    property color color: "white"
    property var form: [10, 0.055]   // number of bumps and how deep they are
    property color edge: "transparent"
    property real edgeWidth: 0

    // The change from the old form to the new one, which SoundRing.qml follows too
    property var from: form
    property var to: form
    property real part: 1

    onFormChanged: {
        if (form[0] === to[0] && form[1] === to[1]) return;
        from = to;
        to = form;
        part = 0;
        spring.restart();
    }

    SpringAnimation {
        id: spring
        target: root
        property: "part"
        to: 1
        spring: 6
        damping: 0.5
        epsilon: 0.001
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.color
            strokeWidth: root.edgeWidth > 0 ? root.edgeWidth : -1
            strokeColor: root.edge

            PathPolyline {
                path: {
                    if (!root.visible) return [];
                    const size = Math.min(root.width, root.height) / 2;
                    const points = [];
                    for (let i = 0; i <= 160; i++) {
                        const angle = i / 160 * Math.PI * 2;
                        const old = (1 + root.from[1] * Math.cos(root.from[0] * angle)) / (1 + Math.abs(root.from[1]));
                        const now = (1 + root.to[1] * Math.cos(root.to[0] * angle)) / (1 + Math.abs(root.to[1]));
                        const radius = size * (old + (now - old) * root.part);
                        points.push(Qt.point(root.width / 2 + Math.cos(angle) * radius, root.height / 2 + Math.sin(angle) * radius));
                    }
                    return points;
                }
            }
        }
    }
}
