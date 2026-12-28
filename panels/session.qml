import QtQuick
import Quickshell
import qs.core
import qs.ui
import "../core/logic.js" as L

Panel {
    id: root
    wide: 36 + Math.max(4, Acts.powers.length) * 96 - 8; spacing: 14
    property string sure: Acts.all[bar.arg]?.sure ? bar.arg : ""      // what the next press does for real
    Component.onCompleted: { Sys.watchers++; if (sure) again.restart() }
    Component.onDestruction: Sys.watchers--
    Timer { id: again; interval: 6000; onTriggered: root.sure = "" }
    Row {
        spacing: 13
        Face { width: 46; height: 46 }
        Column {
            anchors.verticalCenter: parent.verticalCenter; spacing: 1
            Txt { text: Sys.fullName || Sys.user; size: 17 }
            Txt { text: Sys.uptime ? "On for " + L.span(Sys.uptime) : " "; soft: true }
        }
    }
    Row {
        spacing: 8
        Repeater {
            // Asked for from elsewhere, even one that is turned off here has to be on it.
            model: Acts.powers.concat(Acts.all[root.bar.arg]?.sure && !Acts.powers.includes(root.bar.arg) ? [root.bar.arg] : [])
            Big {
                required property string modelData
                readonly property var act: Acts.all[modelData]
                width: 88; height: 92; size: 27; icon: act.icon; title: root.sure === modelData ? "Sure?" : act.title; on: root.sure === modelData; ink: Theme.bad
                onClicked: if (act.sure && root.sure !== modelData) { root.sure = modelData; again.restart() } else { root.bar.close(); act.run() }
            }
        }
    }
    Txt { visible: !Acts.powers.length; text: "All power options are turned off in Settings, System"; soft: true }
}
