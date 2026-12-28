import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    readonly property int n: Sys.notes.length
    shown: Sys.serving && (n > 0 || Sys.quiet || !o.hide)
    panel: "home"; page: "notes"; tip: Sys.quiet ? "Quiet" : n ? n + (n > 1 ? " notifications" : " notification") : "No notifications"
    pad: Math.max(6, bar.b.padding - 2)
    onClicked: b => { if (b === Qt.MiddleButton) Sys.quiet = !Sys.quiet }
    Glyph {
        name: Sys.quiet ? "notifications_off" : "notifications"; size: 18; fill: root.n ? 1 : 0; ink: root.ink; dull: !root.n || Sys.quiet; anchors.verticalCenter: parent.verticalCenter
    }
    Txt { visible: root.n > 0; text: root.n; anchors.verticalCenter: parent.verticalCenter }
}
