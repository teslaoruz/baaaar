import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    panel: "session"; tip: open ? "" : "Lock, sleep, shut down"
    Glyph { name: "power_settings_new"; size: 18; ink: Theme.text; badge: Theme.k.badge === "none" ? "none" : "soft"; anchors.verticalCenter: parent.verticalCenter }
    // Under the pointer the options themselves come out.
    Reveal { open: root.open; PowerRow { bar: root.bar; anchors.verticalCenter: parent.verticalCenter } }
}
