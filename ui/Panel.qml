// What every panel is: a column of things with a margin.
import QtQuick
import qs.core

FocusScope {
    id: root
    required property var bar
    property real wide: 420
    property bool middle: false     // in the middle of the screen, not above what opened it
    property alias spacing: column.spacing
    default property alias content: column.data
    property real pad: 16
    readonly property real inner: wide - pad * 2
    focus: true
    implicitWidth: wide
    implicitHeight: column.implicitHeight + pad * 2
    Column { id: column; x: root.pad; y: root.pad; width: root.inner; spacing: 10 }
}
