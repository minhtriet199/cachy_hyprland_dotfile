.pragma library
// What's in a note: text, pictures and drawings in order, the same rules as the phone's blocks.dart (the format is described
// there). Here a text block is { t:"text", s, at } with at = one look per letter, as JSON ("" = plain). While a note is open,
// text stands before, between and after everything else (laidOut).
var FONTS = { "Note Rounded": "Rounded", "Note Bubbly": "Bubbly", "Note Serif": "Serif", "Note Hand": "Hand", "Note Script": "Script", "Note Mono": "Typed" }
var KEYS = ["b", "i", "u", "x", "f", "z", "c"]

function text(s, at) { return { t: "text", s: s, at: at || new Array(s.length).fill("") } }
// a look as JSON with its keys in order, so two alike are the same string
function look(o) { const r = {}; for (const k of KEYS) if (o && o[k]) r[k] = o[k]; const s = JSON.stringify(r); return s === "{}" ? "" : s }
function change(l, o) { return look(Object.assign(l ? JSON.parse(l) : {}, o)) }

// (a list that went through a QML model is no Array any more: ask for its length)
function load(x) {
    const out = [];
    const list = x.body && x.body.length !== undefined ? x.body : [x.draw && x.draw.length ? { t: "draw", draw: x.draw, scale: x.scale, sizes: x.sizes } : null, { t: "text", s: x.text || "" }];
    for (const b of list) {
        if (!b) continue;
        if (b.t === "text") { const s = String(b.s || ""), at = new Array(s.length).fill("");
            for (const r of b.r || []) { const l = look(r[2]); for (let i = Math.max(0, r[0]); i < Math.min(s.length, r[1]); i++) at[i] = l }
            out.push(text(s, at)) }
        else if (b.t === "pic" && /^[0-9a-f]{16}\.(jpg|png)$/.test(b.k) || b.t === "draw" && b.draw && b.draw.length) out.push(b);
    }
    return out;
}
function runs(b) { const out = []; for (let i = 0; i < b.s.length;) { let j = i + 1; while (j < b.s.length && b.at[j] === b.at[i]) j++; out.push([i, j, b.at[i]]); i = j } return out }
function words(blocks) { return blocks.filter(b => b.t === "text" && b.s.trim()).map(b => b.s).join("\n") }
// → what to put into the note; undefined takes a key out
function save(blocks) {
    const body = blocks.filter(b => b.t !== "text" || b.s.trim()).map(b => { if (b.t !== "text") return b
        const r = runs(b).filter(x => x[2]).map(x => [x[0], x[1], JSON.parse(x[2])]); return r.length ? { t: "text", s: b.s, r } : { t: "text", s: b.s } });
    const plain = body.length === 0 || body.length === 1 && body[0].t === "text" && !body[0].r;
    return { text: words(blocks), body: plain ? undefined : body, draw: undefined, scale: undefined, sizes: undefined };
}

// ── while open: text, thing, text, thing, …, text ──
function cut(b, from, to) { return text(b.s.slice(from, to), b.at.slice(from, to)) }
function join(a, b) { return text(a.s + b.s, a.at.concat(b.at)) }
function below(a, b) { return !a.s ? b : !b.s ? a : join(join(a, text("\n", [a.at[a.at.length - 1]])), b) }
function laidOut(blocks) {
    const out = [text("")];
    for (const b of blocks) { if (b.t === "text") out[out.length - 1] = below(out[out.length - 1], b); else out.push(b, text("")) }
    return out;
}
function putIn(all, i, cursor, things) {
    let a = cut(all[i], 0, cursor), b = cut(all[i], cursor);
    if (a.s.endsWith("\n")) a = cut(a, 0, a.s.length - 1);
    if (b.s.startsWith("\n")) b = cut(b, 1);
    const mid = []; things.forEach((x, n) => { if (n) mid.push(text("")); mid.push(x) });
    return all.slice(0, i).concat([a], mid, [b], all.slice(i + 1));
}
function takeOut(all, i) { return all.slice(0, i - 1).concat([below(all[i - 1], all[i + 1])], all.slice(i + 2)) }
// past one line of text, or past the neighbour when there's no text between
function moveBy(all, i, up) {
    const out = all.slice(), a = out[i - 1], b = out[i + 1], gap = text("\n");
    if (up && a.s) { const n = a.s.lastIndexOf("\n"), l = cut(a, n + 1); out[i - 1] = n < 0 ? text("") : cut(a, 0, n); out[i + 1] = l.s ? below(l, b) : join(gap, b) }
    else if (!up && b.s) { const n = b.s.indexOf("\n"), l = n < 0 ? b : cut(b, 0, n); out[i + 1] = n < 0 ? text("") : cut(b, n + 1); out[i - 1] = l.s ? below(a, l) : join(a, gap) }
    else { const to = up ? i - 2 : i + 2; if (to > 0 && to < out.length) { const x = out[to]; out[to] = out[i]; out[i] = x } }
    return out;
}

