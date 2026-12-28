// The companion's card: what needs you, who is at work, and a place to ask. `bar.arg`: "file:<path>" or "words:<text>" to
// talk about, "ask:<question>".
import QtQuick
import Quickshell
import qs.core
import qs.ui
import "../core/logic.js" as L

Panel {
    id: root
    wide: 440; spacing: 12
    property string file: ""
    property string copied: ""
    property bool linking: false
    readonly property var gist: Agents.gist
    readonly property var others: Agents.sessions.filter(s => !Agents.asks.some(a => a.sid === s.sid))
    readonly property var next: [...Companion.reminders].sort((a, b) => a.at - b.at).slice(0, 2)
    readonly property bool offers: Companion.o.agents && Agents.apart.some(a => a !== "opencode" || others.length) && !Config.state.unlinked
    readonly property var limit: { const l = Sys.claude?.limits, hit = [["five_hour", "this session"], ["seven_day", "this week"]].filter(x => (l?.[x[0]]?.used ?? 0) >= Companion.o.limits)[0]; return hit ? l[hit[0]].used + "% of the Claude limit for " + hit[1] + " used, starts over in " + L.span(l[hit[0]].resets_at - Sys.minute.getTime() / 1000) : "" }
    readonly property var busy: Agents.sessions.filter(s => s.state === "working")
    property var ends: []                                // which ends are new to you, for as long as the card is open
    function begin() {
        file = ""; copied = ""
        ends = Agents.fresh.map(s => s.sid); Agents.look(Agents.fresh)
        Agents.check()
        if (bar.arg.startsWith("file:")) file = bar.arg.slice(5)
        else if (bar.arg.startsWith("words:")) copied = bar.arg.slice(6)
        else if (bar.arg.startsWith("ask:")) Companion.ask(bar.arg.slice(4), null, bar)
        if (Companion.clever) field.input.forceActiveFocus()
    }
    // What ends while you look at it needs no announcement.
    Connections { target: Agents; function onEnded(s) { root.ends = root.ends.concat(s.sid); Agents.look(Agents.fresh) } }
    function ask(text) { if (!text.trim() || Companion.thinking) return; Companion.ask(text, { file, copied }, bar); file = ""; copied = ""; field.text = "" }
    function ago(s) { const t = (Sys.now.getTime() - s.since) / 1000; return t < 60 ? "now" : L.span(t) }
    component Hair: Rectangle { width: root.inner; height: 1; color: Qt.alpha(Theme.text, 0.08) }

    // ── What matters now ──
    Item {
        width: root.inner; height: 36
        Mark { id: mark; size: 28; anchors.verticalCenter: parent.verticalCenter }
        Column {
            x: 42; anchors.verticalCenter: parent.verticalCenter; width: tools.x - x - 8
            Txt { width: parent.width; size: 14.5; text: Companion.thinking ? Companion.step || "Thinking" : root.gist?.title ?? Companion.name }
            Txt { visible: !!text; width: parent.width; soft: true; size: 12; text: Companion.thinking ? "" : root.gist && root.gist.more ? "and " + root.gist.more + " more" : root.gist && !root.gist.tone ? root.busy.length > 1 ? root.busy.map(s => s.name).join(", ") : "" : root.busy.length ? root.busy.map(s => s.name).join(", ") + (root.busy.length > 1 ? " are at work" : " is at work") : root.gist ? "" : Agents.sessions.length ? "Nobody is at work" : "Nothing needs you" }
        }
        Row {
            id: tools
            anchors { right: parent.right; rightMargin: -6; verticalCenter: parent.verticalCenter }
            Btn { visible: Acts.all.look.can; icon: "center_focus_strong"; label: "Ask about a part of the screen"; onClicked: Acts.go("look", root.bar) }
            Btn { visible: Companion.chat.length > 0; icon: "edit_square"; label: "New conversation"; onClicked: Companion.forget() }
            Btn { icon: "tune"; label: "Settings"; onClicked: root.bar.show("settings", root.bar.origin, "companion") }
        }
    }

    // ── What is asked ──
    Repeater {
        model: Agents.asks
        Column {
            required property var modelData
            width: root.inner; spacing: 10
            Txt { visible: Agents.asks.length > 1; text: modelData.name + " " + (modelData.questions.length ? "has a question" : Companion.wish(modelData.tool)) }
            Request { width: parent.width; ask: modelData; onGone: if (!Agents.asks.length && !root.others.length) root.bar.close() }
        }
    }

    // ── The others ──
    Hair { visible: root.others.length > 0 }
    ListView {
        visible: count > 0
        width: root.inner + 16; x: -8; height: Math.min(contentHeight, 5 * 46); clip: true; spacing: 0
        boundsBehavior: Flickable.StopAtBounds
        model: root.others
        delegate: Item {
            id: row
            required property var modelData
            readonly property var s: modelData
            readonly property bool fresh: s.state === "done" && root.ends.includes(s.sid)
            readonly property string says: s.state === "working" ? s.doing || s.task || "At work" : s.state === "waiting" ? s.text || "Waits for you in its terminal" : s.state === "done" ? L.first(s.text) || "Done" : s.task || "Quiet"
            width: ListView.view.width; height: 46
            Tap { radius: 9; label: "Go to " + row.s.name; activeFocusOnTab: true; Keys.onReturnPressed: clicked(null); onClicked: { const b = root.bar; Agents.show(row.s); b.close() } }
            Rectangle { x: 14; width: 6; height: 6; radius: 3; anchors.verticalCenter: parent.verticalCenter; color: row.s.state === "waiting" ? Theme.warn : row.fresh ? Theme.good : row.s.state === "working" ? Theme.text : Theme.faint; opacity: row.s.state === "idle" ? 0.5 : 1 }
            Column {
                x: 34; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - time.width - 22
                Row { spacing: 7; Txt { text: row.s.name; width: Math.min(implicitWidth, 200) } Txt { visible: row.s.agent !== "claude"; text: Agents.names[row.s.agent] ?? row.s.agent; soft: true; size: 12; anchors.verticalCenter: parent.verticalCenter } }
                Txt { width: parent.width; text: row.says; soft: true; size: 12; color: row.s.state === "waiting" ? Theme.warn : Theme.dim }
            }
            Txt { id: time; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } soft: true; size: 12; text: row.s.state === "working" || row.s.state === "waiting" ? root.ago(row.s) : row.s.took ? (row.s.took < 60000 ? Math.ceil(row.s.took / 1000) + "s" : L.span(row.s.took / 1000)) : "" }
        }
    }

    // ── Letting it answer them ──
    Column {
        visible: root.offers
        width: root.inner; spacing: 8
        Hair {}
        Item {
            width: parent.width; height: 34
            Txt { height: 34; width: parent.width - link.width - 10; soft: true; size: 12.5; text: "Answer your coding agents from here" }
            Row { id: link; anchors.right: parent.right; spacing: 2; Btn { visible: !root.linking; text: "Connect"; onClicked: root.linking = true } Btn { icon: "close"; iconSize: 15; label: "Do not offer this again"; onClicked: Config.keep("unlinked", true) } }
        }
        Column {
            visible: root.linking
            width: parent.width; spacing: 10
            Txt { width: parent.width; soft: true; size: 12.5; wrapMode: Text.Wrap; elide: Text.ElideNone; text: "This adds a hook to " + Agents.apart.map(a => Agents.files[a]).join(" and ") + ". A copy of each file is kept next to it, and what is in there now stays. Agents that are open now notice it when they are started again." }
            Row { spacing: 6; Btn { on: true; text: "Add it"; onClicked: { Agents.link(true); root.linking = false } } Btn { text: "Cancel"; onClicked: root.linking = false } }
        }
        Txt { visible: !!Agents.trouble; text: Agents.trouble; color: Theme.bad; width: parent.width }
    }

    // ── What is coming up ──
    Column {
        visible: root.next.length > 0
        width: root.inner; spacing: 0
        Hair {}
        Item { width: 1; height: 6 }
        Repeater {
            model: root.next
            Item {
                required property var modelData
                width: root.inner; height: 32
                Icon { name: "alarm"; size: 17; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                Txt { x: 28; height: 32; width: parent.width - 130; text: modelData.text }
                Txt { height: 32; anchors { right: parent.right; rightMargin: 32 } soft: true; size: 12.5; text: Qt.formatDateTime(new Date(modelData.at), modelData.at - Date.now() > 6.5e7 ? "ddd HH:mm" : "HH:mm") }
                Btn { anchors { right: parent.right; rightMargin: -6; verticalCenter: parent.verticalCenter } icon: "close"; iconSize: 15; label: "Drop this reminder"; onClicked: Config.keep("reminders", Companion.reminders.filter(r => r.at !== modelData.at)) }
            }
        }
    }

    // ── The conversation ──
    Hair { visible: Companion.clever }
    ListView {
        id: talk
        visible: Companion.clever && count > 0
        width: root.inner; height: Math.min(contentHeight, Math.max(150, root.bar.tall - 480 - Math.min(5, root.others.length) * 46)); clip: true; spacing: 14
        boundsBehavior: Flickable.StopAtBounds
        model: Companion.chat.concat(Companion.thinking && Companion.answer ? [{ me: false, text: Companion.answer, live: true }] : [])
        onContentHeightChanged: Qt.callLater(positionViewAtEnd)
        delegate: Column {
            id: line
            required property var modelData
            required property int index
            readonly property var m: modelData
            width: talk.width; spacing: 6
            // What you said stands on the right on a quiet ground; the answer is plain text.
            Item {
                width: parent.width; height: said.height
                Rectangle {
                    id: said
                    anchors.right: line.m.me ? parent.right : undefined
                    width: line.m.me ? Math.max(words.width, given.visible ? given.implicitWidth : 0) + 24 : parent.width; height: words.height + (given.visible ? 20 : 0) + (line.m.me ? 14 : 0); radius: 10
                    color: line.m.me ? Qt.alpha(Theme.text, 0.09) : "transparent"
                    Row { id: given; visible: !!line.m.file; x: 12; y: 7; spacing: 5; Icon { name: line.m.file === Companion.shot ? "center_focus_strong" : "attach_file"; size: 14; color: Theme.dim } Txt { text: line.m.file === Companion.shot ? "Part of the screen" : (line.m.file ?? "").split("/").pop(); size: 11.5; soft: true; width: Math.min(implicitWidth, talk.width * 0.7) } }
                    Txt { id: words; x: line.m.me ? 12 : 0; y: (line.m.me ? 7 : 0) + (given.visible ? 20 : 0); width: line.m.me ? Math.min(implicitWidth, talk.width * 0.8) : talk.width - 30; text: line.m.me ? line.m.text : L.linked(line.m.text); textFormat: line.m.me ? Text.PlainText : Text.StyledText; linkColor: Theme.accent; onLinkActivated: link => Qt.openUrlExternally(link)
                        HoverHandler { enabled: !!words.hoveredLink; cursorShape: Qt.PointingHandCursor }
                        font.weight: 400; size: 13.5; wrapMode: Text.Wrap; elide: Text.ElideNone; lineHeight: 1.25; color: line.m.wrong ? Theme.bad : Theme.text }
                }
                HoverHandler { id: over }
                Btn { visible: over.hovered && !line.m.me && !line.m.live && !line.m.wrong; anchors { right: parent.right; top: parent.top; topMargin: -6 } icon: "content_copy"; iconSize: 15; label: "Copy the answer"; onClicked: Quickshell.clipboardText = line.m.text }
                Btn { visible: !!line.m.wrong && !!Companion.last && line.index === talk.count - 1; anchors { right: parent.right; top: parent.top; topMargin: -6 } icon: "refresh"; label: "Ask again"; onClicked: Companion.again() }
            }
            Flow {
                visible: (line.m.done ?? []).length > 0
                width: parent.width; spacing: 6
                Repeater {
                    model: line.m.done ?? []
                    Btn {
                        required property var modelData
                        property bool undone: false
                        implicitHeight: 28; icon: undone ? "undo" : modelData.icon; iconSize: 15; opacity: undone ? 0.5 : 1
                        text: (modelData.text.length > 46 ? modelData.text.slice(0, 45) + "…" : modelData.text) + (modelData.back && !undone ? "  ·  undo" : "")
                        onClicked: { if (undone) return; if (modelData.back) { modelData.back(); undone = true } else modelData.run?.() }
                    }
                }
            }
        }
    }

    // ── Asking ──
    Column {
        visible: Companion.clever
        width: root.inner; spacing: 8
        Flow {
            readonly property bool given: !!root.file || !!root.copied
            readonly property var todo: (Config.state.todos ?? []).filter(t => !t.done)
            readonly property var ideas: given ? ["Explain this", "Sum it up", "Translate it to English"] : Companion.chat.length || Companion.thinking ? []
                : [].concat(Agents.sessions.length > 1 ? ["What are my agents doing?"] : [], todo.length > 1 ? ["Plan my day from my to-dos"] : [], ["Remind me of a break in an hour", "What can you do?"]).slice(0, 3)
            visible: given || ideas.length > 0
            width: parent.width; spacing: 6
            Btn { visible: parent.given; on: true; implicitHeight: 28; icon: root.file === Companion.shot ? "center_focus_strong" : root.file ? "attach_file" : "content_paste"; iconSize: 15; text: (root.file === Companion.shot ? "Part of the screen" : root.file ? root.file.split("/").pop() : root.copied.trim().replace(/\s+/g, " ")).slice(0, 34); label: "Leave it out"; onClicked: { root.file = ""; root.copied = "" } }
            Repeater { model: parent.ideas; Btn { required property string modelData; text: modelData; implicitHeight: 28; color: Theme.card; ink: Theme.dim; onClicked: root.ask(modelData) } }
        }
        Item {
            width: parent.width; height: 40
            Field { id: field; anchors.fill: parent; size: 13.5; hint: root.file || root.copied ? "Ask about it" : "Ask anything"; input.rightPadding: 70; onAccepted: t => root.ask(t) }
            Row {
                anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter } spacing: 2
                Btn { icon: "content_paste"; iconSize: 17; implicitWidth: 30; implicitHeight: 30; label: "Ask about what I copied"; onClicked: { root.copied = Quickshell.clipboardText; root.file = ""; field.input.forceActiveFocus() } }
                Btn { on: Companion.thinking || !!field.text.trim(); color: on ? Theme.active : Theme.track; icon: Companion.thinking ? "stop" : "arrow_upward"; iconSize: 17; implicitWidth: 30; implicitHeight: 30; label: Companion.thinking ? "Stop" : "Send"; onClicked: Companion.thinking ? Companion.stop() : root.ask(field.text) }
            }
        }
    }
    Txt { visible: !!root.limit; width: root.inner; soft: true; size: 12; text: root.limit; color: Theme.warn }
    DropArea { parent: root; anchors.fill: parent; z: -1; onEntered: d => d.accept(Qt.CopyAction); onPositionChanged: d => d.accept(Qt.CopyAction); onDropped: d => { const u = String(d.urls[0] ?? ""); if (u.startsWith("file:")) { root.file = Shelf.path(u); root.copied = "" } else { root.copied = u || d.text; root.file = "" } d.accept(Qt.CopyAction) } }
}
