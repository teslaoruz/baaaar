// The menu of a program in the tray, drawn like everything else; `bar.menu` is it.
import QtQuick
import Quickshell
import qs.core
import qs.ui

Panel {
    id: root
    wide: 300; spacing: 1; pad: 10
    property var path: []                     // menus gone into, the open one last. All stay open: a menu that is let go of loses its entries
    readonly property var now: path[path.length - 1] ?? null
    Component { id: level; QsMenuOpener {} }
    function into(menu, title) { path = path.concat({ opener: level.createObject(root, { menu }), title }) }
    function back() { const gone = now; path = path.slice(0, -1); gone.opener.destroy() }
    function begin() { while (path.length) back(); if (bar.menu) into(bar.menu.menu, "") }
    Component.onCompleted: begin()
    Connections { target: root.bar; function onMenuChanged() { root.begin() } }
    MenuHead { visible: root.path.length === 1; title: root.bar.menu?.title ?? ""; sub: root.bar.menu?.sub ?? ""; Image { width: 36; height: 36; source: root.bar.menu?.icon ?? ""; sourceSize: Qt.size(72, 72) } }
    MenuLine { visible: root.path.length > 1; icon: "arrow_back"; text: root.now?.title ?? ""; onClicked: root.back() }
    MenuGap {}
    Repeater {
        model: root.now?.opener.children ?? null
        Loader {
            id: line
            required property var modelData
            width: root.inner
            sourceComponent: modelData.isSeparator ? gap : entry
            Component { id: gap; MenuGap {} }
            Component { id: entry; MenuLine {
                readonly property var m: line.modelData
                text: m.text.replace(/_(?=\S)/, ""); image: m.icon; can: m.enabled; more: m.hasChildren      // an underscore marks the letter for the keyboard
                mark: m.buttonType === QsMenuButtonType.None ? "" : m.checkState !== Qt.Checked ? "off" : m.buttonType === QsMenuButtonType.RadioButton ? "radio" : "on"
                onClicked: if (m.hasChildren) root.into(m, m.text.replace(/_(?=\S)/, "")); else { m.triggered(); root.bar.close() }
            } }
        }
    }
}
