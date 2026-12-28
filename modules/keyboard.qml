import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    shown: Wm.layouts.length > 1
    urgent: Wm.layout > 0            // not the usual one
    tip: Wm.layouts[Wm.layout] ?? ""
    onClicked: b => { if (b === Qt.LeftButton) Wm.nextLayout() }
    onWheel: Wm.nextLayout()
    Roll { text: Wm.keys; size: 13; anchors.verticalCenter: parent.verticalCenter }
}
