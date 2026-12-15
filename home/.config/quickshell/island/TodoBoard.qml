import QtQuick
import Quickshell
import Quickshell.Io

// One to-do board (Services.todo): items with a tick box, text (click to change), ✕; under an item its pictures /
// videos as thumbnails and other files as links (click = open, Ctrl+click = show in Dolphin). Below: write a new item,
// Paste a picture or attach Files, a Time, Add. The little clocks = be reminded (WhenBox; SvcPlans does it): an item, or the
// whole board (beside the filters). k = text size (1 in the bar card, bigger in the big window).
// Deleting asks once more: ✕ turns into "Delete?" (right-click on a file: "Remove?") for 3 s.
Item {
    id: b
    property var todo
    property real k: 1
    property real listH: 300
    property bool fill: false                     // big window: the list takes the room left, the writing box stays at the bottom
    property int editing: -1
    property int timing: -1                       // the item getting a time; -2 = the board, -3 = the one being written
    property var newWhen: ({ at: "", every: "" })
    property var pending: []                      // files for the item being written
    property bool canShuffle: false               // the bar card has the card deck
    signal shuffle()
    implicitHeight: col.implicitHeight
    function focusField() { field.forceActiveFocus() }
    function addNow() { todo.add(field.text, pending, newWhen.at, newWhen.every); field.text = ""; pending = []; newWhen = { at: "", every: "" }; if (timing === -3) timing = -1 }
    Connections { target: b.todo; function onPicked(f) { b.pending = b.pending.concat(f) } }
    property string sure: ""                      // what waits for the second click
    property string sureAtPress: ""               // what was waiting when this click started
    Timer { id: sureT; interval: 3000; onTriggered: b.sure = "" }
    function ask(key, act) { if (sureAtPress === key) { sure = ""; act() } else { sure = key; sureT.restart() } }
    // on top of everything, passive: sees every press first, clears the question, lets the click go on to its button
    Item { anchors.fill: parent; z: 100
        // PointHandler only watches (a TapHandler here swallowed every click — checked with qmltestrunner)
        PointHandler { acceptedButtons: Qt.LeftButton | Qt.RightButton
            onActiveChanged: if (active) { b.sureAtPress = b.sure; b.sure = "" } } }

    // video: a frame made once with ffmpegthumbnailer (~/.cache/island/todo-thumbs)
    component VideoThumb: Image {
        id: vt
        property string file
        readonly property string out: Quickshell.env("HOME") + "/.cache/island/todo-thumbs/" + Qt.md5(file) + ".png"
        height: 70 * b.k; width: height * 16 / 9; fillMode: Image.PreserveAspectCrop; asynchronous: true
        Process { running: true; command: ["sh", "-c", '[ -s "$1" ] || { mkdir -p "${1%/*}"; ffmpegthumbnailer -i "$0" -o "$1" -s 320 2>/dev/null; }', vt.file, vt.out]
            onExited: vt.source = "file://" + vt.out }
        Rectangle { anchors.centerIn: parent; width: 26 * b.k; height: width; radius: width / 2; color: Qt.rgba(0, 0, 0, 0.55)
            Glyph { anchors.centerIn: parent; name: "play"; size: 12 * b.k; stroke: 2.4; color: "#FFFFFF" } }
    }

    Column {
        id: col
        width: b.width; spacing: 8 * b.k

        // filter: All · Done · To do, and on the right Shuffle (the card deck picks what to do)
        Row {
            id: filterRow
            visible: b.todo.items.length > 0; spacing: 6 * b.k; width: parent.width
            Repeater {
                model: [["all", "All"], ["done", "Done"], ["todo", "To do"]]
                delegate: UiCandy {
                    id: fc
                    required property var modelData
                    readonly property bool on: b.todo.filter === modelData[0]
                    width: ft.implicitWidth + 20 * b.k; height: 24 * b.k; radius: 9 * b.k; bw: 2; drop: on ? 2 : 0; hi: 0
                    fill: on ? Theme.inkPhone : Theme.paper; pressable: true
                    onClicked: b.todo.filter = modelData[0]
                    UiText { id: ft; anchors.centerIn: parent; text: fc.modelData[1]; fam: "n"; px: 11 * b.k; w: 900; color: fc.on ? "#FFFFFF" : Theme.textDeep }
                }
            }
            UiCandy { width: 30 * b.k; height: 24 * b.k; radius: 9 * b.k; bw: 2; drop: 2; hi: 0; fill: b.timing === -2 || b.todo.when.at ? Theme.gSun : Theme.paper; pressable: true
                onClicked: b.timing = b.timing === -2 ? -1 : -2
                Glyph { anchors.centerIn: parent; name: "alarm"; size: 13 * b.k; stroke: 2.6 } }
            Item { visible: shuf.visible; height: 1; width: Math.max(0, filterRow.width - x - shuf.width - filterRow.spacing) }
            UiCandy {
                id: shuf
                visible: b.canShuffle && b.todo.items.some(x => !x.done && x.text)
                width: sr.implicitWidth + 20 * b.k; height: 24 * b.k; radius: 9 * b.k; bw: 2; drop: 2; hi: 0; fill: Theme.gSun; pressable: true
                onClicked: b.shuffle()
                Row { id: sr; anchors.centerIn: parent; spacing: 5 * b.k
                    Glyph { anchors.verticalCenter: parent.verticalCenter; name: "cards"; size: 12 * b.k; stroke: 2.6; color: Theme.textDeep }
                    UiText { text: "Shuffle"; fam: "n"; px: 11 * b.k; w: 900; color: Theme.textDeep } }
            }
        }
        // the whole board's time
        Column {
            id: boardWhen
            width: parent.width; spacing: 6 * b.k; visible: b.todo.items.length > 0 && (b.todo.when.at !== "" || b.timing === -2)
            WhenChip { k: b.k; at: b.todo.when.at; every: b.todo.when.every; onClicked: b.timing = -2 }
            Loader { active: b.timing === -2; visible: active; width: parent.width
                sourceComponent: WhenBox { k: b.k; at: b.todo.when.at; every: b.todo.when.every; onClosed: b.timing = -1; onPicked: (at, every) => { b.timing = -1; b.todo.boardTime(at, every) } } }
        }
        Flickable {
            id: listF
            width: parent.width
            height: b.fill ? Math.max(0, b.height - (filterRow.visible ? filterRow.height + col.spacing : 0) - (boardWhen.visible ? boardWhen.height + col.spacing : 0) - writeBox.height - col.spacing)
                           : Math.min(b.timing >= 0 ? b.listH + 120 : b.listH, items.implicitHeight); contentHeight: items.implicitHeight
            clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: items
                width: parent.width; spacing: 6 * b.k
                Repeater {
                    model: b.todo.view
                    delegate: UiCandy {
                        id: row
                        required property var modelData
                        readonly property var it: modelData.it
                        readonly property int i: modelData.i            // its place in the board (actions use this)
                        // at least as tall as the tick box, so it has the same room above and below
                        width: items.width; height: Math.max(inner.implicitHeight, 22 * b.k) + 14 * b.k; radius: 12 * b.k; bw: 2; drop: 0; hi: 0
                        fill: row.it.done ? Theme.sand : Theme.cream
                        // tick box
                        UiCandy { x: 8 * b.k; y: 7 * b.k; width: 22 * b.k; height: width; radius: 7 * b.k; bw: 2; drop: 0; hi: 0
                            fill: row.it.done ? Theme.gLeaf : Theme.paper; pressable: true
                            onClicked: b.todo.toggle(row.i)
                            Glyph { visible: row.it.done; anchors.centerIn: parent; name: "check"; size: 13 * b.k; stroke: 3 }
                            // own outline: the empty box vanished on the cream row in borderless box styles
                            Rectangle { visible: !row.it.done; anchors.fill: parent; radius: 7 * b.k; color: "transparent"; border.width: 2; border.color: Theme.textSoft } }
                        Column {
                            id: inner
                            x: 38 * b.k; y: 7 * b.k; width: row.width - x - (clk.visible ? 60 : 34) * b.k; spacing: 6 * b.k
                            // text, or a box to change it
                            UiText { visible: b.editing !== row.i; width: parent.width; text: row.it.text || " "; wrapMode: Text.Wrap; elide: Text.ElideNone
                                fam: "n"; px: 13 * b.k; w: 800; font.strikeout: row.it.done; color: row.it.done ? Theme.textSoft : Theme.text
                                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: m => { b.editing = row.i; ed.text = row.it.text; ed.forceActiveFocus(); ed.cursorPosition = ed.positionAt(m.x, m.y) } } }   // cursor where you clicked
                            // editing: same font, size and line breaks as the text, so the row keeps its look · Enter saves, Esc cancels
                            TextEdit { id: ed; visible: b.editing === row.i; width: parent.width; wrapMode: TextEdit.Wrap
                                font.family: Theme.body; font.weight: 800; font.pixelSize: 13 * b.k; color: Theme.text; selectByMouse: true
                                Keys.onReturnPressed: { b.todo.edit(row.i, text); b.editing = -1 }
                                Keys.onEnterPressed: { b.todo.edit(row.i, text); b.editing = -1 }
                                onActiveFocusChanged: if (!activeFocus && b.editing === row.i) b.editing = -1
                                Keys.onEscapePressed: b.editing = -1 }
                            WhenChip { k: b.k; maxW: inner.width; at: row.it.at || ""; every: row.it.every || ""; over: row.it.done; onClicked: b.timing = b.timing === row.i ? -1 : row.i }
                            Loader { active: b.timing === row.i; visible: active; width: parent.width
                                onHeightChanged: if (active) Qt.callLater(() => listF.contentY = Math.max(0, Math.min(Math.max(listF.contentY, row.y + row.height - listF.height), row.y)))   // all of it in view
                                sourceComponent: WhenBox { k: b.k; at: row.it.at || ""; every: row.it.every || ""; onClosed: b.timing = -1; onPicked: (at, every) => { b.timing = -1; b.todo.time(row.i, at, every) } } }
                            // pictures / videos (thumbnails) and files (links)
                            Flow {
                                visible: row.it.files.length > 0
                                width: parent.width; spacing: 6 * b.k
                                Repeater {
                                    model: row.it.files
                                    delegate: Loader {
                                        id: fi
                                        required property string modelData
                                        sourceComponent: ({ img: cImg, video: cVideo, file: cLink })[b.todo.kind(modelData)]
                                        Component { id: cImg; Image { height: 70 * b.k; width: Math.max(70 * b.k, Math.min(160 * b.k, height * implicitWidth / Math.max(1, implicitHeight)))
                                            source: "file://" + fi.modelData; sourceSize.height: 160; fillMode: Image.PreserveAspectFit; asynchronous: true } }   // whole picture, odd shapes too
                                        Component { id: cVideo; VideoThumb { file: fi.modelData } }
                                        Component { id: cLink; UiText { text: "📄 " + fi.modelData.split("/").pop(); fam: "n"; px: 12 * b.k; w: 800
                                            color: Theme.seaDeep; font.underline: true; elide: Text.ElideMiddle; width: Math.min(implicitWidth, inner.width) } }
                                        // click = open · Ctrl+click = show in Dolphin · right click = take it off
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
                                            onClicked: m => { if (m.button === Qt.RightButton) b.ask("f" + row.i + fi.modelData, () => b.todo.unattach(row.i, fi.modelData))
                                                              else b.todo.openFile(fi.modelData, m.modifiers & Qt.ControlModifier) } }
                                        UiTag { visible: b.sure === "f" + row.i + fi.modelData; anchors.centerIn: parent; text: "Remove?"; fill: Theme.pinkSoft; ink: Theme.ink; textColor: Theme.textDeep; px: 11 * b.k; tilt: -4 }
                                    }
                                }
                            }
                        }
                        UiCandy { id: clk; visible: !row.it.done && !row.it.at && !del.asking; x: row.width - width - 34 * b.k; y: 7 * b.k; width: 22 * b.k; height: width; radius: width / 2; bw: 2; drop: 0; hi: 0
                            fill: b.timing === row.i ? Theme.gSun : Theme.paper; pressable: true; onClicked: b.timing = b.timing === row.i ? -1 : row.i
                            Glyph { anchors.centerIn: parent; name: "alarm"; size: 12 * b.k; stroke: 2.6 } }
                        UiCandy {
                            id: del
                            readonly property bool asking: b.sure === "i" + row.i
                            x: row.width - width - 8 * b.k; y: 7 * b.k; width: asking ? dq.implicitWidth + 16 * b.k : 22 * b.k; height: 22 * b.k; radius: height / 2
                            bw: 2; drop: 0; hi: 0; fill: asking ? Theme.pinkSoft : Theme.paper; pressable: true
                            onClicked: b.ask("i" + row.i, () => { b.timing = -1; b.todo.remove(row.i) })
                            Glyph { visible: !del.asking; anchors.centerIn: parent; name: "close"; size: 10 * b.k; stroke: 2.8 }
                            UiText { id: dq; visible: del.asking; anchors.centerIn: parent; text: "Delete?"; px: 11 * b.k; w: 700 } }
                    }
                }
                UiText { visible: b.todo.view.length === 0; width: parent.width; height: 30 * b.k; horizontalAlignment: Text.AlignHCenter
                    text: b.todo.items.length === 0 ? "Nothing to do yet · write one below" : b.todo.filter === "done" ? "Nothing done yet" : "All done ✿"; fam: "n"; px: 12 * b.k; w: 800; color: Theme.textSoft }
            }
        }

        // write a new item
        UiCandy {
            id: writeBox
            width: parent.width; height: cc.implicitHeight + 20 * b.k; radius: 14 * b.k; bw: 2.5; drop: 3; hi: 0; fill: Theme.cream
            Column {
                id: cc
                x: 10 * b.k; y: 10 * b.k; width: parent.width - 20 * b.k; spacing: 8 * b.k
                UiCandy {
                    width: parent.width; height: Math.max(34 * b.k, field.contentHeight + 14 * b.k); radius: 10 * b.k; bw: 2; drop: 0; hi: 0; fill: Theme.paper
                    TextEdit { id: field; x: 9 * b.k; y: 7 * b.k; width: parent.width - 18 * b.k; wrapMode: TextEdit.Wrap
                        font.family: Theme.body; font.weight: 800; font.pixelSize: 13 * b.k; color: Theme.text
                        Keys.onReturnPressed: e => { if (e.modifiers & Qt.ShiftModifier) e.accepted = false; else b.addNow() }
                        // Ctrl+V: a picture on the clipboard is attached; text still pastes as text
                        Keys.onPressed: e => { if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_V) b.todo.pasteImage(); e.accepted = false }
                        UiText { visible: !field.text; width: parent.width; text: "New to-do… (Ctrl+V a picture · Shift+Enter = new line)"; fam: "n"; px: 12 * b.k; w: 800; color: Theme.textSoft } }
                }
                WhenChip { k: b.k; at: b.newWhen.at; every: b.newWhen.every; onClicked: b.timing = -3 }
                Loader { active: b.timing === -3; visible: active; width: parent.width
                    sourceComponent: WhenBox { k: b.k; fill: Theme.paper; at: b.newWhen.at; every: b.newWhen.every; onClosed: b.timing = -1; onPicked: (at, every) => { b.newWhen = { at: at, every: every }; b.timing = -1; b.focusField() } } }
                // files waiting to go with it (click one to drop it)
                Flow {
                    visible: b.pending.length > 0; width: parent.width; spacing: 6
                    Repeater { model: b.pending
                        delegate: UiCandy { required property string modelData; required property int index
                            width: pt.implicitWidth + 20; height: 24 * b.k; radius: 8; bw: 2; drop: 0; hi: 0; fill: Theme.paper; pressable: true
                            onClicked: b.pending = b.pending.filter((x, i) => i !== index)
                            UiText { id: pt; anchors.centerIn: parent; text: modelData.split("/").pop() + "  ✕"; fam: "n"; px: 11 * b.k; w: 800; width: Math.min(implicitWidth, cc.width - 30) } } }
                }
                Row {
                    spacing: 6 * b.k
                    Repeater { model: [["clipboard", "Paste", () => b.todo.pasteImage()], ["box", "File", () => b.todo.chooseFiles()], ["alarm", "Time", () => b.timing = b.timing === -3 ? -1 : -3]]
                        delegate: UiCandy { required property var modelData
                            width: bl.implicitWidth + 36 * b.k; height: 30 * b.k; radius: 10; bw: 2; drop: 2; hi: 0; fill: Theme.paper; pressable: true; onClicked: modelData[2]()
                            Glyph { x: 8 * b.k; anchors.verticalCenter: parent.verticalCenter; name: modelData[0]; size: 14 * b.k; stroke: 2.4 }
                            UiText { id: bl; x: 26 * b.k; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; px: 12 * b.k; w: 700 } } }
                    UiCandy { width: 64 * b.k; height: 30 * b.k; radius: 10; bw: 2.5; drop: 2; hi: 3; fill: Theme.gGo; pressable: true; onClicked: b.addNow()
                        UiText { anchors.centerIn: parent; text: "Add"; px: 13 * b.k; w: 700; color: "#FFFFFF" } }
                }
            }
        }
    }
}
