// The menu of one app on the bar; `bar.arg` is its id.
import QtQuick
import Quickshell
import qs.core
import qs.ui

Panel {
    id: root
    wide: 316; spacing: 1; pad: 10
    readonly property string app: bar.arg
    readonly property var entry: DesktopEntries.byId(app)
    readonly property var windows: Wm.windows.filter(w => (DesktopEntries.heuristicLookup(w.app)?.id || w.app) === app)
    readonly property var pinned: Config.c.mod.apps.pinned
    readonly property int at: pinned.indexOf(app)
    function pins(list) { Config.set("mod.apps.pinned", list) }
    function move(by) { const l = pinned.slice(), to = at + by; if (to < 0 || to >= l.length) return; l.splice(at, 1); l.splice(to, 0, app); pins(l) }

    MenuHead { title: root.entry?.name ?? root.app; sub: root.windows.length > 1 ? root.windows.length + " windows" : root.windows.length ? "Open" : root.entry?.genericName || "Not open"; AppIcon { size: 40; icon: root.entry?.icon ?? root.app; name: root.app } }
    MenuGap {}
    Repeater { model: root.windows; MenuLine { required property var modelData; icon: modelData.on ? "radio_button_checked" : "web_asset"; ink: modelData.on ? Theme.accent : Theme.dim; text: modelData.title || root.app; shut: true; onClicked: { Wm.activate(modelData); root.bar.close() } onClosed: Wm.close(modelData) } }
    MenuGap { visible: root.windows.length > 0 }
    MenuLine { visible: !!root.entry; icon: "add"; text: "New window"; onClicked: { root.entry.execute(); root.bar.close() } }
    Repeater { model: root.entry?.actions ?? []; MenuLine { required property var modelData; icon: "bolt"; text: modelData.name; onClicked: { modelData.execute(); root.bar.close() } } }
    MenuGap { visible: !!root.entry }
    MenuLine { visible: !!root.entry; icon: root.at < 0 ? "keep" : "keep_off"; text: root.at < 0 ? "Keep on the bar" : "Take off the bar"; onClicked: root.pins(root.at < 0 ? root.pinned.concat(root.app) : root.pinned.filter(p => p !== root.app)) }
    MenuLine { visible: root.at > 0; icon: "arrow_back"; text: "Move left"; onClicked: root.move(-1) }
    MenuLine { visible: root.at >= 0 && root.at < root.pinned.length - 1; icon: "arrow_forward"; text: "Move right"; onClicked: root.move(1) }
    MenuGap { visible: root.windows.length > 0 }
    MenuLine { visible: root.windows.length > 0; icon: "close"; bad: true; text: root.windows.length > 1 ? "Close all windows" : "Close"; onClicked: { root.windows.forEach(w => Wm.close(w)); root.bar.close() } }
}
