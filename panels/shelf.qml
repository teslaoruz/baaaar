// The shelf: things are dropped here, and dragged or copied out again.
import QtQuick
import Quickshell
import qs.core
import qs.ui
import "../core/logic.js" as L

Panel {
    id: root
    wide: 452; spacing: 12
    readonly property var items: Shelf.items
    property var picked: []                                  // ids
    readonly property var some: items.filter(i => picked.includes(i.id))
    readonly property int columns: 4
    readonly property real cell: inner / columns
    Component.onCompleted: Shelf.look()
    Keys.onPressed: e => {
        if (e.matches(StandardKey.Paste)) Shelf.paste()
        else if (e.matches(StandardKey.Copy)) { if (items.length) Shelf.copy(some.length ? some : items) }
        else if (e.matches(StandardKey.SelectAll)) picked = items.map(i => i.id)
        else if (e.key === Qt.Key_Delete && some.length) { Shelf.drop(picked); picked = [] }
        else return
        e.accepted = true
    }
    function menu(item, x, y, i) {
        const file = i.path && !i.gone, these = picked.includes(i.id) && some.length > 1 ? some : [i]
        popover.show(item, x, y, (these.length > 1 ? [{ icon: "content_copy", text: "Copy " + these.length + " things", run: () => Shelf.copy(these) }] : [
            i.text ? null : { icon: "open_in_new", text: "Open", run: () => { root.bar.close(); Shelf.open(i) } },
            file ? { icon: "folder_open", text: "Show in its folder", run: () => { root.bar.close(); Shelf.show(i) } } : null,
            { icon: "content_copy", text: i.text ? "Copy the words" : i.link ? "Copy the link" : "Copy the file", run: () => i.path ? Shelf.copy([i]) : Quickshell.clipboardText = i.text ?? i.link },
            file && /^image\/png/.test(i.mime ?? "") ? { icon: "image", text: "Copy the picture", run: () => Tools.copy({ image: i.path }) } : null,
            i.path ? { icon: "link", text: "Copy where it is", run: () => Quickshell.clipboardText = i.path } : null,
            Companion.here && Companion.clever && !i.gone && i.mime !== "inode/directory" ? { icon: "motion_photos_on", text: "Ask " + Companion.name + " about it", run: () => root.bar.show("companion", root.bar.isles.find(b => b.name === "companion") ?? root.bar.origin, i.path ? "file:" + i.path : "words:" + (i.text ?? i.link)) } : null
        ].filter(l => l)).concat([null, { icon: "playlist_remove", text: "Take off the shelf", bad: true, run: () => { Shelf.drop(these.map(t => t.id)); root.picked = [] } }]))
    }

    Head {
        title: "Shelf"
        Btn { icon: "content_paste"; label: "Paste onto the shelf"; onClicked: Shelf.paste() }
        Btn { visible: root.items.length > 0; icon: root.picked.length === root.items.length ? "deselect" : "select_all"; label: "Pick all"; onClicked: root.picked = root.picked.length === root.items.length ? [] : root.items.map(i => i.id) }
        Btn { visible: root.items.length > 0; icon: "content_copy"; label: root.some.length ? "Copy what is picked" : "Copy everything"; onClicked: Shelf.copy(root.some.length ? root.some : root.items) }
        Btn { visible: root.items.length > 0; icon: "playlist_remove"; label: root.some.length ? "Take what is picked off" : "Clear the shelf"; onClicked: { Shelf.drop(root.some.length ? root.picked : root.items.map(i => i.id)); root.picked = [] } }
    }
    // Nothing yet, or something is being held over it.
    Rectangle {
        id: tray
        width: root.inner; height: root.items.length ? Math.min(list.contentHeight, 4 * list.cellHeight, root.bar.tall - 260) : 190
        radius: 18; color: landing.containsDrag ? Qt.alpha(Theme.accent, 0.14) : root.items.length ? "transparent" : Theme.card
        border { width: landing.containsDrag ? 2 : 0; color: Theme.accent }
        Column {
            visible: !root.items.length
            anchors.centerIn: parent; spacing: 8
            Icon { name: "move_to_inbox"; size: 38; color: landing.containsDrag ? Theme.accent : Theme.faint; anchors.horizontalCenter: parent.horizontalCenter }
            Txt { text: "Put something here for later"; size: 15; anchors.horizontalCenter: parent.horizontalCenter }
            Txt { text: "Drop files, pictures, links or words on the bar,\nor press Ctrl+V. Then drag them out anywhere."; soft: true; horizontalAlignment: Text.AlignHCenter; lineHeight: 1.25; anchors.horizontalCenter: parent.horizontalCenter }
        }
        GridView {
            id: list
            anchors.fill: parent; clip: true
            cellWidth: Math.floor(root.cell); cellHeight: 118
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            model: ScriptModel { values: root.items; objectProp: "id" }
            delegate: Item {
                id: tile
                required property var modelData
                readonly property var i: modelData
                readonly property bool on: root.picked.includes(i.id)
                readonly property bool image: !!i.path && !i.gone && /^image\/(png|jpeg|webp|gif|svg|bmp|avif)/.test(i.mime ?? "")
                /// Dragging a picked one takes all that are picked.
                readonly property var load: on && root.some.length > 1 ? root.some : [i]
                width: list.cellWidth; height: list.cellHeight
                opacity: i.gone || Shelf.out.includes(i.id) ? 0.4 : 1
                Rectangle { anchors { fill: parent; margins: 3 } radius: 15; color: tile.on ? Qt.alpha(Theme.accent, 0.22) : hand.containsMouse ? Theme.track : Theme.card; border { width: tile.on ? 1.5 : 1; color: tile.on ? Theme.accent : Qt.alpha(Theme.text, 0.05) } }
                Item {
                    id: face
                    x: 12; y: 12; width: parent.width - 24; height: 62
                    Image { id: thumb; visible: tile.image; anchors.centerIn: parent; width: Math.min(parent.width, 62 * implicitWidth / Math.max(1, implicitHeight)); height: Math.min(62, width * implicitHeight / Math.max(1, implicitWidth)); fillMode: Image.PreserveAspectFit; source: tile.image ? Shelf.url(tile.i) : ""; sourceSize.height: 124; asynchronous: true; mipmap: true }
                    AppIcon { visible: !!tile.i.path && !tile.image; anchors.centerIn: parent; size: 50; icon: [(tile.i.mime ?? "").replace(/\//g, "-"), (tile.i.mime ?? "").split("/")[0] + "-x-generic", "text-x-generic"].find(n => Quickshell.iconPath(n, true)) ?? ""; name: tile.i.name }
                    Rectangle { visible: !tile.i.path; anchors.fill: parent; radius: 9; color: Qt.alpha(Theme.text, 0.05); Txt { visible: !!tile.i.text; anchors { fill: parent; margins: 6 } text: tile.i.text ?? ""; size: 9; soft: true; wrapMode: Text.Wrap; verticalAlignment: Text.AlignTop; maximumLineCount: 5 } Icon { visible: !!tile.i.link; anchors.centerIn: parent; name: "link"; size: 28; color: Theme.family.link } }
                }
                Txt { x: 10; y: 79; width: parent.width - 20; text: tile.i.name; size: 11.5; elide: Text.ElideMiddle; horizontalAlignment: Text.AlignHCenter }
                Txt { x: 10; y: 95; width: parent.width - 20; text: tile.i.gone ? "No longer there" : tile.i.text ? "Words" : tile.i.link ? "Link" : tile.i.mime === "inode/directory" ? "Folder" : L.bytes(tile.i.size ?? 0); size: 10.5; soft: true; horizontalAlignment: Text.AlignHCenter }
                Item { id: ghost }
                Drag.active: hand.drag.active
                Drag.dragType: Drag.Automatic
                Drag.supportedActions: Qt.CopyAction | Qt.MoveAction | Qt.LinkAction
                Drag.proposedAction: Qt.CopyAction
                Drag.mimeData: Shelf.mime(load)
                Drag.onDragStarted: { Shelf.out = load.map(l => l.id); root.bar.handing = true }
                Drag.onDragFinished: a => { root.bar.handing = false; Shelf.taken(Shelf.out, a !== Qt.IgnoreAction); root.picked = [] }
                MouseArea {
                    id: hand
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.OpenHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    drag.target: tile.i.gone ? null : ghost; drag.threshold: 7
                    Accessible.role: Accessible.Button; Accessible.name: tile.i.name
                    onPressed: face.grabToImage(r => tile.Drag.imageSource = r.url)
                    onClicked: m => m.button === Qt.RightButton ? root.menu(this, m.x, m.y, tile.i) : root.picked = tile.on ? root.picked.filter(p => p !== tile.i.id) : root.picked.concat(tile.i.id)
                    onDoubleClicked: m => { if (m.button === Qt.LeftButton && !tile.i.gone) { root.bar.close(); Shelf.open(tile.i) } }
                }
                Btn { visible: hand.containsMouse || hovered; readonly property bool hovered: over.hovered; anchors { right: parent.right; top: parent.top; margins: 6 } implicitWidth: 24; implicitHeight: 24; radius: 12; color: Theme.panel; icon: "close"; iconSize: 14; label: "Take off the shelf"; onClicked: { Shelf.drop([tile.i.id]); root.picked = root.picked.filter(p => p !== tile.i.id) } HoverHandler { id: over } }
            }
        }
        DropArea { id: landing; anchors.fill: parent; enabled: !Shelf.out.length; onEntered: d => d.accept(Qt.CopyAction); onPositionChanged: d => d.accept(Qt.CopyAction); onDropped: d => Shelf.take(d) }
    }
    Txt { visible: root.items.length > 0; text: root.some.length ? root.some.length + " picked. Drag one and all of them come along" : "Drag them out, or copy and paste them somewhere else"; soft: true; size: 12 }
    Popover { id: popover; parent: root }
}
