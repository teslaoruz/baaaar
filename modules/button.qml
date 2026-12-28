// One press; what it is and does is in core/Acts.qml.
import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    readonly property var act: Acts.all[kind]
    shown: act.can !== false
    tip: act.title + (act.on === undefined || act.panel ? "" : act.on ? ", on" : ", off")
    panel: act.panel ?? ""; page: act.arg ?? ""
    pad: Math.max(6, bar.b.padding - 3)
    onClicked: b => {
        if (b === Qt.LeftButton && !act.panel) Acts.go(kind, bar, parent.parent.parent)
        if (b === Qt.MiddleButton && kind === "wallpaper") Tools.shuffle()
        if (b === Qt.MiddleButton && kind === "capture") Tools.recording ? Tools.record() : Tools.shoot("region")
    }
    Glyph { name: root.act.icon; size: 18; ink: root.act.on ? root.ink : Theme.text; fill: root.act.on ? 1 : 0; badge: root.act.on ? Theme.k.badge : Theme.k.badge === "none" ? "none" : "soft"; anchors.verticalCenter: parent.verticalCenter }
    Txt { visible: root.kind === "record" && Tools.recording; text: root.act.title; anchors.verticalCenter: parent.verticalCenter }
}
