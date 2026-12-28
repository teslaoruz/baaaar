// What an agent wants to do or know, with the answers to it. For a moment nothing can be pressed, so that a click that was
// meant for something else allows nothing.
import QtQuick
import qs.core
import "../core/logic.js" as L

Column {
    id: root
    required property var ask
    property bool small: false            // next to the mark: can only be allowed there if all of it can be read there
    readonly property bool whole: !small || (!asking && !words.truncated)
    readonly property bool asking: (ask?.questions.length ?? 0) > 0
    property var picks: ({})              // question -> what was chosen
    readonly property bool complete: asking && ask.questions.every(q => (picks[q.question] ?? []).length)
    property string at: ""
    signal more()
    signal gone()
    spacing: 10
    onAskChanged: if (ask && ask.id !== at) { at = ask.id; picks = {}; ready.restart() }
    Timer { id: ready; interval: 900 }
    function pick(q, label) {
        const was = picks[q.question] ?? [], n = Object.assign({}, picks)
        n[q.question] = !q.multi ? [label] : was.includes(label) ? was.filter(w => w !== label) : was.concat(label)
        picks = n
    }
    function send() { const a = {}; for (const q in picks) a[q] = picks[q].join(", "); Agents.answer(ask.id, true, false, a) }

    Rectangle {
        visible: !!words.text
        width: parent.width; height: Math.min(words.implicitHeight, 230) + 18; radius: 8; color: Qt.alpha(Theme.text, 0.06)
        Flickable {
            anchors { fill: parent; margins: 9 }
            contentHeight: words.implicitHeight; clip: true; interactive: !root.small; boundsBehavior: Flickable.StopAtBounds
            Text { id: words; width: parent.width; text: root.asking ? "" : L.spoken(root.ask?.full ?? ""); textFormat: Text.PlainText; color: Theme.text; font { family: "monospace"; pixelSize: 13 } lineHeight: 1.12; wrapMode: Text.WrapAnywhere; maximumLineCount: root.small ? 3 : 400; elide: root.small ? Text.ElideRight : Text.ElideNone }
        }
    }
    Repeater {
        model: root.small ? [] : root.ask?.questions ?? []
        Column {
            id: one
            required property var modelData
            readonly property var q: modelData
            width: root.width; spacing: 3
            Txt { text: one.q.question; width: parent.width; wrapMode: Text.Wrap; elide: Text.ElideNone; bottomPadding: 4 }
            Repeater {
                model: one.q.options
                Item {
                    id: choice
                    required property var modelData
                    readonly property bool on: (root.picks[one.q.question] ?? []).includes(modelData.label)
                    width: root.width; height: said.height + 14
                    Rectangle { anchors.fill: parent; radius: 8; color: choice.on ? Qt.alpha(Theme.text, 0.1) : "transparent"; Tap { enabled: root.ask?.answerable ?? false; label: choice.modelData.label; activeFocusOnTab: true; Keys.onSpacePressed: clicked(null); onClicked: root.pick(one.q, choice.modelData.label) } }
                    Icon { x: 8; y: 8; size: 17; name: one.q.multi ? choice.on ? "check_box" : "check_box_outline_blank" : choice.on ? "radio_button_checked" : "radio_button_unchecked"; color: choice.on ? Theme.text : Theme.dim }
                    Column { id: said; x: 34; y: 7; width: parent.width - 44; Txt { text: choice.modelData.label; width: parent.width } Txt { visible: !!text; text: choice.modelData.description ?? ""; soft: true; size: 12; width: parent.width; wrapMode: Text.Wrap; elide: Text.ElideNone } }
                }
            }
        }
    }
    Row {
        spacing: 6; enabled: !ready.running; opacity: enabled ? 1 : 0.45
        Behavior on opacity { NumberAnimation { duration: 150 } }
        Btn { visible: root.whole && !root.asking; on: true; text: "Allow"; onClicked: { Agents.answer(root.ask.id, true); root.gone() } }
        Btn { visible: root.asking && !root.small && (root.ask?.answerable ?? false); on: true; text: "Send"; enabled: root.complete; opacity: enabled ? 1 : 0.4; onClicked: { root.send(); root.gone() } }
        Btn { visible: !root.whole; on: true; text: root.asking ? "Answer" : "Read all of it"; onClicked: root.more() }
        Btn { visible: !root.asking; text: "Deny"; onClicked: { Agents.answer(root.ask.id, false); root.gone() } }
        Btn { visible: !root.small && !root.asking && (root.ask?.always ?? false); text: "Always allow"; onClicked: { Agents.answer(root.ask.id, true, true); root.gone() } }
        Btn { visible: !Wm.kde; flat: true; icon: "terminal"; text: root.small ? "" : "Terminal"; label: "Go to its terminal"; onClicked: { const s = Agents.sessions.find(x => x.sid === root.ask.sid); if (s) Agents.show(s); root.gone() } }
    }
    Txt { visible: !root.small && !root.asking && !!root.ask?.rule; width: parent.width; text: "Always means: " + (root.ask?.rule ?? ""); soft: true; size: 12 }
}
