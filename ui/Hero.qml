// The top of a panel: the sky outside, the wallpaper, or nothing. What is written on it takes the colour `ink`.
import QtQuick
import Quickshell.Widgets
import qs.core

Item {
    id: root
    property string kind: Theme.k.hero
    readonly property color ink: kind === "plain" ? Theme.text : "#ffffff"
    readonly property color dim: Qt.alpha(ink, kind === "plain" ? 0.68 : 0.86)
    property real edge: kind === "plain" ? 0 : 8      // how far it reaches into the margin of the panel
    default property alias content: inside.data
    width: parent?.width ?? 0
    Loader {
        anchors { fill: parent; leftMargin: -root.edge; rightMargin: -root.edge; topMargin: -root.edge }
        sourceComponent: root.kind === "sky" ? sky : root.kind === "wallpaper" ? wall : null
        Component { id: sky; Sky { radius: Math.max(6, Theme.k.panelRadius - 9) } }
        Component { id: wall; ClippingRectangle {
            radius: Math.max(6, Theme.k.panelRadius - 9); color: Theme.track
            Image { anchors.fill: parent; source: Theme.picture; fillMode: Image.PreserveAspectCrop; sourceSize.width: 1000; asynchronous: true }
            Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: "#40000000" } GradientStop { position: 1; color: "#b0000000" } } }
        } }
    }
    Item { id: inside; anchors { fill: parent; margins: root.kind === "plain" ? 0 : 8; topMargin: 0 } }
}
