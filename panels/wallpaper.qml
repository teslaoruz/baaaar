import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.core
import qs.ui

Panel {
    id: root
    wide: 860; middle: true
    readonly property var found: Tools.walls.filter(f => !field.text || f.slice(Tools.wallDir.length).toLowerCase().includes(field.text.toLowerCase()))
    Component.onCompleted: Tools.findWalls()
    function begin() { field.input.forceActiveFocus() }
    Head {
        title: "Wallpaper"
        Field { id: field; width: 220; implicitHeight: 32; icon: "search"; hint: "Search"; anchors.verticalCenter: parent.verticalCenter }
        Btn { icon: "shuffle"; text: "Surprise me"; enabled: Tools.walls.length > 0; onClicked: Tools.shuffle(); anchors.verticalCenter: parent.verticalCenter }
        Btn { icon: "folder_open"; label: "Open the folder"; onClicked: { Qt.openUrlExternally("file://" + Tools.wallDir); root.bar.close() } anchors.verticalCenter: parent.verticalCenter }
    }
    GridView {
        id: grid
        width: root.inner + 10; height: 480; clip: true
        cellWidth: Math.floor(width / 4); cellHeight: 134
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 268
        model: root.found
        delegate: Item {
            id: cell
            required property string modelData
            readonly property bool on: String(Theme.picture).endsWith(encodeURI(modelData)) || String(Theme.picture).endsWith(modelData)
            width: grid.cellWidth; height: grid.cellHeight
            ClippingRectangle {
                anchors { fill: parent; rightMargin: 10; bottomMargin: 10 }
                radius: 14; color: Theme.card
                Image { anchors.fill: parent; source: "file://" + cell.modelData.split("/").map(encodeURIComponent).join("/"); sourceSize.width: 320; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; opacity: status === Image.Ready ? 1 : 0; scale: spot.containsMouse ? 1.05 : 1; Behavior on opacity { NumberAnimation { duration: 180 } } Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } } }
                Rectangle { visible: spot.containsMouse; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 28; color: "#a0000000"; Txt { anchors { fill: parent; leftMargin: 10; rightMargin: 10 } text: cell.modelData.split("/").pop(); size: 11.5; color: "#ffffff" } }
            }
            Rectangle { visible: cell.on || spot.activeFocus; anchors { fill: parent; rightMargin: 10; bottomMargin: 10 } radius: 14; color: "transparent"; border { width: 3; color: Theme.accent } }
            MouseArea { id: spot; anchors { fill: parent; rightMargin: 10; bottomMargin: 10 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; activeFocusOnTab: true; Keys.onReturnPressed: clicked(null); Accessible.role: Accessible.Button; Accessible.name: cell.modelData.split("/").pop(); onClicked: Tools.wall(cell.modelData) }
        }
        Column {
            visible: !grid.count; anchors.centerIn: parent; spacing: 8
            Icon { name: "wallpaper"; size: 30; color: Theme.faint; anchors.horizontalCenter: parent.horizontalCenter }
            Txt { text: field.text ? "None with that name" : "No pictures in " + Tools.wallDir; soft: true; anchors.horizontalCenter: parent.horizontalCenter }
            Btn { visible: !field.text; icon: "settings"; text: "Choose another folder"; anchors.horizontalCenter: parent.horizontalCenter; onClicked: root.bar.show("settings", root.bar.origin, "System") }
        }
    }
    Txt { visible: grid.count > 0; text: root.found.length + " pictures" + (Config.c.look.palette === "wallpaper" ? "; the bar takes its colours from the one you choose" : ""); soft: true; size: 12 }
}
