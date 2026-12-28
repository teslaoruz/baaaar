import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import QtQuick.Effects
import Quickshell.Widgets
import qs.core
import qs.ui

Mod {
    id: root
    shown: SystemTray.items.values.length > 0
    urgent: SystemTray.items.values.some(i => i.status === Status.NeedsAttention)
    spacing: 10
    Repeater {
        model: SystemTray.items
        IconImage {
            id: one
            required property var modelData
            implicitSize: 18; source: modelData.icon; mipmap: true
            anchors.verticalCenter: parent.verticalCenter
            layer.enabled: root.o.plain
            layer.effect: MultiEffect { colorization: 1; colorizationColor: Theme.text; saturation: -1; brightness: Theme.dark ? 0.15 : 0 }
            MouseArea {
                anchors { fill: parent; margins: -5 }
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                Accessible.role: Accessible.Button; Accessible.name: one.modelData.title
                onContainsMouseChanged: !containsMouse ? root.bar.unhint(one) : root.bar.hint(one, one.modelData.tooltipTitle || one.modelData.title || one.modelData.id)
                onWheel: w => one.modelData.scroll(w.angleDelta.y, false)
                onClicked: m => {
                    root.bar.hint(null)
                    if (m.button === Qt.MiddleButton) one.modelData.secondaryActivate()
                    else if (one.modelData.hasMenu && (m.button === Qt.RightButton || one.modelData.onlyMenu)) { root.bar.menu = { menu: one.modelData.menu, title: one.modelData.title || one.modelData.id, sub: one.modelData.tooltipTitle === one.modelData.title ? "" : one.modelData.tooltipTitle, icon: one.modelData.icon }; root.bar.toggle("tray", root.parent.parent.parent, one.modelData.id) }
                    else one.modelData.activate()
                }
            }
        }
    }
}
