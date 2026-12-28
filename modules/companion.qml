// The companion's place on the bar.
import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    readonly property var gist: Agents.gist
    readonly property string words: Companion.thinking ? Companion.step || "Thinking" : gist ? gist.title + (gist.more ? ", and " + gist.more + " more" : "") : ""
    readonly property bool sheep: o.mark === "sheep"
    reach: sheep ? face.over : 0; rides: sheep && !(o.words && words) ? face.width : 0
    panel: "companion"; tip: o.words && words ? "" : words || Companion.name
    onClicked: b => { if (b === Qt.MiddleButton) Companion.look(bar) }
    /// A file, a link or words that were dropped on it: the card opens with them.
    function give(drop) {
        const urls = drop.urls.map(String), file = Shelf.path(urls.find(u => u.startsWith("file:")) ?? "")
        bar.show("companion", parent.parent.parent, file ? "file:" + file : "words:" + (urls.join(" ") || drop.text))
        drop.accept(Qt.CopyAction)
    }
    Mark { visible: !root.sheep; size: Math.round(Math.min(26, root.bar.b.height * 0.46)); ink: root.ink; anchors.verticalCenter: parent.verticalCenter }
    Reveal { open: root.o.words && !!root.words; Txt { text: root.words; width: 200; anchors.verticalCenter: parent.verticalCenter } }
    // Without words it sits on its neighbour, with them on its own words, so there is never an empty place under it.
    // It hides with the bar, and keeps low while a panel is open: that is where it would look out.
    Sheep {
        id: face
        parent: root
        visible: root.sheep
        peek: true; flip: !root.bar.bottom; gone: root.bar.away; low: root.bar.open; stretch: root.hovered
        size: Math.round(Math.max(30, Math.min(46, root.bar.b.height * 0.95)))
        x: root.rides ? (root.width - width) / 2 : root.width - width; y: flip ? root.height : -height
        tone: root.gist?.tone ?? ""; busy: Agents.working > 0; thinking: Companion.thinking
    }
}
