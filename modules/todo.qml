import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    readonly property var all: Config.state.todos ?? []
    readonly property var open_: all.filter(t => !t.done)
    shown: open_.length > 0
    panel: "home"; tip: open_.slice(0, 5).map(t => t.text).join("  ·  ")
    Ring { visible: true; value: root.all.length ? 1 - root.open_.length / root.all.length : 0; ink: root.ink; anchors.verticalCenter: parent.verticalCenter; Icon { anchors.centerIn: parent; name: "check"; size: 13; color: Theme.dim } }
    Txt { text: root.open_.length; anchors.verticalCenter: parent.verticalCenter }
    Reveal { open: root.open; Txt { text: root.open_[0]?.text ?? ""; soft: true; width: Math.min(implicitWidth, 180); anchors.verticalCenter: parent.verticalCenter } }
}
