// One of several. `options`: words, or [value, word].
import QtQuick
import qs.core

Flow {
    id: root
    property var options: []
    property var value
    signal chosen(var v)
    spacing: 6
    Repeater {
        model: root.options
        Btn {
            required property var modelData
            readonly property bool pair: typeof modelData === "object"   // a list that went through a model is no longer an Array
            readonly property var v: pair ? modelData[0] : modelData
            text: { const t = String(pair ? modelData[1] : modelData); return t[0].toUpperCase() + t.slice(1) }
            implicitHeight: 30
            color: on ? Qt.alpha(Theme.text, 0.18) : Theme.card; ink: on ? Theme.text : Theme.dim
            on: root.value === v
            onClicked: root.chosen(v)
        }
    }
}
