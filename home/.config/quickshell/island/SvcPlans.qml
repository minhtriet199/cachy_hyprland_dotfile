import QtQuick
import Quickshell
import Quickshell.Io
import "When.js" as W

// Part of Services: the times on to-dos, boards and notes (When.js). Reads them from the files at start, after a change here or
// on the phone, and once more right when one is due (so nothing ticked or deleted meanwhile pops up). `due` → a bubble, like the
// calendar's own notes; the calendar shows them too. As there: what passed while logged out stays quiet (the phone told you).
Scope {
    id: p
    property var todo
    property var notes
    property var list: []                     // { note (id) or path, item, title, where, at, every }
    property real seen: Date.now()
    signal due(var plan)
    Component.onCompleted: look()
    function look() { soon.restart() }
    Timer { id: soon; interval: 1500; onTriggered: scan.go() }
    Connections { target: p.todo; function onBoardsChanged() { p.look() } }
    Connections { target: p.notes; function onNotesChanged() { if (p.notes.live) p.look() } }

    Process {
        id: scan
        property bool again: false
        function go() { if (running) again = true; else running = true }
        command: ["sh", "-c", 'cd "$0" 2>/dev/null && awk \'FNR==1{i=0} /^- \\[[ xX]\\]/{i=1} /⏰ 20/ && (/^- \\[ \\]/ || !i && /^⏰/) {print FILENAME "\\t" $0}\' ./*.md 2>/dev/null; cd "$1" 2>/dev/null && grep -lZE \'"at": ?"20\' ./*.json 2>/dev/null | xargs -0r -n1 jq -c \'{id,title,at,every,text:((.text//"")|.[0:300])}\' 2>/dev/null; true', p.todo.dir, p.notes.dir]
        stdout: StdioCollector { onStreamFinished: {
            const out = [];
            for (const l of this.text.split("\n")) {
                if (l[0] === "{") { try { const n = JSON.parse(l); if (W.date(n.at)) out.push({ note: n.id, item: "", path: "", at: n.at, every: n.every || "", where: "Note",
                    title: [n.title].concat(n.text.split("\n")).find(x => x && x.trim()) || "A note" }) } catch (e) {} continue }
                const tab = l.indexOf("\t"); if (tab < 0) continue
                const path = p.todo.dir + l.slice(1, tab), name = path.split("/").pop().replace(/\.md$/, ""), s = l.slice(tab + 1), top = W.head(s), x = top || W.split(s.slice(5).trim());
                if (x.at && W.date(x.at)) out.push({ note: "", path: path, item: top ? "" : x.text, title: top ? name : x.text, where: top ? "To-do board" : name, at: x.at, every: x.every });
            }
            const now = Date.now(), old = p.list.map(p.id_);
            for (const x of out) { const t = W.next(x.at, x.every, new Date(p.seen));
                if (t && t <= now && (now - t < 120000 || old.includes(p.id_(x)))) p.due(Object.assign({ hour: t.getHours(), min: t.getMinutes() }, x)) }   // not one just set for an earlier time
            p.list = out; p.seen = now;
        } }
        onExited: if (again) { again = false; running = true }
    }
    function id_(x) { return x.note + x.path + "\n" + x.item + "\n" + x.at }
    readonly property real next: { let m = Infinity; for (const x of list) { const t = W.next(x.at, x.every, new Date(seen)); if (t && t < m) m = t.getTime() } return m }
    // sleeps until the next one (at most 60 s, so a suspend can't make it miss one)
    property int beat: 0                      // works the sleep out anew each time
    Timer { running: p.next < Infinity; repeat: true; interval: { p.beat; return Math.max(1000, Math.min(60000, p.next - Date.now() + 300)) }
        onTriggered: { if (Date.now() >= p.next) scan.go(); p.beat++ } }

    // what falls on a day ("2026-12-15"), repeats too
    function onDay(key) {
        const start = new Date(W.date(key + " 00:00").getTime() - 1), out = [];
        for (const x of list) { const t = W.next(x.at, x.every, start); if (t && W.dayKey(t) === key) out.push(Object.assign({ hour: t.getHours(), min: t.getMinutes() }, x)) }
        return out.sort((a, b) => a.hour * 60 + a.min - b.hour * 60 - b.min)
    }
    function noted(key) { return list.length > 0 && onDay(key).some(x => x.every !== "day" || x.at.startsWith(key)) }   // a dot for every day would say nothing
}
