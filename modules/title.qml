import QtQuick
import Quickshell
import qs.core
import qs.ui

Mod {
    id: root
    shown: !!Wm.focused?.title
    tip: Wm.focused?.title ?? ""
    Txt { text: Wm.focused?.title ?? ""; soft: true; width: Math.min(implicitWidth, root.o.width); anchors.verticalCenter: parent.verticalCenter }
}
