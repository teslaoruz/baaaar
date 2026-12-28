// A rectangle with others in it. PanelWindow turns it into the places that take clicks.
import QtQml
QtObject {
    property real x; property real y; property real width; property real height; property real radius
    property int intersection: Intersection.Combine
    default property list<QtObject> regions
}
