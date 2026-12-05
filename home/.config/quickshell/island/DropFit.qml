import QtQuick

// Fitness card (bar dumbbell): kcal left (big), weight sticker, kcal / protein bars, saved foods to tap-log
// (+ New: name · kcal · g), today's list with undo, weight + gym note fields, last 7 days, and "Coach" =
// a new Claude chat in kitty with FITNESS-GUIDE.md + today pasted in. Data and writes: SvcFit (the `fit` CLI).
DropCard {
    id: d
    property var svc
    readonly property var fit: svc.fit
    readonly property var s: svc.fit.d               // today, plan, week, habits (fit json)
    property bool adding: false
    property string editing: ""                    // id of the Today row being edited
    width: 380; headerH: 124
    height: headerH + 10 + body.implicitHeight + 16
    Component.onCompleted: fit.start()

    // small input box with a hint; Enter = accepted(text) and clears
    component Field: UiCandy {
        id: fd
        property string hint
        property alias input: ti
        property alias validator: ti.validator
        signal accepted(string text)
        height: 34; radius: 11; bw: 2.5; drop: 0; hi: 0; fill: Theme.cream
        TextInput { id: ti; x: 10; width: parent.width - 20; anchors.verticalCenter: parent.verticalCenter; clip: true
            font.family: Theme.display; font.weight: 600; font.pixelSize: 14; color: Theme.textDeep; selectByMouse: true
            onAccepted: { fd.accepted(text); text = "" } }
        UiText { visible: !ti.text && !ti.activeFocus; x: 10; width: parent.width - 20; anchors.verticalCenter: parent.verticalCenter; text: fd.hint; fam: "n"; px: 12; w: 800; color: Theme.textSoft } // width: a long hint ends in "…" inside the box
    }
    // ── header: kcal left + weight sticker ──
    UiText { x: 24; y: 18; text: "FITNESS · DAY " + d.s.dayN + (d.s.gym.length ? " · GYM ✓" : "") + (d.s.burn ? " · 🔥 " + Math.round(d.s.burn) : ""); fam: "n"; px: 11; w: 900; track: 1.4; color: Theme.textDeep }
    Row {
        x: 22; y: 34; spacing: 6
        // a range, not an exact number: food kcal are estimates (`fit` left_range: ±10%, rounded to 50)
        readonly property bool over: d.s.left[1] < 0
        UiStrokeText { text: parent.over ? -d.s.left[1] + "–" + -d.s.left[0] : Math.max(0, d.s.left[0]) + "–" + d.s.left[1]; px: 38; weight: 700; strokeW: 6; strokeColor: Theme.ink }
        Column { y: 4
            UiStrokeText { text: "kcal"; px: 18; weight: 700; strokeW: 4; strokeColor: Theme.ink }
            UiText { text: parent.parent.over ? "over" : "left"; fam: "n"; px: 12; w: 900; color: Theme.textDeep } }
    }
    UiCandy {
        x: d.width - 112; y: 14; width: 90; height: 90; radius: 45; bw: 3; drop: 3; hi: 0; fill: Theme.gSun; rotation: Theme.tilt(2)
        Column { anchors.centerIn: parent; spacing: -2
            UiText { anchors.horizontalCenter: parent.horizontalCenter; text: d.s.lastKg ? d.s.avgKg.toFixed(1) : "--"; px: 24; w: 700; color: Theme.textDeep }
            UiText { anchors.horizontalCenter: parent.horizontalCenter; text: "kg · 7d"; fam: "n"; px: 10; w: 900; color: Theme.textMuted } }
    }
    UiCandy {
        x: 14; y: 100; width: goT.implicitWidth + 24; height: 30; radius: 11; bw: 2.5; drop: 2; hi: 0; fill: Theme.inkPhone
        UiText { id: goT; anchors.centerIn: parent; fam: "n"; px: 12; w: 900; color: "#FFFFFF"
            text: d.s.lastKg ? "→ " + d.s.plan.goalKg + " kg · " + Math.max(0, d.s.avgKg - d.s.plan.goalKg).toFixed(1) + " to go · " + (d.s.plan.startKg - d.s.avgKg).toFixed(1) + " lost" : "Log your weight below" }
    }
    // Coach: Claude chat with the guide
    UiCandy {
        x: d.width - 98; y: 100; width: 84; height: 30; radius: 11; bw: 2.5; drop: 2; hi: 0; fill: Theme.gGo; pressable: true; rotation: Theme.tilt(4)
        onClicked: d.fit.coach()
        Row { anchors.centerIn: parent; spacing: 5
            Glyph { anchors.verticalCenter: parent.verticalCenter; name: "terminal"; size: 14; stroke: 2.6 }
            UiText { text: "Coach"; px: 13; w: 700 } }
    }

    Column {
        id: body
        x: 16; y: d.headerH + 10; width: d.width - 32; spacing: 12

        FitBar { label: "CALORIES"; value: d.s.kcal; goal: d.s.plan.kcal; unit: ""; tint: Theme.sun }
        FitBar { label: "PROTEIN"; value: d.s.prot; goal: d.s.plan.protein; unit: " g"; tint: Theme.leaf; overOk: true }
        // water: + = 250 ml, − = take the last one back
        Row {
            width: parent.width; spacing: 6
            FitBar { width: parent.width - 2 * 32 - 12; label: "WATER"; value: d.s.water; goal: d.s.plan.waterMl; unit: " ml"; tint: Theme.sea; overOk: true }
            Repeater {
                model: [["−", false], ["+", true]]
                delegate: UiCandy {
                    required property var modelData
                    required property int index
                    y: 6; width: 32; height: 26; radius: 9; bw: 2; drop: 2; hi: 0; fill: index ? Theme.gSea : Theme.paper; pressable: true; rotation: Theme.tilt(5 + index)
                    onClicked: d.fit.water(modelData[1])
                    UiText { anchors.centerIn: parent; text: modelData[0]; px: 16; w: 700 }
                }
            }
        }

        // ── tap to log ──
        Column {
            width: parent.width; spacing: 6
            UiText { text: "TAP TO LOG"; fam: "n"; px: 11; w: 900; track: 1; color: Theme.textMuted }
            Flow {
                width: parent.width; spacing: 6
                Repeater {
                    model: d.s.presets
                    delegate: UiCandy {
                        required property var modelData
                        required property int index
                        width: chip.implicitWidth + 18; height: 30; radius: 10; bw: 2; drop: 2; hi: 0; pressable: true
                        fill: index < 3 ? Theme.gLilac : Theme.paper; rotation: index < 3 ? Theme.tilt(index) : 0
                        onClicked: d.fit.eat(modelData.name)
                        Row { id: chip; anchors.centerIn: parent; spacing: 5
                            UiText { text: modelData.name; px: 13; w: 700 }
                            UiText { text: modelData.kcal; fam: "n"; px: 10; w: 900; color: Theme.textSoft; anchors.verticalCenter: parent.verticalCenter } }
                    }
                }
                UiCandy {
                    width: 62; height: 30; radius: 10; bw: 2; drop: d.adding ? 0 : 2; hi: 0; pressable: true
                    fill: d.adding ? Theme.inkPhone : Theme.gLeaf
                    onClicked: { d.adding = !d.adding; if (d.adding) nName.input.forceActiveFocus() }
                    UiText { anchors.centerIn: parent; text: d.adding ? "Close" : "+ New"; px: 13; w: 700; color: d.adding ? "#FFFFFF" : Theme.text }
                }
            }
            // new food: name · kcal · protein, Enter in any box (or ✓) logs + saves it
            Row {
                visible: d.adding; spacing: 6
                function save() {
                    if (!nName.input.text.trim()) return
                    // no kcal = name only: the coach fills it in
                    if (nKcal.input.text) d.fit.eat(nName.input.text, nKcal.input.text, nProt.input.text || "0"); else d.fit.eat(nName.input.text)
                    nName.input.text = nKcal.input.text = nProt.input.text = ""; d.adding = false
                }
                Field { id: nName; width: body.width - 2 * 66 - 40 - 18; hint: "Food (kcal optional)"; onAccepted: parent.save() }
                Field { id: nKcal; width: 66; hint: "kcal"; onAccepted: parent.save(); validator: IntValidator { bottom: 0; top: 5000 } }
                Field { id: nProt; width: 66; hint: "prot g"; onAccepted: parent.save(); validator: IntValidator { bottom: 0; top: 500 } }
                UiCandy { width: 40; height: 34; radius: 11; bw: 2.5; drop: 2; hi: 0; fill: Theme.gGo; pressable: true; onClicked: parent.save()
                    Glyph { anchors.centerIn: parent; name: "check"; size: 16; stroke: 3 } }
            }
        }

        // ── today ──
        Column {
            width: parent.width; spacing: 4
            Item { width: parent.width; height: 26
                UiText { anchors.verticalCenter: parent.verticalCenter; text: "TODAY · " + d.s.today.length + " ITEMS" + (d.s.waiting ? " · " + d.s.waiting + " FOR COACH" : ""); fam: "n"; px: 11; w: 900; track: 1; color: Theme.textMuted }
                UiCandy { visible: d.s.today.length > 0; anchors.right: parent.right; width: 66; height: 26; radius: 9; bw: 2; drop: 2; hi: 0; fill: Theme.paper; pressable: true
                    onClicked: d.fit.undo()
                    Row { anchors.centerIn: parent; spacing: 4
                        Glyph { anchors.verticalCenter: parent.verticalCenter; name: "undo"; size: 12; stroke: 2.6 }
                        UiText { text: "Undo"; px: 12; w: 700 } } } }
            Flickable {
                width: parent.width; height: Math.min(150, list.implicitHeight); contentHeight: list.implicitHeight
                clip: true; boundsBehavior: Flickable.StopAtBounds
                contentY: Math.max(0, contentHeight - height)          // newest at the bottom, in view
                Column {
                    id: list
                    width: parent.width; spacing: 3
                    UiText { visible: !d.s.today.length; text: "Nothing yet. Tap a food above. Click a row to edit it."; fam: "n"; px: 12; w: 800; color: Theme.textSoft }
                    Repeater {
                        model: d.s.today
                        // click a row = edit it in place (time · name · kcal · g), ✓ saves, trash deletes
                        delegate: Item {
                            id: row
                            required property var modelData
                            required property int index
                            readonly property bool open: d.editing === modelData.id
                            width: list.width; height: open ? 38 : 26
                            function save() {
                                const t = eTime.input.text.trim(), c = {}
                                if (/^\d{1,2}:\d{2}$/.test(t)) c.time = t.padStart(5, "0")
                                if (eName.input.text.trim()) c.name = eName.input.text.trim()
                                if (eKcal.input.text !== "") c.kcal = eKcal.input.text
                                if (eProt.input.text !== "") c.prot = eProt.input.text
                                d.fit.edit(modelData.id, c); d.editing = ""
                            }
                            Rectangle {
                                visible: !row.open; anchors.fill: parent; radius: 8; color: rowMa.containsMouse ? Theme.sand : row.index % 2 ? "transparent" : Theme.cream
                                UiText { x: 8; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.time; fam: "n"; px: 11; w: 900; color: Theme.textSoft }
                                UiText { x: 56; width: parent.width - 56 - 120; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.name; px: 13; w: 600 }
                                UiText { anchors.right: parent.right; anchors.rightMargin: 62; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.est ? "? kcal" : Math.round(row.modelData.kcal) + " kcal"; fam: "n"; px: 11; w: 900; color: row.modelData.est ? Theme.berry : Theme.text }
                                UiText { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.est ? "? g" : Math.round(row.modelData.prot) + " g"; fam: "n"; px: 11; w: 900; color: row.modelData.est ? Theme.berry : Theme.leafDeep }
                                MouseArea { id: rowMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: d.editing = row.modelData.id }
                            }
                            Row {
                                visible: row.open; spacing: 4; y: 2
                                onVisibleChanged: if (visible) {
                                    eTime.input.text = row.modelData.time; eName.input.text = row.modelData.name
                                    eKcal.input.text = Math.round(row.modelData.kcal); eProt.input.text = Math.round(row.modelData.prot); eName.input.forceActiveFocus()
                                }
                                Field { id: eTime; width: 52; hint: "time"; onAccepted: row.save() }
                                Field { id: eName; width: list.width - 52 - 52 - 44 - 2 * 30 - 5 * 4; hint: "food"; onAccepted: row.save() }
                                Field { id: eKcal; width: 52; hint: "kcal"; onAccepted: row.save(); validator: IntValidator { bottom: 0; top: 5000 } }
                                Field { id: eProt; width: 44; hint: "g"; onAccepted: row.save(); validator: IntValidator { bottom: 0; top: 500 } }
                                UiCandy { width: 30; height: 34; radius: 10; bw: 2; drop: 2; hi: 0; fill: Theme.gGo; pressable: true; onClicked: row.save()
                                    Glyph { anchors.centerIn: parent; name: "check"; size: 14; stroke: 3 } }
                                UiCandy { width: 30; height: 34; radius: 10; bw: 2; drop: 2; hi: 0; fill: Theme.pinkSoft; pressable: true
                                    onClicked: { d.fit.remove(row.modelData.id); d.editing = "" }
                                    Glyph { anchors.centerIn: parent; name: "trash"; size: 13; stroke: 2.6 } }
                            }
                        }
                    }
                }
            }
        }

        // ── weight + gym ──
        Row {
            spacing: 6
            Field { width: 110; hint: "Weight kg"; onAccepted: t => d.fit.weigh(t); validator: DoubleValidator { bottom: 20; top: 300; decimals: 1 } }
            Field { width: body.width - 116; hint: d.s.gym.length ? "Gym ✓ " + d.s.gym.length + " logged · add: bench 60x5x3 ↵" : "Gym: bench 60x5x3 · treadmill 20 min ↵"; onAccepted: t => d.fit.gym(t) }
        }

        // ── last 7 days: kcal bar (line = target), protein ✓, weight, gym dot ──
        Row {
            width: parent.width; spacing: 4
            Repeater {
                model: d.s.week
                delegate: Column {
                    required property var modelData
                    readonly property bool now: modelData.d === d.s.day
                    width: (body.width - 24) / 7; spacing: 2
                    Item { width: parent.width; height: 44
                        Rectangle { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: 18; radius: 5
                            height: Math.max(3, 44 * Math.min(1, modelData.kcal / (modelData.target * 1.3)))
                            color: modelData.kcal > modelData.target ? Theme.berry : modelData.prot >= d.s.plan.protein * 0.9 ? Theme.leaf : Theme.sun
                            border.width: modelData.kcal ? 2 : 0; border.color: Theme.ink; opacity: modelData.kcal ? 1 : 0.4 }
                        Rectangle { y: 44 - 44 / 1.3; width: parent.width; height: 1.5; color: Theme.ink; opacity: 0.35 }
                        Rectangle { visible: modelData.gym; x: parent.width - 9; y: 0; width: 8; height: 8; radius: 4; color: Theme.sea; border.width: 1.5; border.color: Theme.ink } }
                    UiText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; fam: "n"; px: 10; w: 900; color: now ? Theme.textDeep : Theme.textSoft }
                    UiText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.kg ? modelData.kg.toFixed(1) : "·"; fam: "n"; px: 9.5; w: 800; color: Theme.textMuted }
                }
            }
        }

        // ── habits (7 days) + the coach's note (plan.json, the coach chat keeps it fresh) ──
        UiCandy {
            id: hab
            width: parent.width; height: habitsCol.implicitHeight + 16; radius: 14; bw: 2.5; drop: 3; hi: 0; fill: Theme.inkPhone; rotation: Theme.tilt(1) * 0.4
            readonly property var h: d.s.habits
            Column {
                id: habitsCol
                x: 12; y: 8; width: parent.width - 24; spacing: 3
                UiText { width: parent.width; color: "#FFFFFF"; fam: "n"; px: 11.5; w: 900
                    text: "Streak " + (hab.h.streak || 0) + " · on target " + (hab.h.onKcal || 0) + "/" + (hab.h.logged || 0)
                          + " · protein " + (hab.h.onProt || 0) + "/" + (hab.h.logged || 0) }
                UiText { width: parent.width; color: Theme.sun; fam: "n"; px: 11.5; w: 900
                    text: "Sugary " + (hab.h.sugar || 0) + " · snacks " + (hab.h.snack || 0) + " · late " + (hab.h.late || 0)
                          + (hab.h.weekChange != null ? " · " + (hab.h.weekChange > 0 ? "+" : "") + hab.h.weekChange + " kg/wk" : "") }
                UiText { visible: !!d.s.plan.note; width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 3; color: "#FFFFFF"; px: 12.5; w: 600
                    text: "💬 " + d.s.plan.note }
            }
        }
    }
}
