// Something that is only there while `open`; it takes its room with a spring.
import QtQuick
import qs.core

Item {
    id: root
    property bool open: false
    default property alias content: row.data
    property alias spacing: row.spacing
    width: size.value < 0.5 ? 0 : size.value
    height: parent?.height ?? 0
    visible: width > 0
    clip: true
    opacity: open ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 150 } }
    Spring { id: size; to: root.open ? row.implicitWidth : 0; omega: 20; zeta: 0.9 }
    Row { id: row; height: parent.height; spacing: 7 }
}
