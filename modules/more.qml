// The arrow that brings out what is tucked away.
import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    readonly property int n: bar.isles.filter(i => i.tucked && i.mod?.shown).length
    shown: n > 0
    tip: bar.unfolded ? "Put them away" : n + " more"
    pad: Math.max(5, bar.b.padding - 5)
    onClicked: b => { if (b === Qt.LeftButton) bar.unfolded = !bar.unfolded }
    Icon { name: "chevron_left"; size: 20; color: Theme.dim; rotation: root.bar.unfolded ? 180 : 0; anchors.verticalCenter: parent.verticalCenter; Behavior on rotation { enabled: Config.c.motion.on; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } } }
}
