import QtQuick
import Quickshell.Io

// Card deck for a to-do board (card deck button): one card per item not done yet. SHUFFLE = three casino riffles
// (the deck splits in two halves that fall back interleaved), then the top 5 are dealt face down in a fan; the one you
// pick flies to the middle and flips to show its item while the other four drop away.
// Before the riffles, Python's random.SystemRandom (the kernel's /dev/urandom) shuffles the deck, then draws 5 random
// places from that order to deal (owner's idea: shuffle + a second random draw); every card is equally likely to be
// dealt, and the riffles only animate.
Item {
    id: root
    property var todo
    readonly property var all: todo.items.map((x, i) => ({ text: x.text, i: i })).filter((x, k) => !todo.items[k].done && x.text)
    // no repeats until everyone had a turn: a revealed item sits out until every unfinished item has been revealed once
    // (shuffle bag, kept per board in Prefs.todoSeen); the deck then refills
    readonly property var seen: (Prefs.todoSeen[todo.path] || []).filter(t => all.some(x => x.text === t))
    readonly property var fresh: all.filter(x => !seen.includes(x.text))
    readonly property var names: fresh.length ? fresh : all
    readonly property int n: names.length
    property string phase: "idle"                  // idle · shuffle · deal · pick
    property var hand: []                          // dealt cards { text, i } (i = place in the board file)
    property int dealt: 0
    property int picked: -1
    property bool drawn: false                     // the order came back
    property bool riffled: false                   // the riffles finished
    readonly property real areaH: 296
    implicitHeight: areaH + 56
    // deck spot and the 5 dealt spots
    readonly property real dw: 72; readonly property real dh: 100
    readonly property real dx: (width - dw) / 2; readonly property real dy: (areaH - dh) / 2
    readonly property var ranks: [["A", "♠"], ["K", "♥"], ["Q", "♣"], ["J", "♦"], ["10", "♠"]]
    function ss(a, b, t) { const x = Math.max(0, Math.min(1, (t - a) / (b - a))); return x * x * (3 - 2 * x) }
    function lerp(a, b, p) { return a + (b - a) * p }

    function shuffle() {
        if (n < 1 || phase === "shuffle" || phase === "deal") return
        hand = []; dealt = 0; picked = -1; drawn = false; riffled = false; phase = "shuffle"
        pickSeq.stop(); reveal = false; wob = 0; boom = 0
        rng.command = ["python3", "-c", "import random,sys; r=random.SystemRandom(); a=list(range(int(sys.argv[1]))); r.shuffle(a); print(*r.sample(a, min(5, len(a))))", String(n)]
        rng.running = true; riffle.restart()
    }
    function ready() {
        if (!drawn || !riffled) return
        phase = "deal"; dealer.start()
    }
    // pick: the card shakes (wob), flips (reveal), then pops with rays + confetti (boom)
    property bool reveal: false
    property real wob: 0
    property real boom: 0
    property string cheer: ""
    readonly property var cheers: ["Do this one!", "The cards have chosen!", "Destiny says: this!", "No take-backs!", "It's decided — go!"]
    function choose(i) {
        if (picked >= 0) return
        picked = i; cheer = cheers[Math.floor(Math.random() * cheers.length)]; pickSeq.restart()
        const s = seen.concat([hand[i].text]), m = Object.assign({}, Prefs.todoSeen);
        m[todo.path] = s.length >= all.length ? [] : s;                 // the whole round done → next shuffle starts full
        Prefs.set("todoSeen", m)
    }
    SequentialAnimation {
        id: pickSeq
        NumberAnimation { target: root; property: "wob"; from: 0; to: 1; duration: 520 }
        ScriptAction { script: root.reveal = true }
        PauseAnimation { duration: 560 }
        NumberAnimation { target: root; property: "boom"; from: 0; to: 1; duration: 1600; easing.type: Easing.Linear }
    }
    // the fan bobs in a slow wave while it waits for a pick
    property real tick: 0
    NumberAnimation on tick { from: 0; to: 2 * Math.PI; duration: 2400; loops: Animation.Infinite; running: root.phase === "pick" && root.picked < 0 }
    signal closed()                                // ✓ Done: the pick is made, back to the board (nothing is ticked)
    onNChanged: if (phase === "idle" && n < 1) hand = []

    Process {
        id: rng
        property var order: []
        stdout: StdioCollector { onStreamFinished: {
            const r = this.text.trim().split(" ").map(Number);
            if (!r.length || r.some(k => isNaN(k) || k >= root.n)) { root.phase = "idle"; riffle.stop(); return }
            root.hand = r.map(k => root.names[k]); root.drawn = true; root.ready()
        } }
        onExited: code => { if (code !== 0) { root.phase = "idle"; riffle.stop() } }
    }
    property real t: 0                             // 0→1 per riffle
    NumberAnimation { id: riffle; target: root; property: "t"; from: 0; to: 1; duration: 760; loops: 3
        onFinished: { root.t = 0; root.riffled = true; root.ready() } }
    Timer { id: dealer; interval: 190; repeat: true; triggeredOnStart: true
        onTriggered: { if (root.dealt < root.hand.length) root.dealt++; else { stop(); root.phase = "pick" } } }

    // ── the deck: a stack of backs; during a riffle even cards go left, odd right, then fall back one by one ──
    Repeater {
        model: root.n < 1 || root.phase === "pick" ? 0 : Math.min(root.n, 14)
        delegate: CardBack {
            required property int index
            readonly property int m: Math.min(root.n, 14)
            readonly property real s: index % 2 ? 1 : -1
            readonly property real off: root.ss(0, .3, root.t) * (1 - root.ss(.38 + .5 * index / m, .48 + .5 * index / m, root.t))
            x: root.dx + s * off * 84; y: root.dy - index * 1.4 - off * 8 + (root.phase === "deal" ? 30 : 0)
            width: root.dw; height: root.dh
            rotation: s * off * 12 + (index % 3 - 1) * 1.2
            opacity: root.phase === "deal" ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 500 } }
            Behavior on y { enabled: root.phase === "deal"; NumberAnimation { duration: 500 } }
        }
    }

    // ── reveal party: sun rays turning behind the card, confetti bursting from it (off in Game mode) ──
    Canvas {
        id: rays
        readonly property real sz: root.areaH + 70
        x: (root.width - sz) / 2; y: (root.areaH - sz) / 2; width: sz; height: sz; z: 1.5
        visible: root.reveal && !Prefs.gameMode; opacity: root.reveal ? Math.min(1, root.boom * 4) * .75 : 0
        onPaint: {
            const c = getContext("2d"), m = sz / 2;
            const grad = k => { const g = c.createRadialGradient(m, m, 60, m, m, m); g.addColorStop(0, Qt.rgba(k.r, k.g, k.b, 1)); g.addColorStop(1, Qt.rgba(k.r, k.g, k.b, 0)); return g };
            const cols = [grad(Theme.sun), grad(Theme.berry)];
            c.reset();
            for (let i = 0; i < 16; i++) { const a = i / 16 * 2 * Math.PI; c.fillStyle = cols[i % 2]; c.beginPath(); c.moveTo(m, m); c.arc(m, m, m, a, a + Math.PI / 20); c.closePath(); c.fill() }
        }
        onVisibleChanged: if (visible) requestPaint()
        RotationAnimation on rotation { from: 0; to: 360; duration: 9000; loops: Animation.Infinite; running: rays.visible }
    }
    Repeater {
        model: root.reveal && !Prefs.gameMode ? 36 : 0
        delegate: Rectangle {
            required property int index
            readonly property real a: Math.random() * 2 * Math.PI
            readonly property real v: 120 + Math.random() * 150
            readonly property real spin: (Math.random() - .5) * 1400
            readonly property real b: root.boom
            x: root.width / 2 + Math.cos(a) * v * b - 4; y: root.areaH / 2 + Math.sin(a) * v * b + 170 * b * b - 6
            width: index % 3 ? 9 : 8; height: index % 3 ? 15 : 8; radius: index % 3 ? 2 : 4; z: 3
            rotation: spin * b; visible: b > 0 && b < 1; opacity: 1 - root.ss(.5, .9, b)
            color: [Theme.berry, Theme.sun, Theme.sea, Theme.purple, "#5FBF6A", "#FF8A3D"][index % 6]
            border.width: 1; border.color: Theme.ink
        }
    }

    // ── the dealt hand: 5 backs in a fan; the picked one flies to the middle, grows and flips, the rest drop away ──
    readonly property real cw: 58; readonly property real ch: 84
    readonly property real fw: 220; readonly property real fh: 272   // the revealed card
    Repeater {
        model: 5
        delegate: Item {
            id: card
            required property int index
            readonly property var c: root.hand[index]
            visible: !!c && (root.phase === "deal" || root.phase === "pick")
            property real p: index < root.dealt ? 1 : 0                            // deck → fan
            Behavior on p { NumberAnimation { duration: 520; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
            readonly property bool isPick: root.picked === index
            property real r: isPick && root.reveal ? 1 : 0                          // fan → revealed
            Behavior on r { NumberAnimation { duration: 560; easing.type: Easing.InOutCubic } }
            property real gone: root.picked >= 0 && !isPick ? 1 : 0                 // the other four
            Behavior on gone { NumberAnimation { duration: 480; easing.type: Easing.InBack } }
            property real lift: back.hovered && root.picked < 0 ? 1 : 0
            Behavior on lift { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
            // fan spot
            readonly property real d: index - (root.hand.length - 1) / 2
            readonly property real sx: (root.width - root.hand.length * root.cw - (root.hand.length - 1) * 7) / 2 + index * (root.cw + 7)
            readonly property real sy: (root.areaH - root.ch) / 2 + d * d * 5 - 8
            readonly property real bob: root.phase === "pick" && root.picked < 0 ? Math.sin(root.tick + index * .9) * 3 : 0
            x: root.lerp(root.lerp(root.dx, sx, p), (root.width - root.fw) / 2, r) + gone * d * 70
            y: root.lerp(root.lerp(root.dy, sy, p), (root.areaH - root.fh) / 2, r) - lift * 16 + bob + gone * 90 - (isPick ? root.wob * (1 - r) * 18 : 0)
            width: root.lerp(root.lerp(root.dw, root.cw, p), root.fw, r); height: root.lerp(root.lerp(root.dh, root.ch, p), root.fh, r)
            // deal: one spin on the way out · pick: a shake that grows, then the flip · reveal: a pop
            rotation: root.lerp(d * 6 * p, 0, r) + (1 - Math.min(1, p)) * -300 + gone * d * 45
                + (isPick && !root.reveal ? Math.sin(root.wob * Math.PI * 8) * 9 * root.wob : 0)
            opacity: 1 - gone; scale: (1 - gone * .4) * (isPick ? 1 + .14 * Math.sin(Math.min(1, root.boom / .22) * Math.PI) : 1)
            z: isPick ? 2 : 1
            transform: Rotation { origin.x: card.width / 2; axis { x: 0; y: 1; z: 0 } angle: card.r * 180 }

            CardBack {
                id: back
                anchors.fill: parent; visible: card.r < .5
                pressable: root.phase === "pick" && root.picked < 0
                selected: hovered && pressable
                onClicked: root.choose(card.index)
            }
            // the face, mirrored once so it reads right after the 180° turn
            UiCandy {
                id: face
                anchors.fill: parent; visible: card.r >= .5
                transform: Scale { origin.x: face.width / 2; xScale: -1 }
                radius: 14; bw: 3; drop: 4; hi: 3; fill: Theme.gSun
                readonly property var rk: root.ranks[card.index]
                readonly property color suitC: rk[1] === "♥" || rk[1] === "♦" ? Theme.berry : Theme.textDeep
                Corner { x: 8; y: 8; rk: face.rk; col: face.suitC }
                Corner { x: face.width - 38; y: face.height - height - 8; rotation: 180; rk: face.rk; col: face.suitC }
                UiText {
                    anchors.centerIn: parent; width: parent.width - 56; height: parent.height - 110
                    horizontalAlignment: Text.AlignHCenter
                    text: card.c ? card.c.text : ""; px: 22; w: 700; color: Theme.textDeep
                    wrapMode: Text.Wrap; maximumLineCount: 6; fontSizeMode: Text.Fit; minimumPixelSize: 13
                }
            }
        }
    }

    // ── bottom row ──
    Item {
        y: root.areaH + 4; width: root.width; height: 48
        UiText {
            x: 10; width: parent.width - btnRow.width - 24; height: parent.height
            text: root.n < 1 ? "Nothing left — all done!"
                : root.phase === "shuffle" ? "Shuffling…" : root.phase === "deal" ? "Dealing…"
                : root.phase === "pick" ? (root.reveal ? root.cheer : root.picked >= 0 ? "Ooh…" : "Pick a card…")
                : root.n + (root.n === 1 ? " card" : " cards") + " in the deck" + (root.seen.length ? " · " + root.seen.length + " sat out" : "")
            fam: "n"; px: 13; w: 800; color: Theme.textSoft
        }
        Row {
            id: btnRow
            anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 8
            UiCandy {
                visible: root.reveal; width: 84; height: 38; radius: 19; bw: 2.5; drop: 3; hi: 2; fill: Theme.gLeaf; pressable: true
                onClicked: root.closed()
                UiText { anchors.centerIn: parent; text: "✓ Done"; px: 14; w: 700; color: Theme.textDeep }
            }
            UiCandy {
                readonly property bool busy: root.phase === "shuffle" || root.phase === "deal"
                width: root.phase === "pick" ? 92 : 120; height: 38; radius: 19; bw: 2.5; drop: busy ? 0 : 3; hi: 0
                fill: root.n < 1 || busy ? Theme.sand : Theme.inkPhone; pressable: root.n >= 1 && !busy
                onClicked: root.shuffle()
                UiText { anchors.centerIn: parent; text: root.phase === "pick" ? "Again" : "SHUFFLE"; px: 14; w: 700
                    color: root.n < 1 || parent.busy ? Theme.textSoft : "#FFFFFF" }
            }
        }
    }

    component Corner: Column {                     // rank + suit in a card corner
        property var rk; property color col
        width: 30
        UiText { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: parent.rk[0]; fam: "t"; px: 20; color: parent.col }
        UiText { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: parent.rk[1]; fam: "n"; px: 18; color: parent.col }
    }
    component CardBack: UiCandy {
        radius: 10; bw: 2.5; drop: 2; hi: 0; fill: Theme.inkPhone
        Rectangle { anchors.fill: parent; anchors.margins: 6; radius: 6; color: "transparent"; border.width: 1.5; border.color: Qt.rgba(1, 1, 1, .35) }
        UiText { anchors.centerIn: parent; text: "✦"; fam: "n"; px: 22; color: Theme.sun }
    }
}
