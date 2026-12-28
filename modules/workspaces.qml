import QtQuick
import Quickshell
import qs.core
import qs.ui

Mod {
    id: root
    readonly property var mine: Wm.spaces.filter(s => (!s.screens.length || s.screens.includes(bar.modelData.name)) && (root.o.empty || s.on || s.used))
    shown: mine.length > 0
    pad: Math.max(5, bar.b.padding - 4)
    readonly property bool numbers: ["numbers", "apps"].includes(o.style)
    readonly property color lit: Theme.quiet && !Config.c.colors.workspaces ? Theme.active : ink
    onWheel: step => { const i = mine.findIndex(s => s.on) - step; if (mine[i]) Wm.go(mine[i]) }
    Item {
        width: line.width + (root.numbers ? 6 : 0); height: parent.height
        Rectangle { visible: root.numbers; width: parent.width; height: 30; radius: 10; color: Theme.card; anchors.verticalCenter: parent.verticalCenter }
        Row {
            id: line
            x: root.numbers ? 3 : 0; height: parent.height; spacing: root.numbers ? 2 : 6
            Repeater {
                model: ScriptModel { values: root.mine.map(s => s.name) }
                Item {
                    id: one
                    required property string modelData
                    readonly property var space: root.mine.find(s => s.name === modelData) ?? { on: false, used: false, urgent: false }
                    readonly property color ink: space.urgent ? Theme.warn : space.on ? root.lit : space.used ? Theme.dim : Theme.faint
                    readonly property var icons: root.o.style === "apps" ? Wm.appsOn(space).slice(0, 5) : []
                    width: size.value; height: parent.height
                    Spring { id: size; omega: 24; zeta: 0.7; to: one.icons.length ? one.icons.length * 19 + 11 : root.numbers ? 24 : root.o.style === "lines" ? (one.space.on ? 26 : 14) : (one.space.on ? 20 : 7) }
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width; height: root.numbers ? 24 : root.o.style === "lines" ? 3 : 6
                        radius: root.numbers ? 7 : height / 2
                        color: !root.numbers ? one.ink : one.space.urgent ? Qt.alpha(Theme.warn, 0.25) : one.space.on ? (one.icons.length ? Qt.alpha(root.lit, 0.28) : root.lit) : spot.containsMouse ? Theme.glow : "transparent"
                        Behavior on color { ColorAnimation { duration: 160 } }
                    }
                    Row {
                        visible: one.icons.length > 0; anchors.centerIn: parent; spacing: 3
                        Repeater { model: one.icons; AppIcon { required property string modelData; size: 16; icon: DesktopEntries.heuristicLookup(modelData)?.icon ?? modelData; name: modelData } }
                    }
                    Txt { visible: root.numbers && !one.icons.length; anchors.centerIn: parent; text: one.modelData; size: 12.5; color: one.space.on ? Theme.on(root.lit) : one.ink; font.weight: one.space.on ? 650 : 500 }
                    MouseArea { id: spot; hoverEnabled: true; anchors { fill: parent; leftMargin: -line.spacing / 2; rightMargin: -line.spacing / 2 } cursorShape: Qt.PointingHandCursor; Accessible.role: Accessible.Button; Accessible.name: "Workspace " + one.modelData; onClicked: Wm.go(one.space) }
                }
            }
        }
    }
}
