// What has just happened: a message, or a change of volume, light or keyboard. It floats over the bar, because on it it would push everything aside.
import QtQuick
import Quickshell.Widgets
import qs.core
import "../core/logic.js" as L

Glass {
    id: root
    required property var bar
    property bool here: true     // not in the other window
    property string loud: ""     // what has just changed: volume, mic, light or keys
    readonly property string now: loud ? loud === "keys" ? "keys" : "level" : Sys.toast ? "toast" : ""
    readonly property bool on: now !== "" && here
    property string face: ""     // this and the message are still there while it fades
    property string kind: ""
    property var toast: null
    onNowChanged: if (now) face = now
    onLoudChanged: if (loud) kind = loud
    Connections { target: Sys; function onToastChanged() { if (Sys.toast) root.toast = Sys.toast } }
    Component.onCompleted: { toast = Sys.toast; face = now }

    readonly property string sound: Sys.muted + " " + Math.round(Sys.volume * 100)
    readonly property string mic: Sys.micMuted + " " + Math.round(Sys.micVolume * 100)
    readonly property int light: Math.round(Sys.brightness * 100)
    readonly property string keys: Wm.keys
    property bool settled: false
    function tell(what) { if (settled && Config.c.mod.pill.volume && !bar.open) { loud = what; quiet.restart() } }
    onSoundChanged: tell("volume")
    onMicChanged: tell("mic")
    onLightChanged: tell("light")
    onKeysChanged: tell("keys")
    Timer { id: quiet; interval: 1500; onTriggered: root.loud = "" }
    Timer { interval: 3000; running: true; onTriggered: root.settled = true }   // the first values are no change

    visible: opacity > 0
    opacity: on ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Config.c.motion.on ? 160 : 0 } }
    fill: Theme.panel; radius: Math.min(14, Theme.k.panelRadius)
    width: inside.implicitWidth + 28; height: 46
    x: (bar.wide - width) / 2
    MouseArea {
        anchors.fill: parent; enabled: root.now === "toast"; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        Accessible.role: Accessible.Button; Accessible.name: root.toast?.title ?? ""
        onClicked: b => {
            if (b.button === Qt.LeftButton && Sys.toast.open) Qt.openUrlExternally("file://" + Sys.toast.open)
            if (b.button === Qt.LeftButton) Sys.toast.note?.actions.find(a => a.identifier === "default")?.invoke()
            Sys.dismissToast()
        }
    }
    Loader {
        id: inside
        anchors.horizontalCenter: parent.horizontalCenter; height: parent.height
        sourceComponent: ({ keys: words, level: level, toast: message })[root.face] ?? null
    }

    Component { id: level; Row {
        id: bit
        height: parent?.height ?? 0; spacing: 11
        readonly property real v: root.kind === "light" ? Sys.brightness : root.kind === "mic" ? Sys.micMuted ? 0 : Sys.micVolume : Sys.muted ? 0 : Sys.volume
        readonly property color ink: Theme.tone(root.kind === "light" ? "brightness" : root.kind || "volume")
        Icon { name: root.kind === "light" ? "light_mode" : root.kind === "mic" ? Sys.micMuted ? "mic_off" : "mic" : Sys.volumeIcon; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
        Rectangle {
            width: 160; height: 4; radius: 2; color: Theme.track; anchors.verticalCenter: parent.verticalCenter
            Rectangle { width: Math.min(parent.width, Math.max(bit.v ? 4 : 0, parent.width * bit.v)); height: 4; radius: 2; color: bit.ink; Behavior on width { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } } }
        }
        Txt { text: L.percent(bit.v); like: "100%"; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
    } }
    Component { id: words; Row {
        height: parent?.height ?? 0; spacing: 10
        Icon { name: "keyboard"; anchors.verticalCenter: parent.verticalCenter }
        Txt { text: Wm.layouts[Wm.layout] ?? Wm.keys; anchors.verticalCenter: parent.verticalCenter }
    } }
    Component { id: message; Row {
        height: parent?.height ?? 0; spacing: 11
        Rectangle { visible: !!root.toast?.colour; width: 24; height: 24; radius: 8; color: root.toast?.colour ?? "transparent"; border { width: 1; color: Theme.track } anchors.verticalCenter: parent.verticalCenter }
        Icon { visible: !root.toast?.image && !root.toast?.colour; name: root.toast?.icon ?? "info"; size: 20; anchors.verticalCenter: parent.verticalCenter }
        ClippingRectangle { visible: !!root.toast?.image; width: 30; height: 30; radius: 8; color: "transparent"; anchors.verticalCenter: parent.verticalCenter; Image { anchors.fill: parent; source: root.toast?.image ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(64, 64) } }
        Column {
            anchors.verticalCenter: parent.verticalCenter; spacing: -1
            Txt { text: root.toast?.title ?? ""; width: Math.min(implicitWidth, 340) }
            Txt { visible: !!text; text: root.toast?.body ?? ""; soft: true; size: 11.5; width: Math.min(implicitWidth, 340) }
        }
    } }
}
