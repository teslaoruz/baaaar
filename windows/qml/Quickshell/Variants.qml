// One of something for each thing in a list.
import QtQml
Instantiator {
    property var instances: []
    onObjectAdded: (i, o) => { const a = instances.slice(); a.splice(i, 0, o); instances = a }
    onObjectRemoved: (i, o) => instances = instances.filter(x => x !== o)
}
