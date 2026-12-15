import QtQuick

// A note's drawing (Béziers, arrows and words from the phone, see its ink.dart), scaled to fit maxW × maxH and never bigger
// than drawn. sizes = the measurements the phone worked out: [x, y, nx, ny, length, text], nx/ny = which way is outside.
Canvas {
    id: c
    property var strokes: []
    property var sizes: []
    property real maxW: 100
    property real maxH: 100
    readonly property var box: {                   // around all points (handles too: close enough)
        let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
        for (const s of strokes) { const m = s.w / 2 + 4 + (s.t === "line" && s.k ? s.w * 1.5 + 4 : 0) + (s.k === "door" || s.k === "door2" ? Math.hypot(s.p[6] - s.p[0], s.p[7] - s.p[1]) : 0); for (let i = 0; i + 1 < s.p.length; i += 2) {
            x0 = Math.min(x0, s.p[i] - m); x1 = Math.max(x1, s.p[i] + m); y0 = Math.min(y0, s.p[i + 1] - m); y1 = Math.max(y1, s.p[i + 1] + m) }
            if (s.s) { const w = words(s); x0 = Math.min(x0, w.x - 4); x1 = Math.max(x1, w.x + w.w + 4); y0 = Math.min(y0, w.y - 4); y1 = Math.max(y1, w.y + w.h + 4) } }
        return x1 < x0 ? Qt.rect(0, 0, 0, 0) : Qt.rect(x0, y0, x1 - x0, y1 - y0);
    }
    readonly property real padX: sizes.length ? 48 : 0
    readonly property real padY: sizes.length ? 22 : 0
    readonly property real k: box.width ? Math.min(1, (maxW - 2 * padX) / box.width, (maxH - 2 * padY) / box.height) : 0
    width: Math.ceil(box.width * k + 2 * padX); height: Math.ceil(box.height * k + 2 * padY)
    // where an arrow's or text's words go: from the point on, or beyond the arrow's tail
    FontMetrics { id: fm; font.family: Theme.display; font.weight: 600; font.pixelSize: 100 }
    function words(s) {
        if (s.t !== "arrow" && s.t !== "text") {      // the name in a box: one line, or a line for each word, whichever can be bigger
            const xs = s.p.filter((v, i) => i % 6 === 0), ys = s.p.filter((v, i) => i % 6 === 1), x0 = Math.min(...xs), x1 = Math.max(...xs), y0 = Math.min(...ys), y1 = Math.max(...ys);
            const rw = Math.max((x1 - x0) * 0.9 - s.w, 1), rh = Math.max((y1 - y0) * 0.9 - s.w, 1), t = s.s.trim(); let best = null;
            for (const ls of [t.split("\n"), t.split(/\s+/)]) {
                const w = Math.max(...ls.map(l => fm.advanceWidth(l))) * s.z / 100, h = ls.length * s.z * 1.15, f = Math.min(1, rw / Math.max(w, 1), rh / h);
                if (!best || f > best.f * 1.05) best = { f, ls, z: s.z * f, w: w * f, h: h * f } }
            best.x = (x0 + x1 - best.w) / 2; best.y = (y0 + y1 - best.h) / 2; return best;
        }
        const ls = s.s.split("\n"), w = Math.max(...ls.map(l => fm.advanceWidth(l))) * s.z / 100, h = ls.length * s.z * 1.15;
        if (s.t !== "arrow") return { ls, x: s.p[0], y: s.p[1], w, h };
        const n = s.p.length, dx = s.p[0] - s.p[n - 2], dy = s.p[1] - s.p[n - 1], l = Math.hypot(dx, dy) || 1, ux = dx / l, uy = dy / l;
        const off = Math.abs(ux) * w / 2 + Math.abs(uy) * h / 2 + s.z * 0.3;
        return { ls, x: s.p[0] + ux * off - w / 2, y: s.p[1] + uy * off - h / 2, w, h };
    }
    // a door (door2 opens to the other side) or window: a line that makes a gap in its wall
    function opening(s) { return s.t === "line" && (s.k === "door" || s.k === "door2" || s.k === "window") }
    // the line itself as a path; returns its length. Wavy, zigzag and double are worked out from the two ends (as in ink.dart)
    function body(g, s) {
        const p = s.p, n = p.length; let long = 0;
        if (opening(s)) {
            const dx = p[n - 2] - p[0], dy = p[n - 1] - p[1], l = Math.hypot(dx, dy) || 1, ux = dx / l, uy = dy / l, d = s.k === "door2" ? -1 : 1, q = 0.5522847498;
            const at = (x, y) => [p[0] + ux * x - uy * y * d, p[1] + uy * x + ux * y * d];
            if (s.k === "window") { const h = s.w * 0.6 + 2; g.moveTo(...at(0, h)); g.lineTo(...at(l, h)); g.lineTo(...at(l, -h)); g.lineTo(...at(0, -h)); g.closePath(); return 2 * l + 4 * h }
            g.moveTo(p[0], p[1]); g.lineTo(...at(0, l)); g.bezierCurveTo(...at(l * q, l), ...at(l, l * q), p[n - 2], p[n - 1]); return l * 2.57;
        }
        if (s.t === "line" && (s.k === "wave" || s.k === "zigzag" || s.k === "double")) {
            const dx = p[n - 2] - p[0], dy = p[n - 1] - p[1], l = Math.hypot(dx, dy) || 1, ux = dx / l, uy = dy / l, high = s.w * 1.2 + 3;
            const at = (x, y) => [p[0] + ux * x - uy * y, p[1] + uy * x + ux * y];
            if (s.k === "double") { for (const o of [s.w * 1.1 + 0.5, -s.w * 1.1 - 0.5]) { g.moveTo(...at(0, o)); g.lineTo(...at(l, o)) } return l }
            const halves = Math.min(2000, Math.max(2, Math.round(l / (high * 2)))), h = l / halves;
            g.moveTo(p[0], p[1]);
            for (let i = 0; i < halves; i++) { const y = i % 2 ? -high : high, x = i * h;
                if (s.k === "zigzag") { g.lineTo(...at(x + h / 2, y)); g.lineTo(...at(x + h, 0)); long += 2 * Math.hypot(h / 2, y) }
                else { g.bezierCurveTo(...at(x + h * 0.364, y / 0.75), ...at(x + h * 0.636, y / 0.75), ...at(x + h, 0)); long += h * 1.45 } }
            return long;
        }
        g.moveTo(p[0], p[1]);
        for (let i = 0; i + 7 < n; i += 6) {
            g.bezierCurveTo(p[i + 2], p[i + 3], p[i + 4], p[i + 5], p[i + 6], p[i + 7]);
            for (let k = 1, x = p[i], y = p[i + 1]; s.d && k <= 12; k++) { const t = k / 12, u = 1 - t, b = j => u * u * u * p[i + j] + 3 * u * u * t * p[i + 2 + j] + 3 * u * t * t * p[i + 4 + j] + t * t * t * p[i + 6 + j];
                const nx = b(0), ny = b(1); long += Math.hypot(nx - x, ny - y); x = nx; y = ny }
        }
        return long || Math.hypot(p[n - 2] - p[0], p[n - 1] - p[1]);
    }
    visible: width > 0
    // once the layout is settled: painting while hidden or half resized left it blank
    function again() { Qt.callLater(requestPaint) }
    onStrokesChanged: again()
    onSizesChanged: again()
    onWidthChanged: again()
    onHeightChanged: again()
    onVisibleChanged: if (visible) again()
    onAvailableChanged: again()
    onPaint: {
        const g = getContext("2d"); g.reset(); g.save(); g.translate(padX, padY); g.scale(k, k); g.translate(-box.x, -box.y); g.lineCap = "round"; g.lineJoin = "round";
        for (const turn of [0, 1, 2, 3]) for (const s of strokes) {      // markers, ink, the gaps for doors and windows, those themselves
            const marker = turn === 0, gap = opening(s);
            if ((s.t === "marker" ? 0 : gap ? 3 : 1) !== (turn === 2 && gap ? 3 : turn) || s.p.length < 8) continue;
            if (turn === 2) { const gl = Math.hypot(s.p[6] - s.p[0], s.p[7] - s.p[1]) || 1, gx = -(s.p[7] - s.p[1]) / gl * (s.w * 0.6 + 2), gy = (s.p[6] - s.p[0]) / gl * (s.w * 0.6 + 2); g.save(); g.globalAlpha = 1; g.globalCompositeOperation = "destination-out"; g.lineCap = "butt"; g.setLineDash([]); g.lineWidth = s.w * 1.2 + 4; g.strokeStyle = "#000"; g.beginPath();
                g.moveTo(s.p[0], s.p[1]); g.lineTo(s.p[6], s.p[7]); g.stroke(); g.restore();
                // the floor goes on through the door
                g.save(); g.beginPath(); g.moveTo(s.p[0] + gx, s.p[1] + gy); g.lineTo(s.p[6] + gx, s.p[7] + gy); g.lineTo(s.p[6] - gx, s.p[7] - gy); g.lineTo(s.p[0] - gx, s.p[1] - gy); g.closePath(); g.clip();
                for (const x of strokes) if (x.f && x.t !== "marker") { g.beginPath(); body(g, x); g.fillStyle = x.b || x.c; g.globalAlpha = x.f / 100; g.fill() }
                g.restore(); continue }
            g.globalAlpha = marker ? 0.35 : 1; g.strokeStyle = g.fillStyle = s.c; g.lineWidth = gap ? Math.max(s.w * 0.5, Math.min(s.w, 2)) : s.w;
            const say = () => { const w = words(s), mid = s.t !== "text", z = w.z || s.z; g.fillStyle = s.c; g.font = "600 " + Math.max(1, Math.round(z)) + "px '" + Theme.display + "'"; g.textBaseline = "middle"; g.textAlign = mid ? "center" : "left";
                w.ls.forEach((l, i) => g.fillText(l, w.x + (mid ? w.w / 2 : 0), w.y + (i + 0.5) * z * 1.15)) };
            const named = s.s && s.t !== "arrow" && s.t !== "text";
            if (s.s && !named) say();
            if (s.t === "text") continue;
            g.setLineDash([]); g.beginPath();
            const long = body(g, s), look = s.k === "dash" ? "dash" : s.d;
            if (s.f) { g.fillStyle = s.b || s.c; g.globalAlpha = s.f / 100; g.fill(); g.globalAlpha = 1 }
            if (s.k === "fill" && s.t === "shape") { if (named) say(); continue }      // a floor has no outline
            // whole dashes and dots, one at each end (in line widths, as Qt wants them)
            const on = ({ dash: [2.5, 2.4], dots: [0.01, 2.2], mix: [3, 2.4, 0.01, 2.4] })[look];
            if (on) { const [x0, y0] = s.p, open = Math.hypot(s.p[s.p.length - 2] - x0, s.p[s.p.length - 1] - y0) > 0.5;
                const step = on.reduce((a, b) => a + b) * s.w, all = long + (open ? on[on.length - 1] * s.w - 0.02 : 0), dk = all / (Math.max(1, Math.round(all / step)) * step);
                g.setLineDash(on.map(v => v * dk)); g.stroke(); g.setLineDash([]); g.beginPath() }
            if (s.k === "measure") { const dx = s.p[6] - s.p[0], dy = s.p[7] - s.p[1], l = Math.hypot(dx, dy) || 1, b = s.w * 1.5 + 5, ox = -dy / l * b, oy = dx / l * b;
                for (const i of [0, 6]) { g.moveTo(s.p[i] - ox, s.p[i + 1] - oy); g.lineTo(s.p[i] + ox, s.p[i + 1] + oy) } }
            if (s.t === "arrow") { const n = s.p.length, ends = [[s.p[n - 2], s.p[n - 1], s.p[0], s.p[1]]];      // tip, then where it comes from
                if (s.k === "both") ends.push([s.p[0], s.p[1], s.p[n - 2], s.p[n - 1]]);
                for (const [x, y, fx, fy] of ends) { const a = Math.atan2(fy - y, fx - x), l = Math.min(s.w * 2.5 + 8, Math.hypot(fx - x, fy - y) * 0.4);
                    for (const t of [-0.5, 0.5]) { g.moveTo(x, y); g.lineTo(x + Math.cos(a + t) * l, y + Math.sin(a + t) * l) } } }
            g.stroke();
            if (s.m) {      // the lines in a piece of furniture, in parts of its size
                const [l, t] = s.p, w = s.p[12] - l, h = s.p[13] - t; g.globalAlpha = 0.75; g.lineWidth = s.w * 0.6; g.beginPath();
                for (const m of s.m) for (let i = 0; i + 1 < m.length; i += 2) { const x = l + m[i] * w, y = t + m[i + 1] * h; if (i) g.lineTo(x, y); else g.moveTo(x, y) }
                g.stroke(); g.globalAlpha = 1 }
            if (named) say();
        }
        g.restore(); g.globalAlpha = 1; g.font = "800 11px '" + Theme.body + "'"; g.textAlign = "center"; g.textBaseline = "middle";
        const put = [];
        for (const [x, y, nx, ny, len, t] of sizes) {
            if (len * k < 24) continue;
            const w = g.measureText(t).width + 10, h = 17, off = Math.abs(nx) * w / 2 + Math.abs(ny) * h / 2 + 5;
            const at = way => ({ x: (x - box.x) * k + padX + nx * off * way, y: (y - box.y) * k + padY + ny * off * way, w, h });
            const free = r => !put.some(o => Math.abs(o.x - r.x) < (o.w + w) / 2 && Math.abs(o.y - r.y) < h);
            const r = free(at(1)) || !free(at(-1)) ? at(1) : at(-1); put.push(r);
            g.fillStyle = "rgba(255,253,246,0.9)"; g.beginPath(); g.roundedRect(r.x - w / 2, r.y - h / 2, w, h, 8, 8); g.fill();
            g.fillStyle = "#5B4A3A"; g.fillText(t, r.x, r.y);
        }
    }
}
