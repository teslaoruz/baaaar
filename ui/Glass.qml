// The surface everything lies on: shaders/glass.frag over a shadow in two parts, one near and one far.
import QtQuick
import QtQuick.Effects
import qs.core

Item {
    id: root
    property real radius: Math.min(Theme.k.radius, height / 2)
    property color fill: Theme.island
    property bool inner: false        // lies on another glass: no shadow of its own
    property color warmth: "transparent"
    readonly property bool bare: Theme.k.fill === "none" && fill === Theme.island

    RectangularShadow {
        anchors.fill: parent
        visible: Theme.k.shadow > 0 && !root.bare && !root.inner
        radius: root.radius; blur: 28; offset.y: 7
        color: Qt.rgba(0, 0, 0, Theme.k.shadow * (Theme.dark ? 0.62 : 0.24))
    }
    RectangularShadow {
        anchors.fill: parent
        visible: Theme.k.shadow > 0 && !root.bare && !root.inner
        radius: root.radius; blur: 4; offset.y: 1
        color: Qt.rgba(0, 0, 0, Theme.k.shadow * (Theme.dark ? 0.5 : 0.18))
    }
    ShaderEffect {
        anchors.fill: parent
        visible: !root.bare
        property real radius: Math.min(root.radius, width / 2, height / 2)
        property real border: Theme.k.border
        property real sheen: Theme.k.fill === "solid" || Theme.k.fill === "outline" ? 0 : Theme.k.sheen * (Theme.dark ? 1 : 2.4)
        property real grain: Theme.k.grain
        property real px: 1 / Screen.devicePixelRatio
        property vector2d size: Qt.vector2d(width, height)
        property vector4d fill: Theme.v(root.fill)
        property vector4d rim: Theme.v(root.inner ? Qt.alpha(Theme.rim, Theme.rim.a * 0.6) : Theme.rim)
        property vector4d warmth: Theme.v(root.warmth)
        fragmentShader: Theme.shader("glass")
    }
}
