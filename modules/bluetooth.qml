import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Mod {
    id: root
    readonly property var d: Sys.headset
    shown: !!Sys.bluetooth
    panel: "quick"; page: "bluetooth"; pad: Math.max(6, bar.b.padding - 2)
    tip: !Sys.bluetooth?.enabled ? "Bluetooth is off" : d ? d.name + (d.batteryAvailable ? ", " + L.percent(d.battery) : "") : "Bluetooth, nothing connected"
    onClicked: b => { if (b === Qt.MiddleButton) Sys.bluetooth.enabled = !Sys.bluetooth.enabled }
    Glyph { name: !Sys.bluetooth?.enabled ? "bluetooth_disabled" : root.d ? "bluetooth_connected" : "bluetooth"; size: 18; ink: root.ink; dull: !root.d; anchors.verticalCenter: parent.verticalCenter }
    Reveal {
        open: !!root.d && (root.o.name || root.open)
        Txt { text: root.d?.name ?? ""; width: Math.min(implicitWidth, 140); anchors.verticalCenter: parent.verticalCenter }
        Txt { visible: root.d?.batteryAvailable ?? false; text: L.percent(root.d?.battery); soft: true; size: 12; anchors.verticalCenter: parent.verticalCenter }
    }
}
