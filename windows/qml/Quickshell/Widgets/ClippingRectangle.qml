// A rectangle whose round corners cut off what is in it.
import QtQuick
import QtQuick.Effects
Item {
    id: root
    property color color: "white"
    property real radius: 0
    readonly property alias border: rim.border
    default property alias content: inside.data
    Rectangle { anchors.fill: parent; radius: root.radius; color: root.color }
    Item {
        id: inside
        anchors.fill: parent
        layer.enabled: root.visible
        layer.effect: MultiEffect { maskEnabled: true; maskSource: shape; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
    }
    Rectangle { id: shape; anchors.fill: parent; radius: root.radius; visible: false; layer.enabled: root.visible }
    Rectangle { id: rim; anchors.fill: parent; radius: root.radius; color: "transparent"; border.width: 0 }
}
