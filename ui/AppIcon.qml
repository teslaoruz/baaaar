// The icon of an app, or its first letter if it has none.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.core

Item {
    id: root
    property string icon: ""
    property string name: ""
    property real size: 32
    readonly property string file: icon ? Quickshell.iconPath(icon, true) : ""
    readonly property bool plate: Config.c.mod.apps.plate && size >= 24
    width: size; height: size
    Plate { visible: root.plate; size: root.size }
    // Never asynchronous: KDE's icon loader crashes when two threads ask it at once.
    IconImage { anchors.centerIn: parent; implicitSize: root.plate ? Math.round(root.size * 0.35) * 2 : root.size; visible: !!root.file; source: root.file; mipmap: true }
    Rectangle {
        anchors.fill: parent; visible: !root.file; radius: width * 0.29; color: root.plate ? "transparent" : Theme.track
        Txt { anchors.centerIn: parent; text: (root.name[0] ?? "?").toUpperCase(); size: root.size * 0.48 }
    }
}
