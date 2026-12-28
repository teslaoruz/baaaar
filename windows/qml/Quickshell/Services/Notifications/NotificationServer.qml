// Windows shows its notifications itself; there is nothing to serve.
import QtQml
QtObject { property bool actionsSupported; property bool imageSupported; property bool bodySupported; property bool keepOnReload; property var trackedNotifications: ({ values: [] }); signal notification(var n) }
