import QtQuick
import "Blocks.js" as B

// One piece of text in the open note. The looks are kept letter by letter in `block` (Blocks.js) while you type; the
// TextEdit only shows them: it's filled again after a look changes, and keeps its own undo in between.
TextEdit {
    id: e
    property var block
    property real px: 14
    property var typing: null                      // a look picked with nothing selected: for the next letters
    property bool quiet: false
    signal typed()
    signal pastePic()
    textFormat: TextEdit.RichText; wrapMode: TextEdit.Wrap; selectByMouse: true; font.weight: 400; font.pixelSize: px
    selectionColor: "#80B79CF2"
    height: Math.max(px * 1.5, contentHeight)
    // the look at the cursor, or of the first picked letter
    readonly property string look: { block; cursorPosition; selectionStart; e.rev
        const n = selectionStart === selectionEnd ? Math.max(0, cursorPosition - 1) : selectionStart;
        return typing !== null ? typing : block.at[Math.min(n, block.at.length - 1)] || "" }
    property int rev: 0

    function fill() { const c = cursorPosition, a = selectionStart, b = selectionEnd; quiet = true; text = B.html(block, px);
        if (a !== b) select(a, b); else cursorPosition = Math.min(c, length); quiet = false; rev++ }
    Component.onCompleted: fill()
    onPxChanged: if (rev) fill()
    function restyle(o) {                          // o = what changes; on what's selected, else on what's typed next
        if (selectionStart === selectionEnd) { typing = B.change(look, o); return }
        for (let i = selectionStart; i < selectionEnd; i++) block.at[i] = B.change(block.at[i], o);
        fill(); typed();
    }
    onTextChanged: {
        if (quiet) return
        const now = B.plain(e); if (now === block.s) return
        B.typed(block, now, cursorPosition, typing);
        if (typing !== null) { typing = null; Qt.callLater(fill) }
        rev++; typed();
    }
    onCursorPositionChanged: if (!quiet && B.plain(e) === block.s) typing = null
    onActiveFocusChanged: if (!activeFocus) fill()     // whatever was pasted in shows the looks it's kept with
    function put(s) { if (selectionStart !== selectionEnd) remove(selectionStart, selectionEnd)
        insert(cursorPosition, "<span style=\"white-space:pre-wrap\">" + B.esc(s).replace(/\r?\n/g, "<br/>") + "</span>"); fill() }
    Keys.onPressed: ev => {
        if (!(ev.modifiers & Qt.ControlModifier)) return
        const k = ({ [Qt.Key_B]: "b", [Qt.Key_I]: "i", [Qt.Key_U]: "u" })[ev.key];
        if (k) { restyle({ [k]: B.change(look, {}).includes("\"" + k + "\":1") ? 0 : 1 }); ev.accepted = true }
        else if (ev.key === Qt.Key_V) { pastePic(); ev.accepted = true }      // a picture, or put() with the text
    }
}
