// What every module is: a row of things on an island. The island handles hover, clicks and the wheel.
import QtQuick
import qs.core

Item {
    id: root
    required property var bar          // the window this is in
    required property string kind      // its name in the settings
    readonly property var o: Config.c.mod[kind] ?? {}
    readonly property color ink: Theme.ink(kind)
    property bool open: false          // the pointer rests on it and there is room to show more
    property string page: ""           // of the panel
    property bool shown: true
    property bool urgent: false        // shows itself even when it is tucked away
    property string panel: ""          // opened by a click
    property string tip: ""
    property real pad: bar.b.padding
    property real grow: 0              // taller than the bar by this much on each side
    property real reach: 0             // sticks out over the edge of the bar by this much
    property real rides: 0             // this wide, it sits on the edge of its neighbour and takes no place of its own
    property bool hovered: false       // the pointer is on it
    property alias spacing: row.spacing
    default property alias content: row.data
    signal clicked(int button)
    signal wheel(int step)
    implicitWidth: row.implicitWidth
    height: parent?.height ?? 0
    Row { id: row; height: parent.height; spacing: 7 }
}
