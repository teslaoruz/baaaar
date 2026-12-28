import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    readonly property int n: Shelf.items.length
    urgent: n > 0
    panel: "shelf"; shown: n > 0 || !o.hide
    tip: n ? n + (n > 1 ? " things" : " thing") + " on the shelf" : "Shelf: drop something here"
    pad: Math.max(6, bar.b.padding - 3)
    onClicked: b => { if (b === Qt.MiddleButton) Shelf.paste() }
    Glyph { name: "inventory_2"; size: 18; fill: root.n ? 1 : 0; ink: root.n ? root.ink : Theme.text; badge: root.n ? Theme.k.badge : Theme.k.badge === "none" ? "none" : "soft"; anchors.verticalCenter: parent.verticalCenter }
    Txt { visible: root.o.count && root.n > 0; text: root.n; anchors.verticalCenter: parent.verticalCenter }
}
