import QtQuick
import Quickshell
import Quickshell.Io
import "Blocks.js" as B

// Part of Services: notes, the same files as in the phone app (island-link-pc notes.go syncs them). One file per note,
// ~/Documents/Notes/<id>.json = { id, title, text, color, pin, made, mod, font, size, at, every, body }, one line of JSON. body = text,
// pictures (img/<hash>.jpg) and drawings from the phone in order (Blocks.js, NoteText.qml, NoteInk.qml). Keys Island doesn't know are kept.
// Read only while the card shows them (live); SvcLink calls phoneChanged() when the phone sent something.
Scope {
    id: n
    readonly property string dir: Quickshell.env("HOME") + "/Documents/Notes"
    property int views: 0                           // open cards (one per screen): the list goes when the last one closes
    readonly property bool live: views > 0
    property string wantId: ""                      // open this one when the card comes up (calendar)
    property string newId: ""                       // given out by fresh(), not saved yet
    property var notes: []                          // pinned first, then newest
    readonly property var papers: ({ cream: "#FFFDF6", pink: "#FBD9DC", peach: "#FCDFC6", yellow: "#FBEDB2", green: "#D8EDCB", blue: "#CFE6F1", purple: "#E2D8F3" })   // as in the phone's notes.dart
    function paper(x) { return papers[x.color] || papers.cream }
    function get(id) { return notes.find(x => x.id === id) || null }

    onLiveChanged: if (live) load(); else notes = []
    function load() { if (listP.running) listP.again = true; else listP.running = true }
    function phoneChanged() { pics++; if (live) load() }
    property int pics: 0                            // goes up when a picture may have come
    function sorted(v) { return v.sort((a, b) => (!!b.pin - !!a.pin) || (b.mod - a.mod)) }
    Process {
        id: listP
        property bool again: false
        command: ["sh", "-c", 'cd "$0" 2>/dev/null || exit 0; for f in *.json; do [ -f "$f" ] && { tr -d "\\n" < "$f"; echo; }; done', n.dir]
        stdout: StdioCollector { onStreamFinished: {
            const out = [];
            for (const l of this.text.split("\n")) { try { const x = JSON.parse(l); if (x && x.id) out.push(x) } catch (e) {} }
            if (n.live && !listP.again) n.notes = n.sorted(out);
        } }
        onExited: if (again) { again = false; running = true }
    }

    // changes go into the newest version of the note, so a drawing the phone just sent stays
    function change(id, what) {
        const old = get(id) || (id === newId ? { id: id, made: Date.now() } : null);
        if (!old) return                            // not loaded or deleted: writing only `what` would wipe the rest of it
        const x = Object.assign({}, old, what, { mod: Date.now() });
        notes = sorted(notes.filter(y => y.id !== id).concat([x]));
        if (listP.running) listP.again = true;      // it may have read the old text
        file.path = dir + "/" + id + ".json"; file.setText(JSON.stringify(x));
    }
    // ── pictures: from the clipboard or a file dialog, made smaller, named after their content → picked([{ t:"pic", k, w, h }]) ──
    signal picked(var things)
    signal pastedText(string text)
    readonly property string img: dir + "/img"
    readonly property string _keep: 'keep() { t=$(mktemp -p "$1" .new.XXXXXX) || return; magick "$2[0]" -auto-orient -resize "1600x1600>" -background white -flatten -quality 86 "jpg:$t" 2>/dev/null && [ -s "$t" ] || { rm -f "$t"; return; }; n=$(sha256sum "$t" | cut -c1-16).jpg; chmod 644 "$t"; mv "$t" "$1/$n"; echo "$n $(magick identify -format "%w %h" "$1/$n")"; }; mkdir -p "$1"; '
    // the clipboard: a picture if there's one, else its text. A copied picture file counts as the picture
    function paste() { pick.go(_keep + 'ts=$(wl-paste --list-types 2>/dev/null); case "$ts" in *image/png*|*image/jpeg*) m=image/png; case "$ts" in *image/png*) ;; *) m=image/jpeg;; esac; c=$(mktemp -p "$1" .new.XXXXXX); wl-paste --type $m > "$c"; keep "$1" "$c"; rm -f "$c";; *text/uri-list*) wl-paste --type text/uri-list | tr -d "\\r" | while read -r u; do f=$(python3 -c "import sys,urllib.parse as u; p=u.urlparse(sys.argv[1]); print(u.unquote(p.path) if p.scheme==\"file\" else \"\")" "$u"); [ -f "$f" ] && keep "$1" "$f"; done;; esac', true) }
    function choose() { pick.go(_keep + 'zenity --file-selection --multiple --separator="\n" --title="Pictures for the note" --file-filter="Pictures | *.png *.jpg *.jpeg *.webp *.gif *.bmp *.avif *.heic" 2>/dev/null | while read -r f; do keep "$1" "$f"; done', false) }
    Process {
        id: pick
        property bool pasting: false
        function go(script, paste) { if (!running) { pasting = paste; command = ["sh", "-c", script, "_", n.img]; running = true } }
        stdout: StdioCollector { onStreamFinished: {
            const got = this.text.split("\n").map(l => /^([0-9a-f]{16}\.jpg) (\d+) (\d+)$/.exec(l)).filter(m => m).map(m => ({ t: "pic", k: m[1], w: +m[2], h: +m[3] }));
            if (got.length) n.picked(got); else if (pick.pasting && Quickshell.clipboardText) n.pastedText(Quickshell.clipboardText) } }
    }
    function fresh() { return newId = "n" + Date.now().toString(36) + Math.floor(Math.random() * 1e9).toString(36) }
    function remove(id) {
        if (!get(id)) return
        notes = notes.filter(y => y.id !== id);
        Quickshell.execDetached(["gio", "trash", "--", dir + "/" + id + ".json"]);
    }
    FileView { id: file; preload: false; blockWrites: true; printErrors: false }   // written through a temp file, at once
}
