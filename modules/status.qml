// Network, sound and battery as one thing: one look, one click.
import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Mod {
    id: root
    panel: "quick"; spacing: 11
    tip: [Sys.netName || "Not connected", Sys.headset?.name ?? "", "Sound " + (Sys.muted ? "off" : L.percent(Sys.volume)), Sys.battery ? "Battery " + L.percent(Sys.battery.percentage) : ""].filter(t => t).join("  ·  ")
    onWheel: step => Sys.setVolume(Sys.volume + step * 0.05)
    onClicked: b => { if (b === Qt.MiddleButton) Sys.mute() }
    Glyph { name: Sys.netIcon; ink: Theme.ink("network"); dull: !Sys.netName; anchors.verticalCenter: parent.verticalCenter }
    Glyph { visible: !!Sys.headset; name: "bluetooth"; ink: Theme.ink("bluetooth"); anchors.verticalCenter: parent.verticalCenter }
    Glyph { name: Sys.volumeIcon; ink: Theme.ink("volume"); dull: Sys.muted; anchors.verticalCenter: parent.verticalCenter }
    Reveal { open: root.open; Slide { implicitWidth: 84; ink: Theme.active; label: "Volume"; value: Sys.muted ? 0 : Sys.volume; onMoved: v => Sys.setVolume(v); anchors.verticalCenter: parent.verticalCenter } }
    Cell { visible: !!Sys.battery; words: root.o.percent; ink: Theme.ink("battery"); anchors.verticalCenter: parent.verticalCenter }
}
