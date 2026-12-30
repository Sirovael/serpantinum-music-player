import QtQuick

// Draws along the outline of a cover, or along a straight line: bars, dots over them, a wave or a progress
// line. It follows the bumps of the shape, its turn and its change into another shape. The drawing itself
// is in shaders/outline.vert and .frag, and outline.glsl explains the values.
ShaderEffect {
    id: root

    property Item cookie: null          // the Cookie to follow; without one the outline is a circle
    property real side: Math.min(width, height)     // size of the cover, or length of the line
    property bool tile: false
    property bool straight: false
    property real tileRadius: 0
    property real degrees: 0
    property int pieces: kind === 0 || kind === 3 ? 2 * count - 1 : 300
    property var sound: null            // Sound.qml
    property bool calm: kind === 1   // a wave takes fewer notes than bars

    // Read by the shader
    property real kind: 0
    property real count: 56
    readonly property real part: cookie ? cookie.part : 1
    readonly property vector4d forms: cookie ? Qt.vector4d(cookie.from[0], cookie.from[1], cookie.to[0], cookie.to[1]) : Qt.vector4d(1, 0, 1, 0)
    readonly property vector2d bumps: straight ? Qt.vector2d(0, 0) : tile ? Qt.vector2d(4, 4) : Qt.vector2d(bumpsOf(forms.x), bumpsOf(forms.z))
    property vector2d middle: Qt.vector2d(width / 2, straight ? height : height / 2)
    readonly property real radius: side / 2
    readonly property real corner: straight ? -2 : tile ? Math.min(side / 2, tileRadius) : -1
    readonly property real turn: tile || straight ? 0 : degrees * Math.PI / 180
    property real gap: 0
    property real thick: 1
    property real reach: 10
    property real progress: 0
    property real dim: 0.4
    readonly property real notes: calm ? 16 : 32
    property real spread: 1
    property real shift: straight ? 0.5 : -0.25     // the low notes are in the middle of a line, and below a cover
    property real punch: 0
    property real glow: 0
    property real edge: 0
    property color tint: "white"
    property color tip: tint
    readonly property matrix4x4 silence: Qt.matrix4x4(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)     // an unset matrix is not empty
    property matrix4x4 levels0: !sound ? silence : calm ? sound.means : sound.levels0
    property matrix4x4 levels1: sound && !calm ? sound.levels1 : silence

    // Shapes with many bumps show a kick on every second or third one
    function bumpsOf(bumps) {
        if (bumps < 3) return 0;
        while (bumps > 6) bumps = bumps % 2 ? bumps / 3 : bumps / 2;
        return Math.max(1, Math.round(bumps));
    }

    mesh: GridMesh { resolution: Qt.size(root.pieces, 1) }
    vertexShader: Qt.resolvedUrl("shaders/outline.vert.qsb")
    fragmentShader: Qt.resolvedUrl("shaders/outline.frag.qsb")
}
