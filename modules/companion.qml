// The companion's place on the bar.
import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    readonly property var gist: Agents.gist
    readonly property string words: Companion.thinking ? Companion.step || "Thinking" : gist ? gist.title + (gist.more ? ", and " + gist.more + " more" : "") : ""
    readonly property bool sheep: o.mark === "sheep"
    reach: sheep ? face.over : 0; pad: sheep ? 8 : bar.b.padding
    panel: "companion"; tip: o.words && words ? "" : words || Companion.name
    onClicked: b => { if (b === Qt.MiddleButton) Companion.look(bar) }
    /// A file, a link or words that were dropped on it: the card opens with them.
    function give(drop) {
        const urls = drop.urls.map(String), file = Shelf.path(urls.find(u => u.startsWith("file:")) ?? "")
        bar.show("companion", parent.parent.parent, file ? "file:" + file : "words:" + (urls.join(" ") || drop.text))
        drop.accept(Qt.CopyAction)
    }
    // It hides with the bar, and keeps low while a panel is open: that is where it would look out.
    Item {
        visible: root.sheep; width: face.width; height: parent.height
        Sheep {
            id: face
            peek: true; flip: !root.bar.bottom; gone: root.bar.away; low: root.bar.open
            size: Math.round(Math.max(30, Math.min(46, root.bar.b.height * 0.95)))
            y: flip ? parent.height : -height
            tone: root.gist?.tone ?? ""; busy: Agents.working > 0; thinking: Companion.thinking
        }
    }
    Mark { visible: !root.sheep; size: Math.round(Math.min(26, root.bar.b.height * 0.46)); ink: root.ink; anchors.verticalCenter: parent.verticalCenter }
    Reveal { open: root.o.words && !!root.words; Txt { text: root.words; width: 200; anchors.verticalCenter: parent.verticalCenter } }
}
