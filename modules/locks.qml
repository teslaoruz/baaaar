import QtQuick
import Quickshell.Io
import qs.core
import qs.ui

Mod {
    id: root
    property bool caps: false
    property bool num: false
    shown: caps || num || o.always
    tip: "Caps Lock " + (caps ? "on" : "off") + ", Num Lock " + (num ? "on" : "off"); pad: Math.max(6, bar.b.padding - 2)
    // The kernel does not tell when a light changes.
    Process { id: look; command: ["sh", "-c", "for k in capslock numlock; do cat /sys/class/leds/*::$k/brightness 2>/dev/null | sort -rn | head -1; done"]; stdout: StdioCollector { onStreamFinished: { const l = text.split("\n"); root.caps = +l[0] > 0; root.num = +l[1] > 0 } } }
    Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: look.running = true }
    Glyph { visible: root.caps || root.o.always; name: "keyboard_capslock"; size: 18; ink: root.ink; dull: !root.caps; anchors.verticalCenter: parent.verticalCenter }
    Glyph { visible: root.num || root.o.always; name: "pin"; size: 18; ink: root.ink; dull: !root.num; anchors.verticalCenter: parent.verticalCenter }
}
