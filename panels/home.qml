import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs.core
import qs.ui
import "../core/logic.js" as L

Panel {
    id: root
    wide: 456
    property string tab: (bar.arg === "notes" && Sys.serving) || (bar.arg === "time" && Config.c.services.time) ? bar.arg : "todo"
    property bool month: false
    property date day: Sys.minute
    readonly property var todos: Config.state.todos ?? []
    readonly property var p: Sys.player
    Component.onCompleted: Sys.home = true
    Component.onDestruction: Sys.home = false

    Hero {
        id: hero
        height: kind === "plain" ? 100 : 138
        readonly property var now: Sys.weather?.current ?? null
        Row {
            y: 4; spacing: 7
            visible: !!hero.now
            Icon { name: hero.now ? L.sky(hero.now.weather_code, hero.now.is_day)[0] : ""; size: 20; color: hero.ink; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: Math.round(hero.now?.temperature_2m ?? 0) + "°"; size: 15; color: hero.ink; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: (hero.now ? L.sky(hero.now.weather_code, hero.now.is_day)[1] : "") + ", " + (Config.state.town?.name ?? Sys.town); size: 12.5; font.weight: 500; color: hero.dim; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 220) }
            TapHandler { onTapped: root.bar.show("weather", root.bar.origin) }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
        Row {
            anchors { right: parent.right; rightMargin: -4 } spacing: 0
            Btn { icon: "settings"; label: "Settings"; ink: hero.ink; onClicked: root.bar.show("settings", root.bar.origin) }
            Btn { icon: "power_settings_new"; label: "Power"; ink: hero.ink; onClicked: root.bar.show("session", root.bar.origin) }
        }
        Column {
            anchors { bottom: parent.bottom; bottomMargin: hero.kind === "plain" ? 4 : 10 } spacing: 1
            Txt { text: L.greeting(Sys.minute.getHours(), Sys.name); size: 20; color: hero.ink; width: Math.min(implicitWidth, 270) }
            Txt { text: Qt.formatDate(Sys.minute, "dddd, d MMMM"); size: 13.5; font.weight: 500; color: hero.dim }
        }
        Roll { anchors { right: parent.right; bottom: parent.bottom; bottomMargin: hero.kind === "plain" ? -2 : 2 } text: Qt.formatDateTime(Sys.minute, "HH:mm"); size: 46; color: hero.ink; on: Config.c.mod.clock.roll }
    }

    // ── Music ──
    ClippingRectangle {
        visible: !!root.p
        width: root.inner; height: 128; radius: Math.min(12, Theme.k.panelRadius * 0.7); color: Theme.card
        Image { id: art; anchors.fill: parent; visible: false; source: root.p?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(128, 128); asynchronous: true }
        MultiEffect { anchors.fill: parent; source: art; visible: art.status === Image.Ready; blurEnabled: true; blur: 1; blurMax: 64; saturation: -0.35; autoPaddingEnabled: false }
        Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.back, art.status === Image.Ready ? 0.78 : 0) }
        RectangularShadow { x: 16; y: 16; width: 96; height: 96; radius: 9; blur: 22; offset.y: 6; color: "#70000000" }
        Cover { x: 16; y: 16; width: 96; height: 96; radius: 9 }
        Item {
            id: about
            readonly property bool timed: (root.p?.lengthSupported && root.p?.positionSupported && root.p?.length > 0) ?? false
            x: 128; y: 14; width: parent.width - x - 16; height: 100
            Txt { text: Sys.title; size: 15.5; width: parent.width - (beat.visible ? 44 : 0) }
            Wave { id: beat; visible: Sys.playing && Sys.wave.length > 0; anchors.right: parent.right; y: 1; bars: 6; height: 18; ink: Sys.tint }
            Txt { y: 21; visible: !Sys.line; text: Sys.artist; soft: true; size: 12.5; width: parent.width }
            Sung { y: 21; visible: !!Sys.line; most: parent.width; size: 12.5; ink: Sys.tint }
            Txt { id: past; visible: about.timed; y: 43; height: 16; text: L.countdown(root.p?.position ?? 0); like: "0:00"; soft: true; size: 11.5 }
            Slide { visible: about.timed; anchors { left: past.right; right: rest.left; margins: 10 } y: 43; height: 16; ink: Sys.tint; label: "Position"; to: root.p?.length ?? 1; value: root.p?.position ?? 0; onMoved: v => { if (root.p.canSeek) root.p.position = v } }
            Txt { id: rest; visible: about.timed; y: 43; height: 16; anchors.right: parent.right; text: L.countdown(root.p?.length ?? 0); soft: true; size: 11.5 }
            Row {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                spacing: 6
                Btn { icon: "shuffle"; iconSize: 17; label: "Shuffle"; visible: root.p?.shuffleSupported ?? false; ink: root.p?.shuffle ? Sys.tint : Theme.dim; onClicked: root.p.shuffle = !root.p.shuffle; anchors.verticalCenter: parent.verticalCenter }
                Btn { icon: "skip_previous"; iconSize: 23; label: "Previous"; opacity: root.p?.canGoPrevious ? 1 : 0.35; onClicked: root.p.previous(); anchors.verticalCenter: parent.verticalCenter }
                Btn { icon: Sys.playing ? "pause" : "play_arrow"; iconSize: 22; label: "Play or pause"; implicitWidth: 40; implicitHeight: 40; radius: 20; flat: false; color: Theme.text; ink: Theme.back; onClicked: root.p.togglePlaying(); anchors.verticalCenter: parent.verticalCenter }
                Btn { icon: "skip_next"; iconSize: 23; label: "Next"; opacity: root.p?.canGoNext ? 1 : 0.35; onClicked: root.p.next(); anchors.verticalCenter: parent.verticalCenter }
                Btn { icon: root.p?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"; iconSize: 17; label: "Repeat"; visible: root.p?.loopSupported ?? false; ink: root.p?.loopState !== MprisLoopState.None ? Sys.tint : Theme.dim; onClicked: root.p.loopState = root.p.loopState === MprisLoopState.None ? MprisLoopState.Playlist : root.p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }

    // ── Timer ──
    Card {
        width: root.inner; height: 54
        Row {
            visible: !!Sys.timer
            anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
            spacing: 12
            Ring { value: Sys.left / (Sys.timer?.total ?? 1); thick: 3.5; implicitWidth: 32; implicitHeight: 32; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: L.countdown(Math.ceil(Sys.left)); size: 22; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: Sys.timer?.focus ? "Focus" : Sys.timer?.rest ? "Break" : ""; soft: true; anchors.verticalCenter: parent.verticalCenter }
        }
        Field {
            visible: !Sys.timer
            anchors { left: parent.left; leftMargin: 2; verticalCenter: parent.verticalCenter }
            width: 158; color: "transparent"; icon: "timer"; hint: "Timer: 1h 30"
            onAccepted: t => { const s = L.duration(t); if (s) { Sys.startTimer(s); text = "" } }
        }
        Row {
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 6
            Btn { visible: !!Sys.timer; icon: Sys.timer?.left !== undefined ? "play_arrow" : "pause"; label: "Pause or go on"; onClicked: Sys.pauseTimer() }
            Btn { visible: !!Sys.timer; icon: "close"; label: "End"; onClicked: Sys.timer = null }
            Repeater { model: Sys.timer ? [] : [5, 15]; Btn { required property int modelData; text: modelData + " min"; onClicked: Sys.startTimer(modelData * 60) } }
            Btn { visible: !Sys.timer; on: true; icon: "adjust"; text: "Focus 25" + (Sys.focused ? "  ·  " + Sys.focused : ""); onClicked: Sys.startTimer(1500, true) }
        }
    }

    // ── To do, notifications, screen time ──
    Tabs {
        readonly property int waiting: root.todos.filter(t => !t.done).length
        tabs: [["todo", "To do", waiting]].concat(Sys.serving ? [["notes", "Notifications", Sys.notes.length]] : [], Config.c.services.time ? [["time", "Screen time"]] : [])
        at: root.tab; onChosen: k => root.tab = k
    }
    Column {
        visible: root.tab === "todo"
        width: root.inner; spacing: 4
        ListView {
            width: parent.width; height: Math.min(contentHeight, 144); clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.todos
            delegate: Item {
                id: todo
                required property var modelData
                required property int index
                width: root.inner; height: 36
                Tap { radius: 11; label: todo.modelData.text; activeFocusOnTab: true; Keys.onReturnPressed: clicked(null); onClicked: Config.keep("todos", root.todos.map((t, i) => i === todo.index ? { text: t.text, done: !t.done } : t)) }
                Icon { x: 11; size: 20; name: todo.modelData.done ? "check_circle" : "radio_button_unchecked"; fill: todo.modelData.done ? 1 : 0; color: todo.modelData.done ? Theme.tone("todo") : Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                Txt { x: 42; height: parent.height; width: parent.width - 82; text: todo.modelData.text; font.strikeout: todo.modelData.done; font.weight: 500; color: todo.modelData.done ? Theme.faint : Theme.text }
                Btn { anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter } icon: "close"; iconSize: 15; label: "Remove"; onClicked: Config.keep("todos", root.todos.filter((_, i) => i !== todo.index)) }
            }
        }
        Field { width: parent.width; icon: "add"; hint: "Add a to-do"; onAccepted: t => { if (t.trim()) { Config.keep("todos", root.todos.concat({ text: t.trim(), done: false })); text = "" } } }
    }
    Column {
        visible: root.tab === "notes" && Sys.serving
        width: root.inner; spacing: 6
        ListView {
            width: root.inner; height: Sys.notes.length ? Math.min(contentHeight, 250) : 92; clip: true; spacing: 6
            boundsBehavior: Flickable.StopAtBounds
            model: [...Sys.notes].reverse()
            delegate: Card {
                id: note
                required property var modelData
                readonly property var acts: modelData.actions.filter(a => a.identifier !== "default" && a.text)
                readonly property string pic: modelData.image || (modelData.appIcon.startsWith("/") ? "file://" + modelData.appIcon : "")
                width: root.inner; height: acts.length ? 96 : 60
                Tap { label: note.modelData.summary; onClicked: { note.modelData.actions.find(a => a.identifier === "default")?.invoke(); note.modelData.dismiss() } }
                ClippingRectangle { visible: !!note.pic; x: 12; y: 12; width: 36; height: 36; radius: 10; color: "transparent"; Image { anchors.fill: parent; source: note.pic; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(96, 96); asynchronous: true } }
                AppIcon { visible: !note.pic; x: 12; y: 12; size: 36; icon: note.modelData.appIcon || note.modelData.desktopEntry; name: note.modelData.appName }
                Txt { x: 60; y: 11; width: parent.width - 104; text: note.modelData.summary || note.modelData.appName }
                Txt { x: 60; y: 31; width: parent.width - 104; soft: true; size: 12.5; text: note.modelData.body.replace(/<[^>]*>/g, "").replace(/\s+/g, " ") || note.modelData.appName }
                Btn { anchors { right: parent.right; rightMargin: 8 } y: 14; icon: "close"; iconSize: 15; label: "Dismiss"; onClicked: note.modelData.dismiss() }
                Row { x: 60; y: 57; spacing: 6; Repeater { model: note.acts.slice(0, 3); Btn { required property var modelData; implicitHeight: 28; text: modelData.text; onClicked: { modelData.invoke(); root.bar.close() } } } }
            }
            Column {
                visible: !Sys.notes.length; anchors.centerIn: parent; spacing: 6
                Icon { name: Sys.quiet ? "notifications_off" : "notifications"; size: 26; color: Theme.faint; anchors.horizontalCenter: parent.horizontalCenter }
                Txt { text: Sys.quiet ? "Quiet: they gather here without a sound" : "Nothing new"; soft: true }
            }
        }
        Row {
            anchors.right: parent.right; spacing: 6
            Btn { icon: Sys.quiet ? "notifications_off" : "notifications"; text: "Quiet"; on: Sys.quiet; onClicked: Sys.quiet = !Sys.quiet }
            Btn { visible: Sys.notes.length > 0; icon: "clear_all"; text: "Clear all"; onClicked: [...Sys.notes].forEach(n => n.dismiss()) }
        }
    }
    Card {
        id: time
        visible: root.tab === "time"
        readonly property var today: Tools.times[Tools.today] ?? {}
        readonly property var apps: Object.keys(today).sort((a, b) => today[b] - today[a]).slice(0, 4)
        readonly property real sum: Object.values(today).reduce((a, b) => a + b, 0)
        readonly property var week: Array.from({ length: 7 }, (_, i) => { const d = new Date(Sys.minute); d.setDate(d.getDate() - 6 + i); return { d, s: Object.values(Tools.times[Qt.formatDate(d, "yyyy-MM-dd")] ?? {}).reduce((a, b) => a + b, 0) } })
        readonly property real most: Math.max(3600, ...week.map(w => w.s))
        width: root.inner; height: 78 + Math.max(1, apps.length) * 34
        Txt { x: 16; y: 12; text: L.span(time.sum); size: 22 }
        Txt { x: 16; y: 40; text: "today"; soft: true; size: 12.5 }
        Row {
            anchors { right: parent.right; rightMargin: 16 } y: 12; height: 48; spacing: 7
            Repeater {
                model: time.week
                Item {
                    required property var modelData
                    required property int index
                    width: 18; height: 48
                    Rectangle { width: 18; radius: 5; height: Math.max(3, 32 * modelData.s / time.most); y: 32 - height; color: index === 6 ? Theme.accent : Theme.track }
                    Txt { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } text: Qt.formatDate(modelData.d, "ddd")[0]; soft: true; size: 11 }
                }
            }
        }
        Txt { visible: !time.apps.length; x: 16; y: 74; text: "Counting starts now"; soft: true }
        Column {
            x: 16; y: 70; width: parent.width - 32
            Repeater {
                model: time.apps
                Item {
                    required property string modelData
                    readonly property var entry: DesktopEntries.heuristicLookup(modelData)
                    width: parent.width; height: 34
                    AppIcon { size: 22; icon: entry?.icon ?? modelData; name: modelData; anchors.verticalCenter: parent.verticalCenter }
                    Txt { x: 34; height: 34; width: 110; text: entry?.name ?? modelData }
                    Rail { x: 154; width: parent.width - x - 72; anchors.verticalCenter: parent.verticalCenter; value: time.today[modelData] / time.today[time.apps[0]] }
                    Txt { anchors.right: parent.right; height: 34; text: L.span(time.today[modelData]); soft: true; size: 12.5 }
                }
            }
        }
    }

    // ── Calendar ──
    Item {
        width: root.inner; height: 32
        Txt { height: 32; text: Qt.formatDate(root.day, "MMMM yyyy"); size: 15 }
        Row {
            anchors { right: parent.right; rightMargin: -6 }
            Btn { visible: root.day.toDateString() !== Sys.minute.toDateString(); icon: "today"; label: "Today"; onClicked: root.day = Sys.minute }
            Btn { icon: "chevron_left"; label: "Before"; onClicked: root.step(-1) }
            Btn { icon: "chevron_right"; label: "After"; onClicked: root.step(1) }
            Btn { icon: root.month ? "unfold_less" : "unfold_more"; label: "Week or month"; onClicked: root.month = !root.month }
        }
    }
    function step(by) { const d = new Date(day); month ? d.setMonth(d.getMonth() + by, 1) : d.setDate(d.getDate() + by * 7); day = d }
    Grid {
        columns: 7; rowSpacing: 2
        Repeater {
            model: L.weeks(root.day, Config.c.services.weekStart, root.month)
            Item {
                id: cell
                required property var modelData
                required property int index
                readonly property bool today: modelData.toDateString() === Sys.minute.toDateString()
                width: root.inner / 7; height: index < 7 ? 54 : 36
                Txt { visible: cell.index < 7; anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(cell.modelData, "ddd"); soft: true; size: 11.5 }
                Rectangle {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                    width: 34; height: 32; radius: 9
                    color: cell.today ? Theme.active : "transparent"
                    Txt { anchors.centerIn: parent; text: cell.modelData.getDate(); color: cell.today ? Theme.on(Theme.active) : root.month && cell.modelData.getMonth() !== root.day.getMonth() ? Theme.faint : Theme.text }
                }
            }
        }
    }
}
