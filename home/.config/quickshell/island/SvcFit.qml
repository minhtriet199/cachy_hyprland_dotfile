import QtQuick
import Quickshell
import Quickshell.Io

// Part of Services: fitness tracker (bar dumbbell card). All the maths lives in the `fit` CLI (~/.local/bin/fit), shared
// with the coach chat and (same rules, in Dart) the Island Link phone app. Here: watch log.jsonl + plan.json, and on any
// change read `fit json` once. Writes go through the CLI too. Phone entries arrive through island-link-pc, the coach
// chat edits plan.json: both show up here live. Nothing loads until the card is first opened.
Scope {
    id: f
    property var svc
    readonly property string home: Quickshell.env("HOME")
    readonly property string dir: home + "/Documents/Fitness/data"
    readonly property string bin: home + "/.local/bin/fit"

    property bool started: false
    function start() { if (!started) { started = true; read.running = true } }
    property var d: ({ plan: { kcal: 2200, protein: 160, waterMl: 2500, goalKg: 70, startKg: 85, note: "" }, kcal: 0, prot: 0, water: 0,
                       today: [], gym: [], presets: [], week: [], habits: {}, avgKg: 0, lastKg: 0, dayN: 1, logged: [], burn: 0, left: [2100, 2300], steps: 0, lifts: [], report: {}, gymPlan: { loop: [], at: -1, done: false, now: "", routines: [] } })

    component Watch: FileView { printErrors: false; watchChanges: true; onFileChanged: { reload(); soon.restart() } }
    Watch { path: f.started ? f.dir + "/log.jsonl" : "" }
    Watch { path: f.started ? f.dir + "/plan.json" : "" }
    // a burst of lines → one read (and the calendar's open day, if any)
    Timer { id: soon; interval: 150; onTriggered: { if (read.running) return restart(); read.running = true; f.readDay() } }
    component Json: Process { id: jp; property var done; stdout: StdioCollector { onStreamFinished: { try { jp.done(JSON.parse(this.text)) } catch (e) {} } } }
    Json { id: read; command: ["python3", f.bin, "json"]; done: v => f.d = v }

    // calendar: one day's numbers for its side panel (FitDay.qml), "" = none open
    property string day: ""
    property var dayD: null
    onDayChanged: { dayD = null; readDay() }
    function readDay() { if (day && !dayRead.running) { dayRead.command = ["python3", bin, "json", day]; dayRead.running = true } }
    Json { id: dayRead; done: v => { if (v.day === f.day) f.dayD = v; else f.readDay() } }   // day changed meanwhile: read again

    function run(args) { Quickshell.execDetached(["python3", bin].concat(args)) }
    function eat(name, kcal, prot) {
        name = name.trim().toLowerCase().replace(/[\s,]+/g, "-"); if (!name) return
        run(kcal === undefined ? ["eat", name] : ["eat", name, String(+kcal || 0), String(+prot || 0)])
    }
    function undo() { run(["undo"]) }
    // fix / delete one entry: same id, newer mod → wins on the phone too
    function edit(id, changes) { run(["edit", id].concat(Object.keys(changes).map(k => k + "=" + changes[k]))) }
    function remove(id) { run(["rm", id]) }
    function water(add) { run(add === false ? ["water", "-"] : ["water"]) }   // false = remove the last one
    function weigh(kg) { kg = parseFloat(String(kg).replace(",", ".")); if (kg > 20 && kg < 300) run(["w", String(kg)]) }
    function gym(note) { note = note.trim(); if (note) run(["gym", note]) }
    // new Claude chat in kitty: CLAUDE.md in ~/Documents/Fitness has the rules, the first message is `fit brief`
    function coach() { svc.openApp(["kitty", "--title", "Fitness coach", "-d", home + "/Documents/Fitness", home + "/Documents/Fitness/coach.sh"]) }
}
