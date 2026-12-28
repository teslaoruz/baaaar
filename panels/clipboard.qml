import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.core
import qs.ui

Panel {
    id: root
    wide: 440
    readonly property var found: Tools.clips.filter(c => !field.text || (c.text ?? "image").toLowerCase().includes(field.text.toLowerCase())).sort((a, b) => !!b.pin - !!a.pin)
    function begin() { field.input.forceActiveFocus() }
    function take(c) { if (!c) return; Tools.copy(c); bar.close(); Sys.say("Copied again", c.text?.trim().slice(0, 60) ?? "Image", "content_paste", 1800) }
    Head {
        title: "Clipboard"
        Btn { visible: Tools.clips.some(c => !c.pin); icon: "clear_all"; text: "Forget all"; onClicked: Tools.forget(); anchors.verticalCenter: parent.verticalCenter }
    }
    Field {
        id: field
        width: root.inner; icon: "search"; hint: "Search what was copied"
        onEdited: list.currentIndex = 0
        onAccepted: root.take(root.found[list.currentIndex])
        Keys.onPressed: e => { const by = { [Qt.Key_Down]: 1, [Qt.Key_Up]: -1 }[e.key]; if (by) { list.currentIndex = Math.min(list.count - 1, Math.max(0, list.currentIndex + by)); e.accepted = true } }
    }
    ListView {
        id: list
        width: root.inner; height: count ? Math.min(contentHeight, 440) : 120; clip: true; spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: root.found
        highlightMoveDuration: 0
        delegate: Card {
            id: clip
            required property var modelData
            required property int index
            readonly property bool at: ListView.isCurrentItem
            readonly property string colour: /^#([0-9a-f]{6}|[0-9a-f]{8})$/i.test((modelData.text ?? "").trim()) ? modelData.text.trim().slice(0, 7) : ""
            width: root.inner; height: modelData.image ? 110 : Math.min(84, words.implicitHeight + 26)
            color: at ? Theme.track : Theme.card
            Rectangle { visible: !!clip.colour; x: 14; width: 22; height: 22; radius: 7; color: clip.colour || "transparent"; border { width: 1; color: Theme.track } anchors.verticalCenter: parent.verticalCenter }
            Txt { id: words; visible: !clip.modelData.image; x: clip.colour ? 48 : 14; y: 13; width: parent.width - x - 84; height: parent.height - 26; text: (clip.modelData.text ?? "").trim().slice(0, 400); font.weight: 500; wrapMode: Text.Wrap; maximumLineCount: 3; verticalAlignment: Text.AlignTop }
            ClippingRectangle { visible: !!clip.modelData.image; x: 12; y: 12; width: Math.min(pic.implicitWidth * 86 / Math.max(1, pic.implicitHeight), parent.width - 108); height: 86; radius: 10; color: Theme.track; Image { id: pic; anchors.fill: parent; source: clip.modelData.image ? "file://" + clip.modelData.image : ""; sourceSize.height: 200; fillMode: Image.PreserveAspectCrop; asynchronous: true } }
            MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; Accessible.role: Accessible.Button; Accessible.name: clip.modelData.text ?? "Image"; onPositionChanged: list.currentIndex = clip.index; onClicked: root.take(clip.modelData) }
            Row {
                visible: clip.at || !!clip.modelData.pin
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                Btn { icon: "keep"; iconSize: 17; label: "Keep it"; ink: clip.modelData.pin ? Theme.accent : Theme.dim; onClicked: Tools.pin(clip.modelData) }
                Btn { visible: clip.at; icon: "close"; iconSize: 17; label: "Forget it"; ink: Theme.dim; onClicked: Tools.drop(clip.modelData) }
            }
        }
        Column {
            visible: !list.count; anchors.centerIn: parent; spacing: 8
            Icon { name: "content_paste"; size: 28; color: Theme.faint; anchors.horizontalCenter: parent.horizontalCenter }
            Txt { text: !Config.c.services.clipboard ? "Turned off in Settings, System" : field.text ? "Nothing like that" : "What you copy shows up here"; soft: true }
        }
    }
    Txt { text: "Kept in memory only; passwords from a password manager are left out"; soft: true; size: 11.5; width: Math.min(implicitWidth, root.inner) }
}
