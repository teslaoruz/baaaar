import QtQuick
import qs.core

Text {
    id: root
    property real size: 13
    property bool soft: false   // second in line: lighter and dimmer
    property string like: ""    // keep the room this text would take, so that digits do not make things twitch
    color: soft ? Theme.dim : Theme.text
    font.family: Theme.font
    font.pixelSize: size
    font.weight: soft ? 400 : Theme.k.weight
    font.features: ({ tnum: 1 })
    textFormat: Text.PlainText
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    width: like ? Math.ceil(Math.max(implicitWidth, room.advanceWidth)) : implicitWidth
    TextMetrics { id: room; font: root.font; text: root.like }
}