// Looks after typing: one change that ended at the cursor. New letters look like the one before, or like `typing`.
function typed(b, now, cursor, typing) {
    const was = b.s, room = Math.min(was.length, now.length), most = Math.min(room, now.length - cursor); let end = 0, start = 0;
    while (end < most && was[was.length - 1 - end] === now[now.length - 1 - end]) end++;
    while (start < room - end && was[start] === now[start]) start++;
    const gone = was.length - end - start, fresh = now.length - end - start, mid = [];
    for (let i = 0; i < fresh; i++) mid.push(typing !== null ? typing : i < gone ? b.at[start + i] : gone > 0 ? b.at[start + gone - 1] : start > 0 ? b.at[start - 1] : b.at[0] || "");
    b.at = b.at.slice(0, start).concat(mid, b.at.slice(was.length - end)); b.s = now;
}

// the font of a whole piece, if it's all one (a StyledText can't mix them)
function oneFont(b, other) { const f = b.at.map(l => l ? JSON.parse(l).f || "" : ""); return f[0] && f.every(x => x === f[0]) ? f[0] : other }

function esc(s) { return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;") }
// for a TextEdit: px = the note's normal size
function html(b, px) {
    let out = "";
    for (const [from, to, l] of runs(b)) {
        const s = esc(b.s.slice(from, to)).replace(/\n/g, "<br/>"), o = l ? JSON.parse(l) : null;
        out += !o ? s : "<span style=\"" + (o.b ? "font-weight:700;" : "") + (o.i ? "font-style:italic;" : "") + (o.u || o.x ? "text-decoration:" + (o.u ? " underline" : "") + (o.x ? " line-through" : "") + ";" : "")
            + (o.f ? "font-family:'" + o.f + "';" : "") + (o.z ? "font-size:" + Math.round(px * o.z) + "px;" : "") + (o.c ? "color:" + o.c + ";" : "") + "\">" + s + "</span>";
    }
    return "<p style=\"margin:0;white-space:pre-wrap\">" + out + "</p>";
}
// for a Text with StyledText, which can be cut off with "…" (sizes are left out)
function styled(b) {
    return runs(b).map(([from, to, l]) => { const s = esc(b.s.slice(from, to)).replace(/\n/g, "<br>"), o = l ? JSON.parse(l) : {};
        const tags = [o.b && "b", o.i && "i", o.u && "u", o.x && "s"].filter(x => x), f = (o.f ? " face=\"" + o.f + "\"" : "") + (o.c ? " color=\"" + o.c + "\"" : "");
        return (f ? "<font" + f + ">" : "") + tags.map(x => "<" + x + ">").join("") + s + tags.reverse().map(x => "</" + x + ">").join("") + (f ? "</font>" : "") }).join("");
}
// a TextEdit's text: its line breaks come as two other characters
var BREAKS = new RegExp("[" + String.fromCharCode(0x2028, 0x2029) + "]", "g")
function plain(edit) { return edit.getText(0, edit.length).replace(BREAKS, "\n") }
