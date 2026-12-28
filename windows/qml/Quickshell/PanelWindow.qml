// A window at an edge of the screen. The host keeps its strip of the screen free and lets clicks beside `mask` through.
import QtQuick
import Host
Window {
    id: root
    property Edges anchors: Edges {}
    property real implicitWidth: 100
    property real implicitHeight: 100
    property int exclusiveZone: 0
    property int exclusionMode: ExclusionMode.Normal
    property var mask: null
    /// [[x, y, width, height, taken away]], or null: all of it.
    readonly property var places: mask ? flat(mask, false) : null
    function flat(r, minus) { return [[r.x, r.y, r.width, r.height, minus]].filter(p => p[2] > 0 && p[3] > 0).concat(...[...r.regions].map(k => flat(k, k.intersection === Intersection.Subtract))) }
    readonly property int zone: exclusionMode === ExclusionMode.Normal ? exclusiveZone : 0
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
    x: screen.virtualX + (anchors.right && !anchors.left ? screen.width - width : 0)
    /// [above, below]: what the taskbar has taken there.
    readonly property var taken: Panels.insets[screen.name] ?? [0, 0]
    y: screen.virtualY + (anchors.bottom && !anchors.top ? screen.height - height - taken[1] : taken[0])
    width: anchors.left && anchors.right ? screen.width : implicitWidth
    height: anchors.top && anchors.bottom ? screen.height - taken[0] - taken[1] : implicitHeight
    onPlacesChanged: Panels.mask(root, places)
    onZoneChanged: Panels.reserve(root, zone, anchors.bottom)
    Component.onCompleted: { visible = true; Panels.add(root); Panels.mask(root, places); Panels.reserve(root, zone, anchors.bottom) }
}
