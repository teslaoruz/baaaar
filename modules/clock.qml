import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    panel: "home"; tip: Qt.formatDate(Sys.minute, "dddd, d MMMM yyyy")
    Txt { visible: !!root.o.date; text: Qt.formatDateTime(Sys.minute, root.o.date); soft: true; anchors.verticalCenter: parent.verticalCenter }
    Roll { on: root.o.roll; text: Qt.formatDateTime(/s/.test(root.o.time) ? Sys.now : Sys.minute, root.o.time || "HH:mm"); size: 14.5; anchors.verticalCenter: parent.verticalCenter }
}
