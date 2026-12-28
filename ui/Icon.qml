// A Material Symbol by its name, in the cut and weight the user chose.
import QtQuick
import qs.core

Text {
    property string name
    text: name
    property real size: 18
    property real fill: 0
    color: Theme.text
    font.family: "Material Symbols " + Theme.k.icons[0].toUpperCase() + Theme.k.icons.slice(1)
    font.pixelSize: size
    font.variableAxes: ({ FILL: Theme.k.filled ? 1 : fill, wght: Theme.k.stroke, opsz: Math.min(48, Math.max(20, size)) })
    width: size; height: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    textFormat: Text.PlainText
    // These letters are made of parts that overlap. Qt's own drawing leaves holes there, the system's does not.
    renderType: Text.NativeRendering
    Accessible.ignored: true
}
