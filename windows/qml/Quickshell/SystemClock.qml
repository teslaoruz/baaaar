import QtQml
QtObject {
    id: root
    enum Precision { Hours, Minutes, Seconds }
    property int precision: SystemClock.Seconds
    property date date: new Date()
    readonly property int hours: date.getHours()
    readonly property int minutes: date.getMinutes()
    readonly property int seconds: date.getSeconds()
    readonly property int step: precision === SystemClock.Seconds ? 1000 : precision === SystemClock.Minutes ? 60000 : 3600000
    onStepChanged: tick()
    function tick() { date = new Date(); beat.interval = step - Date.now() % step + 5; beat.restart() }
    readonly property Timer beat: Timer { onTriggered: root.tick() }
    Component.onCompleted: tick()
}
