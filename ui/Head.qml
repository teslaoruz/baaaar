// The title of a panel, with room for buttons on the right and a way back on the left.
import QtQuick
import qs.core

Item {
    id: root
    property string title: ""
    property bool back: false
    default property alias buttons: right.data
    signal backed()
    width: parent?.width ?? 0
    implicitHeight: 32
    Btn { id: arrow; visible: root.back; x: -6; icon: "arrow_back"; label: "Back"; onClicked: root.backed() }
    Txt { x: root.back ? 32 : 0; height: parent.height; text: root.title; size: 16; width: Math.min(implicitWidth, root.width - x - right.width) }
    Row { id: right; anchors.right: parent.right; height: parent.height; spacing: 6 }
}
