// Something without a place of its own, like a window, that exists only while `active`.
import QtQml
Instantiator {
    readonly property var item: object
    model: 1
}
