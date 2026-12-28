import QtQuick
import Quickshell
import qs.core
import qs.ui

Panel {
    id: root
    wide: 400
    Head { title: "Capture"; Txt { visible: Tools.recording; text: "Recording"; color: Theme.bad; anchors.verticalCenter: parent.verticalCenter } }
    Grid {
        columns: 3; spacing: 8
        Repeater {
            model: ["region", "screen", "window", "edit", "words", "record"]
            Big { required property string modelData; readonly property var act: Acts.all[modelData]; width: (root.inner - 16) / 3; height: 82; size: 25; icon: act.icon; title: ({ region: "Area", screen: "Screen", window: "Window", edit: "Draw on it", words: "Copy its text" })[modelData] ?? act.title; can: act.can !== false; on: act.on ?? false; ink: modelData === "record" ? Theme.bad : Theme.accent; onClicked: Acts.go(modelData, root.bar) }
        }
    }
    Card {
        width: root.inner; height: Tools.picked.length ? 96 : 52
        Btn { x: 10; y: 10; icon: "colorize"; text: "Pick a colour"; onClicked: Acts.go("pick", root.bar) }
        Txt { anchors { right: parent.right; rightMargin: 14 } y: 10; height: 32; text: Tools.picked[0] ?? ""; soft: true }
        Row {
            x: 14; y: 56; spacing: 6
            Repeater {
                model: Tools.picked.slice(0, 11)
                Rectangle { required property string modelData; width: 26; height: 26; radius: 9; color: modelData; border { width: 1; color: Theme.track } Tap { label: modelData; onClicked: { Quickshell.clipboardText = parent.modelData; root.bar.close(); Sys.say(parent.modelData, "Copied", "palette", 1800, { colour: parent.modelData }) } } }
            }
        }
    }
}
