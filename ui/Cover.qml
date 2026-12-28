// The cover of what is playing.
import QtQuick
import Quickshell.Widgets
import qs.core

ClippingRectangle {
    id: root
    radius: 9; color: Theme.track
    Icon { anchors.centerIn: parent; name: "music_note"; size: root.width * 0.45; fill: 1; color: Theme.dim }
    Image { anchors.fill: parent; source: Sys.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(root.width * 2.5, root.height * 2.5); asynchronous: true; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 200 } } }
}
