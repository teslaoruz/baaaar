// The icon of a module, on the tile the user chose.
import QtQuick
import qs.core

Item {
    id: root
    property string name
    property color ink: Theme.accent
    property real size: 18
    property real fill: 0
    property bool dull: false         // off, or nothing to say
    property string badge: Theme.k.badge
    readonly property bool tile: badge !== "none"
    width: tile ? size + 8 : size; height: width
    Rectangle {
        anchors.fill: parent; visible: root.tile
        radius: Math.min(9, height * 0.32)
        color: root.badge === "solid" && !root.dull ? root.ink : Qt.alpha(root.dull ? Theme.text : root.ink, 0.12)
    }
    Icon {
        anchors.centerIn: parent
        name: root.name; size: root.tile ? root.size - 1 : root.size
        fill: root.badge === "solid" || root.fill ? 1 : 0
        color: root.dull ? Theme.faint : root.badge === "solid" ? Theme.on(root.ink) : root.ink
        Behavior on color { ColorAnimation { duration: 160 } }
    }
}
