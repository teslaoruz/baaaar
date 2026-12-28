// The tile every app stands on, so that icons of all shapes make one row.
import QtQuick
import qs.core

Rectangle {
    property real size: 32
    width: size; height: size; radius: size * 0.29
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.alpha(Theme.text, Theme.dark ? 0.17 : 0.1) }
        GradientStop { position: 1; color: Qt.alpha(Theme.text, Theme.dark ? 0.07 : 0.05) }
    }
    border { width: 1; color: Qt.alpha(Theme.text, 0.07) }
}
