import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower
import qs.core
import qs.ui
import "../core/logic.js" as L

Panel {
    id: root
    wide: 412
    property string page: bar.arg     // wifi, bluetooth, sound or battery; empty is the first one
    property var asked: null          // the network whose password is wanted
    property string note: ""
    readonly property bool scanning: page === "wifi"
    onScanningChanged: { if (Sys.wifi) Sys.wifi.scannerEnabled = scanning; if (scanning) Tools.findVpns() }
    onPageChanged: { note = ""; asked = null; if (Sys.bluetooth?.enabled) Sys.bluetooth.discovering = page === "bluetooth" }
    Component.onDestruction: { if (scanning && Sys.wifi) Sys.wifi.scannerEnabled = false; if (page === "bluetooth" && Sys.bluetooth) Sys.bluetooth.discovering = false }

    component Tile: Card {
        id: tile
        property string icon
        property string title
        property string sub
        property bool on: false
        property bool more: false
        property color ink: Theme.accent
        signal clicked()
        signal opened()
        width: (root.inner - 10) / 2; height: 60
        color: Theme.card
        Tap { label: tile.title + ", " + tile.sub; activeFocusOnTab: true; Keys.onReturnPressed: clicked(null); onClicked: tile.more ? tile.opened() : tile.clicked() }
        Rectangle {
            x: 11; width: 36; height: 36; radius: 9; anchors.verticalCenter: parent.verticalCenter
            color: tile.on ? tile.ink : Theme.track
            Icon { anchors.centerIn: parent; name: tile.icon; size: 19; fill: tile.on ? 1 : 0; color: tile.on ? Theme.on(tile.ink) : Theme.text }
            Tap { label: tile.title; onClicked: tile.clicked() }
        }
        Column {
            x: 57; anchors.verticalCenter: parent.verticalCenter; spacing: 1
            Txt { text: tile.title; width: Math.min(implicitWidth, tile.width - 92) }
            Txt { text: tile.sub; soft: true; size: 12; width: Math.min(implicitWidth, tile.width - 92) }
        }
        Icon { visible: tile.more; name: "chevron_right"; size: 17; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } color: Theme.dim }
    }
    component Line: Item {
        id: one
        property string icon
        property string title
        property string sub
        property bool on: false
        signal clicked()
        width: root.inner; height: 46
        Rectangle { anchors.fill: parent; radius: 12; color: one.on ? Qt.alpha(Theme.accent, 0.22) : "transparent"; Tap { label: one.title; activeFocusOnTab: true; Keys.onReturnPressed: clicked(null); onClicked: one.clicked() } }
        Icon { x: 12; name: one.icon; size: 19; color: one.on ? Theme.accent : Theme.dim; anchors.verticalCenter: parent.verticalCenter }
        Txt { x: 42; height: parent.height; width: parent.width - x - end.width - 20; text: one.title }
        Txt { id: end; anchors { right: parent.right; rightMargin: 12 } height: parent.height; text: one.sub; soft: true; size: 12 }
    }

    // ── First page ──
    Column {
        visible: !root.page
        width: root.inner; spacing: 10
        Grid {
            columns: 2; spacing: 10
            Tile { ink: Theme.tone("network"); icon: Sys.netIcon; title: Sys.wired ? "Wired" : "Wi-Fi"; sub: Networking.wifiEnabled || Sys.wired ? Sys.netName || "Not connected" : "Off"; on: !!Sys.netName; more: !!Sys.wifi; onClicked: Networking.wifiEnabled = !Networking.wifiEnabled; onOpened: root.page = "wifi" }
            Tile { ink: Theme.tone("bluetooth"); visible: !!Sys.bluetooth; icon: Sys.bluetooth?.enabled ? "bluetooth" : "bluetooth_disabled"; title: "Bluetooth"; sub: !Sys.bluetooth?.enabled ? "Off" : Sys.headset?.name ?? "On"; on: Sys.bluetooth?.enabled ?? false; more: true; onClicked: Sys.bluetooth.enabled = !Sys.bluetooth.enabled; onOpened: root.page = "bluetooth" }
            Tile { ink: Theme.tone("volume"); icon: Sys.volumeIcon; title: "Sound"; sub: Sys.sink?.description || "No output"; on: !Sys.muted; more: true; onClicked: Sys.mute(); onOpened: root.page = "sound" }
            Tile { ink: Theme.tone("battery"); icon: Acts.all.profile.icon; title: Sys.battery ? "Battery" : "Power"; sub: (Sys.battery ? L.percent(Sys.battery.percentage) + "  ·  " : "") + Acts.all.profile.title; on: Acts.all.profile.on; more: !!Sys.battery; onClicked: Acts.next(); onOpened: root.page = "battery" }
        }
        Slide { visible: !!Sys.light; width: root.inner; thick: true; ink: Theme.tone("brightness"); icon: "light_mode"; label: "Brightness"; words: L.percent(Sys.brightness); value: Sys.brightness; onMoved: v => Sys.setBrightness(v) }
        Slide { width: root.inner; thick: true; ink: Theme.tone("volume"); icon: Sys.volumeIcon; label: "Volume"; words: L.percent(Sys.muted ? 0 : Sys.volume); value: Sys.muted ? 0 : Sys.volume; onMoved: v => Sys.setVolume(v); onIconClicked: Sys.mute() }
        Grid {
            id: tiles
            readonly property var names: Config.c.quick.tiles.filter(n => Acts.all[n] && Acts.all[n].can !== false)
            columns: names.length % 4 && names.length % 3 === 0 ? 3 : 4; spacing: 8       // full rows where that is possible
            Repeater {
                model: tiles.names
                Big { required property string modelData; readonly property var act: Acts.all[modelData]; width: (root.inner - 8 * (tiles.columns - 1)) / tiles.columns; icon: act.icon; title: act.title; on: act.on ?? false; onClicked: Acts.go(modelData, root.bar) }
            }
        }
        Item {
            width: root.inner; height: 34
            Row {
                spacing: 9; height: 34
                Face { width: 28; height: 28; anchors.verticalCenter: parent.verticalCenter }
                Txt { text: Sys.fullName || Sys.user; width: Math.min(implicitWidth, 110); anchors.verticalCenter: parent.verticalCenter }
            }
            Row {
                anchors.right: parent.right; spacing: 2
                Btn { icon: "settings"; label: "Settings"; onClicked: root.bar.show("settings", root.bar.origin) }
                PowerRow { bar: root.bar }
            }
        }
    }

    // ── The others ──
    Head {
        visible: !!root.page
        back: true
        title: ({ wifi: "Wi-Fi", bluetooth: "Bluetooth", sound: "Sound", battery: "Battery" })[root.page] ?? ""
        onBacked: root.page = ""
        Toggle { visible: root.page === "wifi"; label: "Wi-Fi"; on: Networking.wifiEnabled; onClicked: Networking.wifiEnabled = !Networking.wifiEnabled; anchors.verticalCenter: parent.verticalCenter }
        Toggle { visible: root.page === "bluetooth"; label: "Bluetooth"; on: Sys.bluetooth?.enabled ?? false; onClicked: Sys.bluetooth.enabled = !Sys.bluetooth.enabled; anchors.verticalCenter: parent.verticalCenter }
    }
    Txt { visible: !!root.note; text: root.note; color: Theme.warn }
    ListView {
        visible: root.page === "wifi"
        width: root.inner; height: Math.min(contentHeight, 330); clip: true; spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: root.page === "wifi" ? [...(Sys.wifi?.networks.values ?? [])].filter(n => n.name).sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength) : []
        delegate: Column {
            id: net
            required property var modelData
            readonly property bool locked: modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe
            Line {
                icon: Sys.bars(net.modelData.signalStrength); title: net.modelData.name; on: net.modelData.connected
                sub: net.modelData.stateChanging ? "Connecting…" : net.modelData.connected ? "Connected" : net.modelData.known ? "Known" : net.locked ? "Locked" : "Open"
                onClicked: {
                    root.note = ""
                    if (net.modelData.connected) net.modelData.disconnect()
                    else if (net.modelData.known || !net.locked) net.modelData.connect()
                    else root.asked = root.asked === net.modelData ? null : net.modelData
                }
            }
            Field {
                visible: root.asked === net.modelData
                width: root.inner; icon: "key"; hint: "Password"; input.echoMode: TextInput.Password
                onVisibleChanged: if (visible) input.forceActiveFocus()
                onAccepted: t => { net.modelData.connectWithPsk(t); text = ""; root.asked = null }
            }
            Connections { target: net.modelData; function onConnectionFailed() { root.note = "Could not connect to " + net.modelData.name + ". Is the password right?"; if (net.locked) root.asked = net.modelData } }
        }
    }
    ListView {
        visible: root.page === "bluetooth"
        width: root.inner; height: Math.max(60, Math.min(contentHeight, 330)); clip: true; spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: root.page === "bluetooth" ? [...Bluetooth.devices.values].filter(d => d.name).sort((a, b) => b.connected - a.connected || b.paired - a.paired || a.name.localeCompare(b.name)) : []
        delegate: Line {
            required property var modelData
            icon: /head|audio/.test(modelData.icon) ? "headphones" : /phone/.test(modelData.icon) ? "smartphone" : /mouse/.test(modelData.icon) ? "mouse" : /keyboard/.test(modelData.icon) ? "keyboard" : "bluetooth"
            title: modelData.name; on: modelData.connected
            sub: modelData.pairing ? "Pairing…" : modelData.connected ? modelData.batteryAvailable ? L.percent(modelData.battery) : "Connected" : modelData.paired ? "Known" : "New"
            onClicked: modelData.connected ? modelData.disconnect() : modelData.paired ? modelData.connect() : modelData.pair()
        }
        Txt { visible: !parent.count; anchors.centerIn: parent; soft: true; text: Sys.bluetooth?.enabled ? "Looking for devices…" : "Bluetooth is off" }
    }
    Column {
        visible: root.page === "wifi" && Tools.vpns.length > 0
        width: root.inner; spacing: 2
        Txt { height: 30; text: "Private networks"; soft: true }
        Repeater { model: Tools.vpns; Line { required property var modelData; icon: "vpn_key"; title: modelData.name; on: modelData.on; sub: modelData.on ? "Connected" : ""; onClicked: Tools.flipVpn(modelData) } }
    }
    component Mixer: Item {
        id: mix
        property string title
        property string icon
        property var audio
        property color ink: Theme.tone("volume")
        width: root.inner; height: 58
        Btn { x: -4; y: 13; icon: mix.audio?.muted ? "volume_off" : mix.icon; label: "Sound of " + mix.title; ink: mix.audio?.muted ? Theme.faint : mix.ink; onClicked: if (mix.audio) mix.audio.muted = !mix.audio.muted }
        Txt { x: 38; y: 8; text: mix.title; width: parent.width - 100 }
        Txt { y: 8; anchors.right: parent.right; soft: true; size: 12; text: L.percent(mix.audio?.volume) }
        Slide { x: 38; y: 30; width: parent.width - 38; ink: mix.ink; label: "Volume of " + mix.title; value: mix.audio?.volume ?? 0; onMoved: v => { if (mix.audio) mix.audio.volume = v } }
    }
    Flickable {
        visible: root.page === "sound"
        width: root.inner; height: Math.min(sounds.height, 460); contentHeight: sounds.height; clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: sounds
            width: root.inner; spacing: 2
            Mixer { title: "Volume"; icon: Sys.volumeIcon; audio: Sys.sink?.audio }
            Repeater { model: root.page === "sound" ? Sys.sinks : []; Line { required property var modelData; icon: "speaker"; title: modelData.description || modelData.name; on: modelData === Sys.sink; onClicked: Tools.run("wpctl", "set-default", String(modelData.id)) } }
            Mixer { visible: !!Sys.source; title: "Microphone"; icon: "mic"; audio: Sys.source?.audio }
            Repeater { model: root.page === "sound" ? Sys.sources : []; Line { required property var modelData; icon: "mic"; title: modelData.description || modelData.name; on: modelData === Sys.source; onClicked: Tools.run("wpctl", "set-default", String(modelData.id)) } }
            Txt { visible: Sys.streams.length > 0; height: 34; text: "Playing now"; soft: true }
            Repeater { model: root.page === "sound" ? Sys.streams : []; Mixer { required property var modelData; icon: "graphic_eq"; title: modelData.properties["application.name"] || modelData.description || modelData.name; audio: modelData.audio } }
        }
    }
    Column {
        id: cell
        visible: root.page === "battery"
        readonly property var b: Sys.battery
        readonly property var real: UPower.devices.values.find(d => d.isLaptopBattery) ?? b
        width: root.inner; spacing: 12
        Row {
            spacing: 20
            Ring {
                implicitWidth: 104; implicitHeight: 104; thick: 6; sweep: 0.78; value: cell.b?.percentage ?? 0; ink: (cell.b?.percentage ?? 1) * 100 < Config.c.mod.battery.low && !Sys.plugged ? Theme.bad : Sys.plugged ? Theme.good : Theme.tone("battery")
                Txt { anchors.centerIn: parent; text: L.percent(cell.b?.percentage); size: 25 }
                Icon { visible: Sys.plugged; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } name: "bolt"; fill: 1; size: 20; color: Theme.good }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter; spacing: 6
                Repeater {
                    model: !cell.b ? [] : [
                        [Sys.plugged ? "Full in" : "Left", L.span(Sys.plugged ? cell.b.timeToFull : cell.b.timeToEmpty), (Sys.plugged ? cell.b.timeToFull : cell.b.timeToEmpty) > 0],
                        [Sys.plugged ? "Charging with" : "Using", Math.abs(cell.b.changeRate).toFixed(1) + " W", Math.abs(cell.b.changeRate) > 0.05],
                        ["Holds", cell.b.energyCapacity.toFixed(0) + " Wh", cell.b.energyCapacity > 0],
                        ["Health", L.percent(cell.real.healthPercentage / 100), cell.real.healthSupported]
                    ].filter(r => r[2])
                    Row { required property var modelData; Txt { width: 104; text: modelData[0]; soft: true } Txt { text: modelData[1] } }
                }
            }
        }
        Row {
            spacing: 8
            Repeater {
                model: [["eco", "Saving", PowerProfile.PowerSaver], ["speed", "Balanced", PowerProfile.Balanced]].concat(PowerProfiles.hasPerformanceProfile ? [["bolt", "Fast", PowerProfile.Performance]] : [])
                Big { required property var modelData; width: (root.inner - 16) / 3; icon: modelData[0]; title: modelData[1]; on: PowerProfiles.profile === modelData[2]; onClicked: PowerProfiles.profile = modelData[2] }
            }
        }
    }
}
