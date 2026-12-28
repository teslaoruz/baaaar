// One line of a menu. `mark`: "" nothing, "off" or "on" a tick, "radio" a dot. `more` leads to another menu.
import QtQuick
import qs.core

Rectangle {
    id: root
    property string icon: ""
    property string image: ""
    property string text: ""
    property string sub: ""
    property string mark: ""
    property bool more: false
    property bool can: true
    property bool bad: false
    property bool shut: false             // has a cross at its end
    property color ink: Theme.dim
    readonly property bool hot: spot.containsMouse || activeFocus || cross.hovered
    signal clicked()
    signal closed()
    width: parent?.width ?? 0; height: 38; radius: Math.min(11, Theme.k.panelRadius)
    color: hot && can ? bad ? Qt.alpha(Theme.bad, 0.18) : Theme.track : "transparent"
    opacity: can ? 1 : 0.45
    activeFocusOnTab: can
    Accessible.role: Accessible.MenuItem; Accessible.name: text
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()
    Icon { x: 11; visible: !root.image; name: root.mark === "on" ? "check" : root.mark === "radio" ? "radio_button_checked" : root.mark ? "" : root.icon; size: 18; color: root.bad ? Theme.bad : root.mark ? Theme.accent : root.hot ? Theme.text : root.ink; anchors.verticalCenter: parent.verticalCenter }
    Image { x: 11; visible: !!root.image; width: 18; height: 18; source: root.image; sourceSize: Qt.size(36, 36); anchors.verticalCenter: parent.verticalCenter }
    Txt { x: 41; height: parent.height; width: parent.width - x - 14 - end.width; text: root.text; font.weight: 500; color: root.bad ? Theme.bad : Theme.text }
    MouseArea { id: spot; anchors.fill: parent; enabled: root.can; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
    Row {
        id: end
        anchors { right: parent.right; rightMargin: root.shut ? 4 : 10; verticalCenter: parent.verticalCenter }
        spacing: 4
        Txt { visible: !!root.sub; text: root.sub; soft: true; size: 12; anchors.verticalCenter: parent.verticalCenter }
        Icon { visible: root.more; name: "chevron_right"; size: 17; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
        Btn { id: cross; readonly property bool hovered: hoverer.hovered; visible: root.shut; icon: "close"; iconSize: 16; implicitWidth: 30; implicitHeight: 30; label: "Close"; onClicked: root.closed(); HoverHandler { id: hoverer } }
    }
}
