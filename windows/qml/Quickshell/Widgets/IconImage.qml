import QtQuick
Item {
    property real implicitSize: 16
    property alias source: picture.source
    property alias mipmap: picture.mipmap
    implicitWidth: implicitSize; implicitHeight: implicitSize
    width: implicitSize; height: implicitSize
    Image { id: picture; anchors.fill: parent; sourceSize: Qt.size(Math.ceil(width * Screen.devicePixelRatio), Math.ceil(height * Screen.devicePixelRatio)); fillMode: Image.PreserveAspectFit }
}
