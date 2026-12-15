import QtQuick

// Fitness card, Gym tab: the training loop with today's place in it, any template (the loop only suggests), and its
// exercises: last time, the goal, and boxes to log it (kg · reps · sets, filled with the goal). Goals: `fit` gym_card.
// An exercise with alternatives ("or") shows them as chips: a tap swaps the row to that one, with its own goal.
Column {
    id: g
    property var plan                              // { loop, at, done, now, routines }
    property var fit
    property var notes: []                         // what's logged today, in words
    property bool compact: false                   // desktop widget: the loop's workout only, no template picker / extra field
    property string pick: ""                       // template looked at; "" = the loop's
    property string open: ""                       // exercise being logged
    readonly property var cur: plan.routines.find(r => r.id === (pick || plan.now)) || null
    function cap(s) { return s.charAt(0).toUpperCase() + s.slice(1) }
    spacing: 10

    UiText { visible: g.plan.at >= 0; width: parent.width; wrapMode: Text.Wrap; px: 14; w: 700; color: Theme.textDeep
        text: g.plan.done ? "Done today: " + g.plan.loop[g.plan.at] + " ✓" : g.plan.now === "rest" ? "Rest day. Want to train anyway? Pick one." : "Up next: " + g.plan.loop[g.plan.at] }
    // the loop, today's step filled
    Flow {
        visible: g.plan.loop.length > 0; width: parent.width; spacing: 5
        Repeater { model: g.plan.loop
            delegate: Row { id: st; required property string modelData; required property int index; spacing: 5
                Rectangle { width: sn.implicitWidth + 14; height: 20; radius: 10; color: st.index === g.plan.at ? Theme.sun : "transparent"; border.width: 1.5; border.color: st.index === g.plan.at ? Theme.ink : Theme.sand
                    UiText { id: sn; anchors.centerIn: parent; text: st.modelData; fam: "n"; px: 10.5; w: 900; color: st.index === g.plan.at ? "#3E3226" : Theme.textSoft } }
                UiText { visible: st.index < g.plan.loop.length - 1; height: 20; text: "›"; fam: "n"; px: 12; w: 900; color: Theme.textSoft } } }
    }
    // templates
    Flow {
        visible: !g.compact; width: parent.width; spacing: 6
        Repeater { model: g.plan.routines
            delegate: UiCandy { id: rb; required property var modelData; readonly property bool on: !!g.cur && g.cur.id === modelData.id
                width: rn.implicitWidth + 20; height: 28; radius: 10; bw: 2; drop: on ? 0 : 2; hi: 0; fill: on ? Theme.inkPhone : Theme.gLilac; pressable: true
                onClicked: { g.pick = modelData.id; g.open = "" }
                UiText { id: rn; anchors.centerIn: parent; text: rb.modelData.name; px: 13; w: 700; color: rb.on ? "#FFFFFF" : Theme.text } } }
    }
    UiText { visible: !g.plan.routines.length && !g.compact; width: parent.width; wrapMode: Text.Wrap; text: "No templates yet. Make them in the phone app: Fitness › Gym."; fam: "n"; px: 12; w: 800; color: Theme.textSoft }

    Column {
        width: parent.width; spacing: 5
        Repeater {
            model: g.cur ? g.cur.items : []
            delegate: UiCandy {
                id: ex
                required property var modelData
                property var alt: null                         // an "or" exercise picked instead
                readonly property var m: alt || modelData
                readonly property var others: alt ? [modelData].concat((modelData.or || []).filter(o => o.name !== alt.name)) : modelData.or || []
                readonly property bool cardio: !m.sets
                readonly property bool isOpen: g.open === m.name
                readonly property int rowH: others.length ? 66 : 44
                width: g.width; height: rowH + (isOpen ? 42 : 0); radius: 12; bw: 2; drop: 0; hi: 0; fill: m.done ? Theme.gLeaf : Theme.cream; pressable: true
                onClicked: g.open = isOpen ? "" : m.name
                function save() {
                    if (cardio) g.fit.run(["cardio", m.name, kg.input.text || String(m.min || 20)]);
                    else { const r = parseInt(reps.input.text), n = parseInt(sets.input.text); if (!(r > 0) || !(n > 0)) return
                        g.fit.run(["lift", m.name, (parseFloat(kg.input.text.replace(",", ".")) || 0) + "x" + r + "x" + n]) }
                    g.open = "";
                }
                UiText { x: 10; y: 5; width: parent.width - 20 - goalT.implicitWidth - 8; text: g.cap(ex.m.name); px: 13.5; w: 700 }
                UiText { x: 10; y: 23; width: parent.width - 20; fam: "n"; px: 11; w: 800; color: Theme.textSoft
                    text: ex.m.done ? "Today " + ex.m.done : ex.cardio ? "" : ex.m.last ? "Last " + ex.m.last : "First time" }
                UiText { id: goalT; anchors.right: parent.right; anchors.rightMargin: 10; y: 5; fam: "n"; px: 12.5; w: 900; color: Theme.leafDeep
                    text: ex.m.done ? "✓" : ex.cardio ? (ex.m.min || 20) + " min" : (ex.m.kg ? ex.m.kg + " kg × " : "") + ex.m.reps + (ex.m.kg ? "" : " reps") }
                Flow {
                    visible: ex.others.length > 0; x: 8; y: 42; width: parent.width - 16; height: 20; spacing: 5; clip: true
                    Repeater { model: ex.others
                        delegate: UiCandy { id: oc; required property var modelData
                            width: Math.min(on.implicitWidth + 16, ex.width - 16); height: 20; radius: 10; bw: 1.5; drop: 0; hi: 0; fill: Theme.gLilac; pressable: true
                            onClicked: { ex.alt = oc.modelData === ex.modelData ? null : oc.modelData; g.open = "" }
                            UiText { id: on; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 16); elide: Text.ElideRight
                                text: "⇄ or " + oc.modelData.name; fam: "n"; px: 10.5; w: 900; color: Theme.text } } }
                }
                Row {
                    visible: ex.isOpen; x: 8; y: ex.rowH; spacing: 5
                    onVisibleChanged: if (visible) { kg.input.text = ex.cardio ? ex.m.min || 20 : ex.m.kg || ""; reps.input.text = ex.m.reps || ""; sets.input.text = ex.m.sets || ""; kg.input.forceActiveFocus(); kg.input.selectAll() }
                    component Unit: UiText { height: 34; fam: "n"; px: 11; w: 900; color: Theme.textMuted }
                    FitField { id: kg; width: 58; onAccepted: ex.save(); }
                    Unit { text: ex.cardio ? "min" : "kg" }
                    FitField { id: reps; visible: !ex.cardio; width: 42; onAccepted: ex.save(); validator: IntValidator { bottom: 1; top: 200 } }
                    Unit { visible: !ex.cardio; text: "reps" }
                    FitField { id: sets; visible: !ex.cardio; width: 36; onAccepted: ex.save(); validator: IntValidator { bottom: 1; top: 20 } }
                    Unit { visible: !ex.cardio; text: "sets" }
                    UiCandy { width: 34; height: 34; radius: 10; bw: 2; drop: 2; hi: 0; fill: Theme.gGo; pressable: true; onClicked: ex.save()
                        Glyph { anchors.centerIn: parent; name: "check"; size: 14; stroke: 3 } }
                    UiCandy { visible: !!ex.m.done; width: 34; height: 34; radius: 10; bw: 2; drop: 2; hi: 0; fill: Theme.pinkSoft; pressable: true   // take today's out again
                        onClicked: { g.fit.run(["unlift", ex.m.name]); g.open = "" }
                        Glyph { anchors.centerIn: parent; name: "trash"; size: 13; stroke: 2.6 } }
                }
            }
        }
    }
    FitField { visible: !g.compact; width: parent.width; hint: "Anything else: treadmill 20 min · moving boxes ↵"; onAccepted: t => g.fit.gym(t) }
    Repeater { model: g.compact ? [] : g.notes
        delegate: UiText { required property string modelData; width: g.width; wrapMode: Text.Wrap; maximumLineCount: 3; text: "🏋 " + modelData; fam: "n"; px: 11.5; w: 800; color: Theme.textMuted } }
}
