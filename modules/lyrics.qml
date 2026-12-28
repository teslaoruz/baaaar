import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    panel: "home"
    shown: Sys.playing && (Sys.lines.length > 0 || !o.hide)
    onClicked: b => { if (b === Qt.MiddleButton) Sys.player?.togglePlaying() }
    Item {
        width: root.o.width; height: parent.height; clip: true
        Sung { visible: !!Sys.line; most: root.o.width; ink: root.ink; anchors.centerIn: parent; width: implicitWidth }
        // Between the lines and without any: what is playing.
        Txt { visible: !Sys.line; text: Sys.lines.length ? "♪" : Sys.title + (Sys.artist ? "  ·  " + Sys.artist : ""); soft: true; width: Math.min(implicitWidth, parent.width); anchors.centerIn: parent }
    }
}
