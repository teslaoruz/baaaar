import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    readonly property int n: Tools.updates.length
    shown: n > 0 || !o.hide
    tip: n ? n + " updates: " + Tools.updates.slice(0, 8).join(", ") + (n > 8 ? "…" : "") : "Up to date"
    Glyph { name: root.n ? "deployed_code_update" : "check_circle"; size: 18; ink: root.ink; dull: !root.n; anchors.verticalCenter: parent.verticalCenter }
    Txt { visible: root.n > 0; text: root.n; anchors.verticalCenter: parent.verticalCenter }
}
