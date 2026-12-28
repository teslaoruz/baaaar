import QtQuick
import qs.core

Rectangle {
    id: root
    property alias text: input.text
    property alias input: input
    property string hint: ""
    property string icon: ""
    property real size: 13
    signal accepted(string text)
    signal edited(string text)
    implicitWidth: 200; implicitHeight: 36; radius: Math.min(10, height / 2, Theme.k.panelRadius * 0.6)
    color: Theme.card
    border { width: input.activeFocus ? 1 : 0; color: Qt.alpha(Theme.accent, 0.7) }
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: input.forceActiveFocus() }
    Icon { id: glyph; visible: !!root.icon; name: root.icon; x: 12; anchors.verticalCenter: parent.verticalCenter; color: Theme.dim; size: root.size + 5 }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: root.icon ? 20 + glyph.size : 12; rightMargin: 12 }
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text
        font { family: Theme.font; pixelSize: root.size }
        selectionColor: Theme.accent; selectedTextColor: Theme.on(Theme.accent)
        clip: true; selectByMouse: true
        activeFocusOnTab: true
        Accessible.name: root.hint
        onAccepted: root.accepted(text)
        onTextEdited: root.edited(text)
        Txt { anchors.fill: parent; visible: !input.text; text: root.hint; size: root.size; soft: true; color: Theme.faint }
    }
}
