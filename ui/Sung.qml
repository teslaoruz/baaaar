// A line of a song, taking on colour word by word as it is sung. Gliding would look a little nicer and draw the bar 165 times a second.
import QtQuick
import qs.core

Item {
    id: root
    property real size: 13
    property color ink: Theme.accent
    property color rest: Theme.dim
    property bool karaoke: Config.c.mod.lyrics.karaoke
    property real most: 300
    readonly property string text: Sys.sung.s
    implicitWidth: Math.min(most, base.implicitWidth); implicitHeight: base.implicitHeight
    Txt { id: base; anchors.fill: parent; text: root.text; size: root.size; color: root.karaoke ? root.rest : root.ink }
    Txt { visible: root.karaoke; anchors.fill: parent; text: root.text.slice(0, Sys.sung.sung); size: root.size; color: root.ink }
}
