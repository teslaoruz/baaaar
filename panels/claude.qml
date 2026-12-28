import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Panel {
    id: root
    wide: 400
    readonly property var d: Sys.claude ?? {}
    readonly property bool remains: Config.c.mod.claude.count === "left"
    readonly property var days: d.usage?.week?.daily ?? []
    readonly property real most: Math.max(1, ...days.map(x => x.tokens))
    Head { title: "Claude"; Txt { text: root.d.limits?.model ?? ""; soft: true; anchors.verticalCenter: parent.verticalCenter } }
    Txt {
        visible: !root.d.limits && !Agents.sessions.some(s => s.agent === "claude")
        width: root.inner; soft: true; wrapMode: Text.Wrap; maximumLineCount: 4
        text: "Nothing to show yet. Your limits appear here after Claude Code has answered in a terminal."
    }
    Repeater {
        model: [["This session", root.d.limits?.five_hour], ["This week", root.d.limits?.seven_day]].filter(l => l[1])
        Card {
            id: limit
            required property var modelData
            readonly property real used: modelData[1].used / 100
            width: root.inner; height: 74
            Txt { x: 14; y: 11; text: limit.modelData[0] }
            Txt { anchors { right: parent.right; rightMargin: 14 } y: 11; text: L.percent(root.remains ? 1 - limit.used : limit.used) + (root.remains ? " left" : " used") }
            Rail { x: 14; y: 36; width: parent.width - 28; implicitHeight: 4; value: root.remains ? 1 - limit.used : limit.used; ink: Theme.load(limit.used, Theme.tone("claude")) }
            Txt { x: 14; y: 50; soft: true; size: 12; text: limit.modelData[1].resets_at ? "Starts over in " + L.span(limit.modelData[1].resets_at - Sys.minute.getTime() / 1000) : "" }
        }
    }
    Card {
        visible: root.days.length > 0
        width: root.inner; height: 104
        Txt { x: 14; y: 10; text: "Tokens"; soft: true; size: 12 }
        Row {
            anchors { fill: parent; margins: 14; topMargin: 30; bottomMargin: 10 }
            Repeater {
                model: root.days
                Item {
                    required property var modelData
                    width: (root.inner - 28) / root.days.length; height: parent.height
                    Rectangle { anchors { horizontalCenter: parent.horizontalCenter; bottom: day.top; bottomMargin: 4 } width: 18; radius: 3; height: Math.max(4, 40 * modelData.tokens / root.most); color: Qt.alpha(Theme.tone("claude"), 0.35 + 0.55 * modelData.tokens / root.most) }
                    Txt { id: day; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } text: Qt.formatDate(new Date(modelData.date + "T12:00"), "ddd"); soft: true; size: 11 }
                }
            }
        }
    }
    Repeater {
        model: Agents.sessions.filter(s => s.agent === "claude")
        Card {
            required property var modelData
            width: root.inner; height: 42
            Rectangle { x: 14; width: 7; height: 7; radius: 3.5; anchors.verticalCenter: parent.verticalCenter; color: modelData.state === "waiting" ? Theme.warn : modelData.state === "working" ? Theme.accent : Theme.faint }
            Txt { x: 32; height: parent.height; width: parent.width - 140; text: modelData.name }
            Txt { anchors { right: parent.right; rightMargin: 14 } height: parent.height; soft: true; size: 12.5; text: ({ waiting: "needs you", working: "at work", done: "finished" })[modelData.state] ?? "idle" }
            Tap { label: "Go to this session"; onClicked: { const b = root.bar; Agents.show(modelData); b.close() } }
        }
    }
}
