import QtQuick
import qs.sdk

// The bar button, in the style picked in the settings
BarFace {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property string style: main && main.look ? String(main.look.all.barStyle) : ""
    readonly property var inner: face.item

    // what the bar asks of a module comes from the chosen style
    readonly property real targetLength: !inner || inner.gone ? 0 : isVertical ? inner.implicitHeight : inner.implicitWidth
    implicitWidth: inner ? inner.implicitWidth : 0
    implicitHeight: inner ? inner.implicitHeight : 0

    function load() {
        if (style !== "") face.setSource(style === "media" ? "BarMedia.qml" : "BarClassic.qml", { "plugin": plugin, "module": module });
    }
    onStyleChanged: load()
    Component.onCompleted: load()

    Loader {
        id: face
        width: root.width
        height: root.height
    }
}
