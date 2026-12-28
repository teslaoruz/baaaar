import QtQuick
import qs.core
Item { width: parent?.width ?? 0; height: 9; Rectangle { x: 6; width: parent.width - 12; height: 1; color: Qt.alpha(Theme.text, 0.09); anchors.verticalCenter: parent.verticalCenter } }
