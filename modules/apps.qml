import QtQuick
import Quickshell
import qs.core
import qs.ui
import "../core/logic.js" as L

Mod {
    id: root
    readonly property color lit: Theme.quiet && !Config.c.colors.apps ? Theme.active : ink
    pad: 4; spacing: 0
    readonly property real slot: o.size + (o.plate ? 9 : 14)
    readonly property var known: DesktopEntries.applications.values   // read so that a new app is noticed
    readonly property string pinKey: JSON.stringify(o.pinned)
    readonly property var pinned: JSON.parse(pinKey).filter(p => known && DesktopEntries.byId(p))
    readonly property var tasks: L.tasks(Wm.windows.filter(w => !o.here || !w.screens.length || w.screens.includes(bar.modelData.name)), pinned, a => known && DesktopEntries.heuristicLookup(a)?.id || a)
    readonly property int most: Math.max(1, Math.floor((bar.room - 12) / slot))
    readonly property var list: tasks.order.slice(0, tasks.order.length > most ? most - 1 : most)
    readonly property int rest: tasks.order.length - list.length
    shown: tasks.order.length > 0

    HoverHandler { id: hand; parent: root }
    Spring { id: near; to: hand.hovered && Config.c.motion.magnify ? 1 : 0; omega: 22; zeta: 0.85; eps: 0.002 }

    Repeater {
        model: ScriptModel { values: root.list }
        Item {
            id: app
            required property string modelData
            readonly property var entry: root.known && DesktopEntries.byId(modelData)
            readonly property var windows: root.tasks.by[modelData] ?? []
            readonly property bool on: windows.some(w => w.on)
            readonly property bool urgent: windows.some(w => w.urgent)
            readonly property string name: entry?.name ?? modelData
            readonly property real far: Math.min(1, Math.abs(hand.point.position.x - x - width / 2) / (root.slot * 2.2))
            property int before: 0
            width: root.slot; height: parent.height

            function launch() { before = windows.length; entry?.execute(); starting.restart() }
            function click(button) {
                root.bar.hint(null)
                if (button === Qt.RightButton) root.bar.toggle("app", app.islandOf(), modelData)
                else if (button === Qt.MiddleButton || !windows.length) launch()
                else Wm.activate(windows[on ? (windows.findIndex(w => w.on) + 1) % windows.length : 0])
            }
            function islandOf() { let i = root; while (i && i.want === undefined) i = i.parent; return i }
            onWindowsChanged: if (windows.length > before) starting.stop()

            Rectangle {
                readonly property bool open: root.o.mark === "glow" && app.windows.length > 0
                anchors.centerIn: parent
                width: root.o.size + 8; height: width; radius: width * 0.29
                color: open ? Qt.alpha(app.urgent ? Theme.warn : root.ink, app.on ? 0.24 : 0.1) : Theme.glow
                visible: open || press.containsMouse
            }
            Item {
                id: face
                width: root.o.size; height: width
                anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: root.o.mark === "dash" || root.o.mark === "dot" ? (root.bar.bottom ? -2 : 2) : 0 }
                transformOrigin: root.bar.bottom ? Item.Bottom : Item.Top
                scale: landing.containsDrag ? 1.12 : (1 + Config.c.motion.magnify * near.value * Math.pow(1 - app.far, 2)) * (press.pressed ? 0.94 : 1)
                AppIcon { size: root.o.size; icon: app.entry?.icon ?? app.modelData; name: app.name }
                // Until its window is there, an app that was started breathes.
                SequentialAnimation {
                    id: starting
                    loops: 6
                    onStopped: face.opacity = 1
                    NumberAnimation { target: face; property: "opacity"; to: 0.45; duration: Config.c.motion.on ? 420 : 0; easing.type: Easing.InOutSine }
                    NumberAnimation { target: face; property: "opacity"; to: 1; duration: Config.c.motion.on ? 420 : 0; easing.type: Easing.InOutSine }
                }
            }
            Rectangle {
                visible: app.windows.length > 0 && (root.o.mark === "dash" || root.o.mark === "dot")
                height: 2.5; radius: 1.25
                width: root.o.mark === "dot" ? 4 : app.on ? 14 : app.windows.length > 1 ? 8 : 4     // at once: it changes with every change of window
                anchors { horizontalCenter: parent.horizontalCenter; bottom: root.bar.bottom ? parent.bottom : undefined; top: root.bar.bottom ? undefined : parent.top; margins: 3 }
                color: app.urgent ? Theme.warn : app.on ? root.lit : Theme.faint
            }
            // A file dropped on an app opens in it.
            DropArea {
                id: landing
                anchors.fill: parent; keys: ["text/uri-list"]
                onPositionChanged: d => d.accept(Qt.CopyAction)
                onEntered: d => { d.accept(Qt.CopyAction); root.bar.hint(app, "Open with " + app.name) }
                onExited: root.bar.hint(null)
                onDropped: d => { root.bar.hint(null); if (!app.entry) return; Quickshell.execDetached(["gtk-launch", app.modelData].concat(d.urls.map(String))); d.accept(Qt.CopyAction) }
            }
            MouseArea {
                id: press
                anchors.fill: parent
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                Accessible.role: Accessible.Button; Accessible.name: app.name
                onContainsMouseChanged: !containsMouse ? root.bar.unhint(app) : root.bar.hint(app, app.windows.length === 1 && app.windows[0].title !== app.name ? app.name + "  ·  " + app.windows[0].title : app.windows.length > 1 ? app.name + "  ·  " + app.windows.length + " windows" : app.name)
                onClicked: m => app.click(m.button)
            }
        }
    }
    Txt { visible: root.rest > 0; width: visible ? root.slot : 0; text: "+" + root.rest; soft: true; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter }
}
