// Pages next to each other; the mark slides to the chosen one. `tabs`: [key, words, count?].
import QtQuick
import qs.core

Rectangle {
    id: root
    property var tabs: []
    property string at: tabs[0]?.[0] ?? ""
    signal chosen(string key)
    readonly property real one: (width - 6) / Math.max(1, tabs.length)
    width: parent?.width ?? 0
    implicitHeight: 36; radius: Math.min(10, Theme.k.panelRadius)
    color: Qt.alpha(Theme.text, 0.05)
    Rectangle {
        x: 3 + slide.value; y: 3; width: root.one; height: parent.height - 6; radius: Math.min(8, parent.radius)
        color: Theme.track
        Spring { id: slide; to: root.one * Math.max(0, root.tabs.findIndex(t => t[0] === root.at)); omega: 24; zeta: 0.85 }
    }
    Row {
        x: 3; y: 3
        Repeater {
            model: root.tabs
            Item {
                id: tab
                required property var modelData
                readonly property bool on: modelData[0] === root.at
                width: root.one; height: root.height - 6
                Row {
                    anchors.centerIn: parent; spacing: 7
                    Txt { text: tab.modelData[1]; color: tab.on ? Theme.text : Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                    Rectangle {
                        visible: !!tab.modelData[2]; width: Math.max(18, n.implicitWidth + 10); height: 18; radius: 9; color: Theme.track; anchors.verticalCenter: parent.verticalCenter
                        Txt { id: n; anchors.centerIn: parent; text: tab.modelData[2] ?? ""; size: 11; color: Theme.text }
                    }
                }
                Tap { radius: 10; label: tab.modelData[1]; activeFocusOnTab: true; Keys.onReturnPressed: root.chosen(tab.modelData[0]); onClicked: root.chosen(tab.modelData[0]) }
            }
        }
    }
}
