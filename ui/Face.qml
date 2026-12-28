// The user's picture, or their first letter.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.core

ClippingRectangle {
    id: root
    property var tries: [Quickshell.env("HOME") + "/.face", Quickshell.env("HOME") + "/.face.icon", "/var/lib/AccountsService/icons/" + Sys.user]
    property int at: 0
    width: 40; height: 40; radius: width / 2; color: Theme.accent
    Txt { anchors.centerIn: parent; text: (Sys.name[0] ?? "").toUpperCase(); size: root.width * 0.45; color: Theme.on(Theme.accent) }
    // Two missing files in a row are one and the same error, so the next one is also tried when the file changes.
    function next() { if (pic.status === Image.Error) at++ }
    Image { id: pic; anchors.fill: parent; source: root.tries[root.at] ? "file://" + root.tries[root.at] : ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(160, 160); onStatusChanged: Qt.callLater(root.next); onSourceChanged: Qt.callLater(root.next) }
}
