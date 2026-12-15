import QtQuick
import Quickshell
import Quickshell.Wayland

// A card on the desktop (under the windows): a sticker title you drag to move it, × takes it off. Where it sits is
// saved in Prefs.desk[key] = { screen, x, y }; the fitness card's pin button puts it there (DropFit).
PanelWindow {
    id: dw
    required property string key
    property string title
    property color accent: Theme.sun
    property real sc: 1                            // design px → screen px (shell.qml)
    default property alias body: holder.data
    readonly property var spot: Prefs.desk[key] || ({})
    readonly property real cardW: 330
    // first time: top left, side by side (the sticker clock and the toasts are on the right)
    property real px: spot.x !== undefined ? spot.x : (40 + (key === "gym" ? cardW + 30 : 0)) * sc
    property real py: spot.y !== undefined ? spot.y : 80 * sc
    anchors { top: true; left: true }
    margins { left: Math.round(px); top: Math.round(py) }
    implicitWidth: Math.ceil((cardW + 12) * sc); implicitHeight: Math.ceil((card.height + 16) * sc)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "island-desk-" + key
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand           // the food search / log boxes take typing
    color: "transparent"
    CornerGuard {}

    function put() { const o = Object.assign({}, Prefs.desk); o[key] = { screen: screen.name, x: Math.round(px), y: Math.round(py) }; Prefs.set("desk", o) }

    UiCandy {
        id: card
        x: 4 * dw.sc; y: 6 * dw.sc; scale: dw.sc; transformOrigin: Item.TopLeft; width: dw.cardW; height: holder.childrenRect.height + 58; radius: 20; bw: 3; drop: 5; hi: 0; fill: Theme.paper
        // title sticker = the handle: drag moves the whole card (the surface follows, so the press point stays under the mouse)
        UiCandy {
            x: 12; y: -4; width: tt.implicitWidth + 26; height: 34; radius: 12; bw: 2.5; drop: 2; hi: 0; fill: dw.accent; rotation: Theme.tilt(dw.key.length)
            UiText { id: tt; anchors.centerIn: parent; text: dw.title; px: 15; w: 700; color: Theme.textDeep }
            MouseArea {
                anchors.fill: parent; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                property point at
                onPressed: m => at = Qt.point(m.x, m.y)
                onPositionChanged: m => {                  // m is in the sticker's own px: × sc = screen px
                    dw.px = Math.max(0, Math.min(dw.screen.width - dw.implicitWidth, dw.px + (m.x - at.x) * dw.sc))
                    dw.py = Math.max(0, Math.min(dw.screen.height - 60, dw.py + (m.y - at.y) * dw.sc)) }
                onReleased: dw.put()
            }
        }
        UiCandy {
            anchors.right: parent.right; anchors.rightMargin: 12; y: 8; width: 28; height: 28; radius: 10; bw: 2; drop: 2; hi: 0; fill: Theme.pinkSoft; pressable: true
            onClicked: { const o = Object.assign({}, Prefs.desk); delete o[dw.key]; Prefs.set("desk", o) }
            Glyph { anchors.centerIn: parent; name: "close"; size: 12; stroke: 2.6 }
        }
        Item { id: holder; x: 14; y: 44; width: parent.width - 28; height: childrenRect.height }
    }
}
