// The companion's place on the bar.
import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    readonly property var gist: Agents.gist
    readonly property string words: Companion.thinking ? Companion.step || "Thinking" : gist ? gist.title + (gist.more ? ", and " + gist.more + " more" : "") : ""
    panel: "companion"; tip: o.words && words ? "" : words || Companion.name
    onClicked: b => { if (b === Qt.MiddleButton) Companion.look(bar) }
    /// A file, a link or words that were dropped on it: the card opens with them.
    function give(drop) {
        const urls = drop.urls.map(String), file = Shelf.path(urls.find(u => u.startsWith("file:")) ?? "")
        bar.show("companion", parent.parent.parent, file ? "file:" + file : "words:" + (urls.join(" ") || drop.text))
        drop.accept(Qt.CopyAction)
    }
    Mark { size: Math.round(root.o.mark === "sheep" ? Math.min(34, root.bar.b.height * 0.66) : Math.min(26, root.bar.b.height * 0.46)); ink: root.ink; anchors.verticalCenter: parent.verticalCenter }
    Reveal { open: root.o.words && !!root.words; Txt { text: root.words; width: 200; anchors.verticalCenter: parent.verticalCenter } }
}
