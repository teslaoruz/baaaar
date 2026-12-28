// What the companion says next to its mark: a line that goes away by itself, or a request that stays until it is answered.
import QtQuick
import qs.core

Glass {
    id: root
    required property var bar
    readonly property var by: bar.isles.find(i => i.name === "companion" && i.shown) ?? null
    readonly property bool on: !!Companion.note && !!by && !bar.open
    property var kept: null                 // still there while it fades
    readonly property var ask: kept?.ask ?? null
    Connections { target: Companion; function onNoteChanged() { if (Companion.note) root.kept = Companion.note } }
    Component.onCompleted: kept = Companion.note
    function open() { Companion.note = null; bar.show("companion", by) }

    visible: opacity > 0
    opacity: on ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Config.c.motion.on ? 160 : 0 } }
    fill: Theme.panel; radius: Math.min(14, Theme.k.panelRadius)
    width: ask ? 400 : Math.min(360, Math.max(title.implicitWidth, more.implicitWidth)) + 60
    height: inside.implicitHeight + 24
    x: Math.max(6, Math.min(bar.wide - width - 6, (by?.x ?? 0) + (by?.width ?? 0) / 2 - width / 2))
    HoverHandler { onHoveredChanged: Companion.hold(hovered) }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; Accessible.role: Accessible.Button; Accessible.name: title.text; onClicked: root.open() }
    Column {
        id: inside
        x: 14; y: 12; width: parent.width - 28; spacing: 3
        Txt { id: title; width: parent.width - 28; text: root.ask ? root.ask.name + " " + (root.ask.questions.length ? "has a question" : Companion.wish(root.ask.tool)) : root.kept?.title ?? "" }
        Txt { id: more; visible: !!text; width: root.ask ? parent.width : parent.width; text: root.ask ? root.ask.questions[0]?.question ?? "" : root.kept?.text ?? ""; soft: true; size: 12.5; wrapMode: Text.Wrap; maximumLineCount: 3 }
        Item { visible: !!root.ask; width: 1; height: 5 }
        Request { visible: !!root.ask; width: parent.width; ask: root.ask; small: true; onMore: root.open() }
    }
    Btn { anchors { right: parent.right; top: parent.top; margins: 6 } icon: "close"; iconSize: 15; implicitWidth: 26; implicitHeight: 26; label: "Not now"; onClicked: Companion.note = null }
}
