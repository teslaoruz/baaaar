pragma Singleton
// The user's settings and small data. Files: ~/.config/baaaar/config.json and state.json, read again when they change.
import QtQuick
import Quickshell
import Quickshell.Io
import "logic.js" as L

Singleton {
    id: root
    readonly property string dir: Quickshell.env("BAAAAR_HOME") || (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/baaaar"
    property var own: ({})
    readonly property var c: L.merge(L.DEFAULTS, own)
    property var state: ({})
    property string problem: ""

    function set(path, value) { change(L.put(own, path, value)) }
    function apply(look) { change(L.merge(own, look)) }
    function change(next) {
        // A file that cannot be read is kept next to the new one, never thrown away.
        if (problem) { Quickshell.execDetached(["cp", dir + "/config.json", dir + "/config.broken.json"]); problem = "" }
        own = next
        saveConfig.restart()
    }
    function keep(key, value) { state = L.put(state, key, value); saveState.restart() }

    FileView {
        id: configFile
        path: root.dir + "/config.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const next = JSON.parse(text() || "{}")
                if (JSON.stringify(next) !== JSON.stringify(root.own)) root.own = next
                root.problem = ""
            } catch (e) { root.problem = String(e.message) }
        }
    }
    FileView {
        id: stateFile
        path: root.dir + "/state.json"
        blockLoading: true
        printErrors: false
        onLoaded: { try { root.state = JSON.parse(text()) } catch (e) { console.warn("state.json:", e.message) } }
    }
    Timer { id: saveConfig; interval: 250; onTriggered: configFile.setText(JSON.stringify(root.own, null, 2) + "\n") }
    Timer { id: saveState; interval: 250; onTriggered: stateFile.setText(JSON.stringify(root.state) + "\n") }
    // Touch both, so that they are read before anything is drawn.
    Component.onCompleted: { configFile.text(); stateFile.text() }
}
