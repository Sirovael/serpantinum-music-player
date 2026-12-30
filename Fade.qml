import QtQuick

// Used as `layer.effect` of a list: the edges behind which there is more fade out. How far they fade
// depends on how much is hidden there, so nothing is dim at the start and the end of the list.
ShaderEffect {
    property var source             // set by the layer
    property Flickable view: null
    property real room: 26
    property vector4d edges: view ? Qt.vector4d(
        Math.max(0, Math.min(room, view.contentX - view.originX)),
        Math.max(0, Math.min(room, view.contentY - view.originY)),
        Math.max(0, Math.min(room, view.originX + view.contentWidth - view.contentX - view.width)),
        Math.max(0, Math.min(room, view.originY + view.contentHeight - view.contentY - view.height))) : Qt.vector4d(0, 0, 0, 0)
    readonly property vector2d size: Qt.vector2d(width, height)

    fragmentShader: Qt.resolvedUrl("shaders/fade.frag.qsb")
}
