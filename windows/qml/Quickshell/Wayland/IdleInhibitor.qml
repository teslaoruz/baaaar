import QtQml
import Host
QtObject { property var window; property bool enabled; onEnabledChanged: Panels.stayAwake(enabled); Component.onDestruction: Panels.stayAwake(false) }
