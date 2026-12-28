// A module of the user's own: `custom.<name>` in the settings file, placed as "custom:<name>".
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.ui

Mod {
    id: root
    readonly property var my: Config.c.custom[kind.replace("custom:", "")] ?? {}
    readonly property string exec: my.exec ?? ""
    property string said: ""
    shown: !!(my.icon || my.text || said)
    tip: my.tip ?? ""
    panel: my.panel ?? ""
    onClicked: b => { if (b === Qt.LeftButton && my.click) { Quickshell.execDetached(["sh", "-c", my.click]); again.restart() } }
    onExecChanged: if (exec) run.running = true
    Process { id: run; command: ["sh", "-c", root.exec]; stdout: StdioCollector { onStreamFinished: root.said = text.trim().split("\n")[0] } }
    Timer { interval: Math.max(1, root.my.every ?? 30) * 1000; repeat: true; triggeredOnStart: true; running: !!root.exec; onTriggered: run.running = true }
    Timer { id: again; interval: 400; onTriggered: if (root.exec) run.running = true }
    Icon { visible: !!root.my.icon; name: root.my.icon ?? ""; size: 18; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
    Txt { visible: !!text; text: root.said || (root.my.text ?? ""); width: Math.min(implicitWidth, 300); anchors.verticalCenter: parent.verticalCenter }
}
