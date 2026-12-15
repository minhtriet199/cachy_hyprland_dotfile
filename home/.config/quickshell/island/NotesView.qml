import QtQuick
import "Blocks.js" as B

// Notes in the to-do card: two columns of paper notes, or the open one: a title, then text, pictures and the phone's
// drawings in order. Ctrl+V or the picture button puts a picture where the cursor is; hover a picture or drawing to move,
// size or take it out. Aa = fonts, sizes, colours, B I U: for what's selected, else for what you type next (font and size:
// for the whole note). Typing is saved after a short pause and when the note closes; a new note left empty is never saved.
// What the phone changes shows up by itself, but never under your cursor while you type.
Item {
    id: v
    property var svc                               // SvcNotes
    property string openId: ""
    readonly property var cur: openId ? svc.get(openId) || { id: openId } : null
    readonly property color dark: "#3E3226"        // on note paper, whatever the theme
    property string sure: ""
    property var blocks: [B.text("")]              // B.laidOut; NoteText changes the text in it in place
    property int at: 0                             // the text written in last: place in blocks
    readonly property var field: { layout; const l = rows.itemAt(at); return l ? l.item : null }
    property int layout: 0
    property bool waiting: false                   // asked for a picture: the other screen's card didn't
    property bool timing: false                    // picking a time
    property bool letters: false                   // the Aa panel
    readonly property string font: cur && B.FONTS[cur.font] ? cur.font : "Note Rounded"
    readonly property real size: (cur && cur.size) || 1
    implicitHeight: openId ? page.implicitHeight : Math.min(420, grid.implicitHeight) + 52
    Component.onCompleted: svc.views++
    Component.onDestruction: { save(); svc.views-- }
    // only while notes are open
    Repeater { model: ["Rounded-Regular", "Rounded-Bold", "Rounded-Italic", "Rounded-BoldItalic", "Bubbly-Regular", "Bubbly-Bold", "Serif-Regular", "Serif-Bold", "Serif-Italic", "Serif-BoldItalic", "Hand-Regular", "Hand-Bold", "Script-Regular", "Script-Bold", "Mono-Regular", "Mono-Bold"]
        delegate: Item { required property string modelData; FontLoader { source: Qt.resolvedUrl("fonts/Note" + modelData + ".ttf") } } }

    function show(id) { save(); openId = id; sure = ""; timing = false; fill(); if (id) { if (title.text) focusAt(blocks.length - 1, 1e9); else title.forceActiveFocus() } }
    function fill() { const x = cur || {}; title.text = x.title || ""; lay(B.laidOut(B.load(x))); at = blocks.length - 1; saveT.stop() }
    function lay(list, focus, cursor) { blocks = list; at = Math.min(at, list.length - 1); if (at % 2) at--; layout++; if (focus !== undefined) focusAt(focus, cursor || 0) }
    function focusAt(i, cursor) { at = i; const f = field; if (f) { f.forceActiveFocus(); f.cursorPosition = Math.min(cursor, f.length) } }
    function all() { return Object.assign({ title: title.text }, B.save(blocks)) }
    function save() {
        if (!saveT.running) return
        saveT.stop();
        if (svc.get(openId) || title.text.trim() || blocks.length > 1 || blocks[0].s.trim()) svc.change(openId, all());
    }
    function set(what) { saveT.stop(); svc.change(openId, Object.assign(all(), what)) }
    Timer { id: wantGone; interval: 300; onTriggered: v.svc.wantId = "" }   // every screen's card had its turn
    Timer { id: saveT; interval: 700; onTriggered: { restart(); v.save() } }
    Connections { target: v.svc
        function onNotesChanged() {
            if (v.svc.wantId && v.svc.get(v.svc.wantId)) { v.show(v.svc.wantId); wantGone.restart(); return }
            const x = v.svc.get(v.openId);         // not v.cur: that binding may still hold the old note here
            if (!x && v.openId && v.openId !== v.svc.newId) { saveT.stop(); v.openId = ""; return }   // deleted on the phone
            if (!x || saveT.running) return
            if ((x.title || "") !== title.text) title.text = x.title || "";
            if (JSON.stringify(B.save(B.load(x))) === JSON.stringify(B.save(v.blocks))) return
            const f = v.field, on = f && f.activeFocus; v.lay(B.laidOut(B.load(x)), on ? Math.min(v.at, B.laidOut(B.load(x)).length - 1) : undefined, on ? f.cursorPosition : 0);
        }
        function onPicked(things) { if (v.waiting && v.openId) v.insert(things); v.waiting = false }
        function onPastedText(t) { if (v.waiting && v.openId && v.field) v.field.put(t); v.waiting = false }
    }

    // ── pictures and drawings in the open note ──
    function insert(things) { const i = at, f = field, c = f ? f.selectionEnd : blocks[i].s.length; lay(B.putIn(blocks, i, c, things), i + things.length * 2); set({}) }
    function move(i, up) { lay(B.moveBy(blocks, i, up)); set({}) }
    function drop(i) { sure = ""; lay(B.takeOut(blocks, i)); set({}) }
    function half(i) { const b = Object.assign({}, blocks[i]); if (b.half) delete b.half; else b.half = true; const l = blocks.slice(); l[i] = b; lay(l); set({}) }
    // a font or size: for what's selected, else for the whole note
    function letter(key, value) {
        const f = field;
        if (f && f.selectionStart !== f.selectionEnd) { f.restyle({ [key]: key === "z" ? value / size : value }); return }
        for (const b of blocks) if (b.t === "text") b.at = b.at.map(l => l ? B.change(l, { [key]: 0 }) : l);
        set(key === "z" ? { size: value } : { font: value });
        for (let i = 0; i < blocks.length; i += 2) if (rows.itemAt(i)) rows.itemAt(i).item.fill();
    }

    // ── all notes ──
    Flickable {
        visible: !v.openId
        width: parent.width; height: Math.min(420, grid.implicitHeight); contentHeight: grid.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        Row {
            id: grid
            width: parent.width; spacing: 8
            Repeater {
                model: v.openId ? 0 : 2
                delegate: Column {
                    id: col
                    required property int index
                    width: (grid.width - grid.spacing) / 2; spacing: 8
                    Repeater {
                        model: v.svc.notes.filter((x, i) => i % 2 === col.index)
                        delegate: UiCandy {
                            id: card
                            required property var modelData
                            width: col.width; height: inner.implicitHeight + 42; radius: 14; bw: 2; drop: 2; hi: 0
                            fill: v.svc.paper(modelData); pressable: true
                            onClicked: v.show(modelData.id)
                            Column {
                                id: inner
                                x: 10; y: 10; width: parent.width - 20; spacing: 5
                                UiText { visible: text !== ""; width: parent.width - (card.modelData.pin ? 18 : 0); text: card.modelData.title || ""; px: 14; w: 700; color: v.dark; wrapMode: Text.Wrap; maximumLineCount: 2 }
                                Repeater {
                                    model: B.load(card.modelData).filter(b => b.t !== "text" || b.s.trim()).slice(0, 4)
                                    delegate: Loader { id: bit; required property var modelData; width: inner.width
                                        sourceComponent: modelData.t === "text" ? bitText : modelData.t === "pic" ? bitPic : bitInk
                                        Component { id: bitText; Text { width: bit.width; text: B.styled(bit.modelData); textFormat: Text.StyledText; font.family: B.oneFont(bit.modelData, B.FONTS[card.modelData.font] ? card.modelData.font : "Note Rounded"); font.pixelSize: 12; font.weight: 400; color: v.dark; wrapMode: Text.Wrap; maximumLineCount: 6; elide: Text.ElideRight } }
                                        Component { id: bitPic; NotePic { pic: bit.modelData; svc: v.svc; maxW: bit.width; maxH: 110 } }
                                        Component { id: bitInk; Item { height: ink.height; NoteInk { id: ink; anchors.horizontalCenter: parent.horizontalCenter; strokes: bit.modelData.draw; maxW: bit.width; maxH: 110 } } } }
                                }
                            }
                            WhenChip { at: card.modelData.at || ""; every: card.modelData.every || ""; x: 7; y: card.height - height - 8; maxW: card.width - (cbin.ask ? 76 : 42); onClicked: card.clicked() }
                            // trash: asks once, then deletes, without opening the note
                            UiCandy { id: cbin; readonly property bool ask: v.sure === "c" + card.modelData.id
                                x: card.width - width - 7; y: card.height - height - 7; width: ask ? 58 : 24; height: 24; radius: 9; bw: 1.5; drop: 0; hi: 0; fill: ask ? Theme.pinkSoft : "#55FFFFFF"; pressable: true
                                onClicked: { if (!ask) { v.sure = "c" + card.modelData.id; return } v.sure = ""; v.svc.remove(card.modelData.id) }
                                Glyph { visible: !cbin.ask; anchors.centerIn: parent; name: "trash"; size: 12; stroke: 2.4; color: v.dark }
                                UiText { visible: cbin.ask; anchors.centerIn: parent; text: "Delete?"; px: 11; w: 700; color: v.dark } }
                            Glyph { visible: !!card.modelData.pin; x: card.width - 24; y: 10; name: "pushpin"; size: 13; stroke: 2.6; rotation: 30; color: v.dark }
                        }
                    }
                }
            }
        }
    }
    UiText { visible: !v.openId && v.svc.notes.length === 0; width: parent.width; y: 4; horizontalAlignment: Text.AlignHCenter; text: "No notes yet · yours from the phone show up here"; fam: "n"; px: 12; w: 800; color: Theme.textSoft }
    UiCandy {
        visible: !v.openId
        y: parent.height - height - 4; width: parent.width; height: 40; radius: 14; bw: 2.5; drop: 3; hi: 3; fill: Theme.gLeaf; pressable: true
        onClicked: v.show(v.svc.fresh())
        UiText { anchors.centerIn: parent; text: "+ New note"; px: 14; w: 700 }
    }

    // ── one note ──
    component Small: UiCandy { id: sb; property string glyph; property real gs: 13; property bool on: false; property color inkColor: on ? "#FFFFFF" : Theme.text
        width: 30; height: 30; radius: 10; bw: 2; drop: on ? 0 : 2; hi: 0; fill: on ? Theme.inkPhone : Theme.paper; pressable: true
        Glyph { visible: !!sb.glyph; anchors.centerIn: parent; name: sb.glyph || "close"; size: sb.gs; stroke: 2.6; color: sb.inkColor } }
    component Chip: UiCandy { property bool on: false; width: 28; height: 26; radius: 9; bw: 2; drop: 0; hi: 0; fill: on ? Theme.gActive : Theme.paper; pressable: true }
    Column {
        id: page
        visible: v.openId !== ""
        width: parent.width; spacing: 8
        UiCandy {
            width: parent.width; height: Math.min(440, sheet.implicitHeight + 24); radius: 16; bw: 2.5; drop: 3; hi: 0; fill: v.cur ? v.svc.paper(v.cur) : Theme.cream
            Flickable {
                id: fl
                x: 14; y: 12; width: parent.width - 28; height: parent.height - 24; contentHeight: sheet.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
                // the rest of the paper: click it to write on at the end
                MouseArea { width: fl.width; height: Math.max(fl.height, sheet.implicitHeight); cursorShape: Qt.IBeamCursor; onClicked: v.focusAt(v.blocks.length - 1, 1e9) }
                Column {
                    id: sheet
                    width: fl.width; spacing: 4; bottomPadding: 40
                    TextInput { id: title; width: parent.width; clip: true; font.family: Theme.display; font.weight: 700; font.pixelSize: 19; color: v.dark; selectByMouse: true
                        onTextEdited: saveT.restart(); Keys.onReturnPressed: v.focusAt(0, 0)
                        UiText { visible: !title.text; text: "Title"; px: 19; w: 700; color: v.dark; opacity: .45 } }
                    WhenChip { at: (v.cur && v.cur.at) || ""; every: (v.cur && v.cur.every) || ""; maxW: sheet.width; onClicked: v.timing = true }
                    Repeater {
                        id: rows
                        model: { v.layout; return v.blocks.slice() }
                        delegate: Loader {
                            id: row
                            required property var modelData
                            required property int index
                            width: sheet.width; sourceComponent: modelData.t === "text" ? words : thing
                            Component { id: words
                                NoteText { id: nt; width: row.width; block: v.blocks[row.index]; px: 14 * v.size; font.family: v.font; color: v.dark
                                    onActiveFocusChanged: if (activeFocus) v.at = row.index
                                    onTyped: saveT.restart(); onPastePic: { v.waiting = true; v.svc.paste() }
                                    // the line being written stays in view
                                    onCursorRectangleChanged: { if (!activeFocus) return; const y = mapToItem(sheet, 0, cursorRectangle.y).y, h = cursorRectangle.height + 4;
                                        if (y < fl.contentY) fl.contentY = y; else if (y + h > fl.contentY + fl.height) fl.contentY = y + h - fl.height }
                                    UiText { visible: v.blocks.length === 1 && !nt.length; text: "Write here… (Ctrl+V a picture)"; fam: "n"; px: 14; w: 800; color: v.dark; opacity: .45 } } }
                            Component { id: thing
                                Item { id: th; height: (pic.visible ? pic.height : ink.height) + 6
                                    readonly property var b: row.modelData
                                    readonly property string key: "t" + row.index
                                    NoteInk { id: ink; visible: th.b.t === "draw"; y: 3; anchors.horizontalCenter: parent.horizontalCenter; strokes: th.b.draw || []; sizes: th.b.sizes || []; maxW: th.width; maxH: 300 }
                                    NotePic { id: pic; visible: th.b.t === "pic"; y: 3; anchors.horizontalCenter: parent.horizontalCenter; pic: th.b; svc: v.svc; maxW: th.width; maxH: 360 }
                                    HoverHandler { id: hov }
                                    TapHandler { enabled: pic.visible; onDoubleTapped: Qt.openUrlExternally("file://" + v.svc.img + "/" + th.b.k) }
                                    Row { visible: hov.hovered || v.sure === th.key; x: th.width - width - 2; y: 7; spacing: 4
                                        Small { width: 26; height: 26; glyph: "back"; gs: 11; rotation: 90; drop: 0; onClicked: v.move(row.index, true) }
                                        Small { width: 26; height: 26; glyph: "back"; gs: 11; rotation: -90; drop: 0; onClicked: v.move(row.index, false) }
                                        Small { visible: pic.visible; width: 26; height: 26; glyph: "resize"; gs: 12; drop: 0; on: !!th.b.half; onClicked: v.half(row.index) }
                                        Small { id: outB; readonly property bool ask: v.sure === th.key; width: ask ? 66 : 26; height: 26; glyph: ask ? "" : "close"; gs: 10; drop: 0; fill: ask ? Theme.pinkSoft : Theme.paper
                                            onClicked: { if (ask) v.drop(row.index); else v.sure = th.key }
                                            UiText { visible: outB.ask; anchors.centerIn: parent; text: "Take out?"; px: 11; w: 700 } } } } }
                        }
                    }
                }
            }
        }
        Loader { active: v.timing && v.openId !== ""; visible: active; width: parent.width
            sourceComponent: WhenBox { at: (v.cur && v.cur.at) || ""; every: (v.cur && v.cur.every) || ""; onClosed: v.timing = false; onPicked: (at, every) => { v.timing = false; v.set({ at: at || undefined, every: every || undefined }) } } }
        // Aa: fonts · B I U S, sizes, colours
        Flow {
            id: aa
            visible: v.letters; width: parent.width; spacing: 5
            readonly property var look: { const l = v.field ? v.field.look : ""; return l ? JSON.parse(l) : {} }
            Repeater { model: Object.keys(B.FONTS)
                delegate: Chip { id: fc; required property string modelData; width: fn.implicitWidth + 16; on: (aa.look.f || v.font) === modelData; onClicked: v.letter("f", modelData)
                    Text { id: fn; anchors.centerIn: parent; text: B.FONTS[fc.modelData]; font.family: fc.modelData; font.pixelSize: 13; font.weight: 400; color: Theme.text } } }
            Repeater { model: [["b", "B"], ["i", "I"], ["u", "U"], ["x", "S"]]
                delegate: Chip { id: bc; required property var modelData; on: !!aa.look[modelData[0]]; onClicked: if (v.field) v.field.restyle({ [modelData[0]]: on ? 0 : 1 })
                    Text { anchors.centerIn: parent; text: bc.modelData[1]; color: Theme.text; font.family: "Note Serif"; font.pixelSize: 14; font.weight: bc.modelData[0] === "b" ? 700 : 400
                        font.italic: bc.modelData[0] === "i"; font.underline: bc.modelData[0] === "u"; font.strikeout: bc.modelData[0] === "x" } } }
            Repeater { model: [["S", 0.8], ["M", 1], ["L", 1.3], ["XL", 1.7], ["XXL", 2.2]]
                delegate: Chip { id: zc; required property var modelData; width: 32; on: Math.abs((aa.look.z || 1) * v.size - modelData[1]) < 0.01; onClicked: v.letter("z", modelData[1])
                    UiText { anchors.centerIn: parent; text: zc.modelData[0]; px: 12; w: 700 } } }
            Repeater { model: ["", "#e5483b", "#d9731f", "#3f8a4b", "#23807d", "#3d6fd1", "#8b5fc7", "#d1578a"]
                delegate: UiCandy { required property string modelData; width: 24; height: 24; radius: 12; bw: 2; drop: 0; hi: 0; fill: modelData || v.dark; selected: (aa.look.c || "") === modelData; pressable: true
                    onClicked: if (v.field) v.field.restyle({ c: modelData }) } }
        }
        Row {
            spacing: 6; height: 32
            UiCandy { width: 62; height: 30; radius: 10; bw: 2; drop: 2; hi: 0; fill: Theme.paper; pressable: true; onClicked: v.show("")
                UiText { anchors.centerIn: parent; text: "‹ All"; px: 13; w: 700 } }
            Small { id: aaB; width: 40; on: v.letters; onClicked: v.letters = !v.letters
                UiText { anchors.centerIn: parent; text: "Aa"; px: 14; w: 700; color: aaB.inkColor } }
            Small { glyph: "image"; gs: 15; onClicked: { v.waiting = true; v.svc.choose() } }
            Small { glyph: "alarm"; gs: 15; on: v.timing; onClicked: v.timing = !v.timing }
            Small { glyph: "pushpin"; on: !!v.cur && !!v.cur.pin; onClicked: v.set({ pin: !on }) }
            UiCandy { id: bin; readonly property bool ask: v.sure !== "" && v.sure === v.openId
                width: ask ? 62 : 30; height: 30; radius: 10; bw: 2; drop: 2; hi: 0; fill: ask ? Theme.pinkSoft : Theme.paper; pressable: true
                onClicked: { if (!ask) { v.sure = v.openId; return } saveT.stop(); v.svc.remove(v.openId); v.openId = ""; v.sure = "" }
                Glyph { visible: !bin.ask; anchors.centerIn: parent; name: "trash"; size: 13; stroke: 2.6 }
                UiText { visible: bin.ask; anchors.centerIn: parent; text: "Delete?"; px: 11; w: 700 } }
        }
        Row {
            spacing: 7; height: 30; leftPadding: 3
            Repeater {
                model: Object.keys(v.svc.papers)
                delegate: UiCandy { required property string modelData
                    width: 24; height: 24; y: 1; radius: 12; bw: 2; drop: 0; hi: 0; fill: v.svc.papers[modelData]; selected: !!v.cur && (v.cur.color || "cream") === modelData; pressable: true
                    onClicked: v.set({ color: modelData })
                    Rectangle { anchors.fill: parent; radius: 12; color: "transparent"; border.width: 1.5; border.color: Theme.textSoft } }   // cream vanished in borderless styles
            }
        }
    }
}
