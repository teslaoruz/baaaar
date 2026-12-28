// The top of a menu: what it is about.
import QtQuick
import qs.core

Item {
    id: root
    property string title: ""
    property string sub: ""
    default property alias picture: spot.data
    width: parent?.width ?? 0; height: 54
    Item { id: spot; x: 6; width: 40; height: 40; anchors.verticalCenter: parent.verticalCenter }
    Column {
        x: 58; anchors.verticalCenter: parent.verticalCenter; spacing: 1
        Txt { text: root.title; size: 15; width: Math.min(implicitWidth, root.width - 66) }
        Txt { visible: !!text; text: root.sub; soft: true; size: 12; width: Math.min(implicitWidth, root.width - 66) }
    }
}
