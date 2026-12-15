.pragma library
// Times on to-dos, boards and notes, the same rules as the phone's when.dart and Reminders.kt. As text: "⏰ 2026-12-15 09:00 🔁 week"
// at the end of a to-do or on a line under the board's title; in a note the keys at and every.
const MARK = "⏰ (\\d{4}-\\d\\d-\\d\\d \\d\\d:\\d\\d)(?: 🔁 (day|week|month))?\\s*$";
const END = new RegExp("^(.*?) ?" + MARK), ALONE = new RegExp("^" + MARK);
const REPEATS = { "": "Once", day: "Daily", week: "Weekly", month: "Monthly" };
const DAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"], MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

function two(n) { return String(n).padStart(2, "0") }
function date(at) { const m = /^(\d{4})-(\d\d)-(\d\d) (\d\d):(\d\d)$/.exec(at || ""); return m ? new Date(+m[1], m[2] - 1, +m[3], +m[4], +m[5]) : null }
function dayKey(d) { return d.getFullYear() + "-" + two(d.getMonth() + 1) + "-" + two(d.getDate()) }
function clock(d) { return two(d.getHours()) + ":" + two(d.getMinutes()) }
function code(d) { return dayKey(d) + " " + clock(d) }
// "text ⏰ time" → { text, at, every }
function split(s) { const m = END.exec(s); return m ? { text: m[1], at: m[2], every: m[3] || "" } : { text: s, at: "", every: "" } }
function head(line) { const m = ALONE.exec(line); return m ? { at: m[1], every: m[2] || "" } : null }
function mark(at, every) { return at ? "⏰ " + at + (every ? " 🔁 " + every : "") : "" }

// this time, or the first repeat after `now`; null = over. A month without that day takes its last one.
function next(at, every, now) {
    const d = date(at); if (!d || d > now) return d
    if (!every) return null
    const days = every === "day" ? 1 : every === "week" ? 7 : 0;
    let n = days ? Math.max(1, Math.floor((now - d) / 86400000 / days) - 1) : Math.max(1, (now.getFullYear() - d.getFullYear()) * 12 + now.getMonth() - d.getMonth() - 1);
    for (;; n++) {
        const last = days ? 0 : new Date(d.getFullYear(), d.getMonth() + n + 1, 0).getDate();
        const t = days ? new Date(d.getFullYear(), d.getMonth(), d.getDate() + n * days, d.getHours(), d.getMinutes())
                       : new Date(d.getFullYear(), d.getMonth() + n, Math.min(d.getDate(), last), d.getHours(), d.getMinutes());
        if (t > now) return t
    }
}
function late(at, every, now) { const d = date(at); return !!d && !every && d <= now }
function day(d, now) {
    const n = Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate(), 12) - new Date(now.getFullYear(), now.getMonth(), now.getDate(), 12)) / 86400000);
    return n === 0 ? "Today" : n === 1 ? "Tomorrow" : n === -1 ? "Yesterday" : DAYS[d.getDay()] + " " + d.getDate() + " " + MONTHS[d.getMonth()] + (d.getFullYear() === now.getFullYear() ? "" : " " + d.getFullYear())
}
function say(at, every, now) { const d = next(at, every, now) || date(at); return d ? day(d, now) + " " + clock(d) + (every ? " · " + REPEATS[every].toLowerCase() : "") : "" }
// the likely answers, only those still to come
function quick(now) {
    const on = (n, h) => new Date(now.getFullYear(), now.getMonth(), now.getDate() + n, h), w = now.getDay() || 7, soon = new Date(now.getTime() + 3600000);
    soon.setSeconds(0, 0);
    return [["In an hour", soon]].concat(now.getHours() < 18 ? [["Tonight", on(0, 19)]] : [], [["Tomorrow", on(1, 9)]], w < 5 ? [["Weekend", on(6 - w, 10)]] : [], [["Next week", on(8 - w, 9)]])
}
