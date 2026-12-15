import QtQuick

// Fitness, Food tab (DropFit card and the desktop widget): kcal / protein / water bars, search + tap a food to log it,
// a new food, and (not compact) today's list, each row editable in place. Data and writes: SvcFit (`fit` CLI).
Column {
    id: f
    property var s                                 // fit json
    property var fit                               // SvcFit
    property bool compact: false                   // desktop widget: no today list, fewer food chips
    property bool adding: false                    // the new-food row is open
    property string editing: ""                    // id of the Today row being edited
    spacing: 12
    // widget: the card's big number (kcal left, a range: `fit` left_range)
    Row {
        visible: f.compact; spacing: 6
        readonly property bool over: f.s.left[1] < 0
        UiStrokeText { text: parent.over ? -f.s.left[1] + "–" + -f.s.left[0] : Math.max(0, f.s.left[0]) + "–" + f.s.left[1]; px: 30; weight: 700; strokeW: 5; strokeColor: Theme.ink }
        UiText { anchors.bottom: parent.bottom; anchors.bottomMargin: 4; text: parent.over ? "kcal over" : "kcal left"; fam: "n"; px: 12; w: 900; color: Theme.textDeep }
    }
    FitBar { label: "CALORIES"; value: f.s.kcal; goal: f.s.plan.kcal; unit: ""; tint: Theme.sun }
    FitBar { label: "PROTEIN"; value: f.s.prot; goal: f.s.plan.protein; unit: " g"; tint: Theme.leaf; overOk: true }
    // water: + = 250 ml, − = take the last one back
    Row {
        width: parent.width; spacing: 6
        FitBar { width: parent.width - 2 * 32 - 12; label: "WATER"; value: f.s.water; goal: f.s.plan.waterMl; unit: " ml"; tint: Theme.sea; overOk: true }
        Repeater {
            model: [["−", false], ["+", true]]
            delegate: UiCandy {
                required property var modelData
                required property int index
                y: 6; width: 32; height: 26; radius: 9; bw: 2; drop: 2; hi: 0; fill: index ? Theme.gSea : Theme.paper; pressable: true; rotation: Theme.tilt(5 + index)
                onClicked: f.fit.water(modelData[1])
                UiText { anchors.centerIn: parent; text: modelData[0]; px: 16; w: 700 }
            }
        }
    }

    FitBar { visible: f.s.steps > 0; label: "STEPS"; value: f.s.steps; goal: f.s.plan.steps || 8000; unit: ""; tint: Theme.lilac; overOk: true }

    // ── tap to log ──
    Column {
        width: parent.width; spacing: 6
        FitField { id: find; width: parent.width; hint: "Search your " + f.s.presets.length + " foods · Enter logs the first"
            onAccepted: t => { if (t.trim() && found.length) f.fit.eat(found[0].name) }
            readonly property string q: input.text.trim().toLowerCase().replace(/\s+/g, "-")
            readonly property var found: q ? f.s.presets.filter(x => x.name.includes(q)).slice(0, 8) : [] }
        Flow {
            width: parent.width; spacing: 6
            Repeater {
                model: find.q ? find.found : f.s.presets.slice(0, f.compact ? 5 : 8)
                delegate: UiCandy {
                    required property var modelData
                    required property int index
                    width: chip.implicitWidth + 18; height: 30; radius: 10; bw: 2; drop: 2; hi: 0; pressable: true
                    fill: index < 3 ? Theme.gLilac : Theme.paper; rotation: index < 3 ? Theme.tilt(index) : 0
                    onClicked: f.fit.eat(modelData.name)
                    Row { id: chip; anchors.centerIn: parent; spacing: 5
                        UiText { text: modelData.name; px: 13; w: 700; width: Math.min(implicitWidth, 250) }
                        UiText { text: modelData.kcal; fam: "n"; px: 10; w: 900; color: Theme.textSoft; anchors.verticalCenter: parent.verticalCenter } }
                }
            }
            UiCandy {
                width: 62; height: 30; radius: 10; bw: 2; drop: f.adding ? 0 : 2; hi: 0; pressable: true
                fill: f.adding ? Theme.inkPhone : Theme.gLeaf
                onClicked: { f.adding = !f.adding; if (f.adding) nName.input.forceActiveFocus() }
                UiText { anchors.centerIn: parent; text: f.adding ? "Close" : "+ New"; px: 13; w: 700; color: f.adding ? "#FFFFFF" : Theme.text }
            }
        }
        // new food: name · kcal · protein, Enter in any box (or ✓) logs + saves it
        Row {
            visible: f.adding; spacing: 6
            function save() {
                if (!nName.input.text.trim()) return
                // no kcal = name only: the coach fills it in
                if (nKcal.input.text) f.fit.eat(nName.input.text, nKcal.input.text, nProt.input.text || "0"); else f.fit.eat(nName.input.text)
                nName.input.text = nKcal.input.text = nProt.input.text = ""; f.adding = false
            }
            FitField { id: nName; width: f.width - 2 * 66 - 40 - 18; hint: "Food (kcal optional)"; onAccepted: parent.save() }
            FitField { id: nKcal; width: 66; hint: "kcal"; onAccepted: parent.save(); validator: IntValidator { bottom: 0; top: 5000 } }
            FitField { id: nProt; width: 66; hint: "prot g"; onAccepted: parent.save(); validator: IntValidator { bottom: 0; top: 500 } }
            UiCandy { width: 40; height: 34; radius: 11; bw: 2.5; drop: 2; hi: 0; fill: Theme.gGo; pressable: true; onClicked: parent.save()
                Glyph { anchors.centerIn: parent; name: "check"; size: 16; stroke: 3 } }
        }
    }

    // ── today ──
    Column {
        visible: !f.compact; width: parent.width; spacing: 4
        Item { width: parent.width; height: 26
            UiText { anchors.verticalCenter: parent.verticalCenter; text: "TODAY · " + f.s.today.length + " ITEMS" + (f.s.waiting ? " · " + f.s.waiting + " FOR COACH" : ""); fam: "n"; px: 11; w: 900; track: 1; color: Theme.textMuted }
            UiCandy { visible: f.s.today.length > 0; anchors.right: parent.right; width: 66; height: 26; radius: 9; bw: 2; drop: 2; hi: 0; fill: Theme.paper; pressable: true
                onClicked: f.fit.undo()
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
                UiText { visible: !f.s.today.length; text: "Nothing yet. Tap a food above. Click a row to edit it."; fam: "n"; px: 12; w: 800; color: Theme.textSoft }
                Repeater {
                    model: f.s.today
                    // click a row = edit it in place (time · name · kcal · g), ✓ saves, trash deletes
                    delegate: Item {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool open: f.editing === modelData.id
                        width: list.width; height: open ? 38 : 26
                        function save() {
                            const t = eTime.input.text.trim(), c = {}
                            if (/^\d{1,2}:\d{2}$/.test(t)) c.time = t.padStart(5, "0")
                            if (eName.input.text.trim()) c.name = eName.input.text.trim()
                            if (eKcal.input.text !== "") c.kcal = eKcal.input.text
                            if (eProt.input.text !== "") c.prot = eProt.input.text
                            f.fit.edit(modelData.id, c); f.editing = ""
                        }
                        Rectangle {
                            visible: !row.open; anchors.fill: parent; radius: 8; color: rowMa.containsMouse ? Theme.sand : row.index % 2 ? "transparent" : Theme.cream
                            UiText { x: 8; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.time; fam: "n"; px: 11; w: 900; color: Theme.textSoft }
                            UiText { x: 56; width: parent.width - 56 - 120; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.name; px: 13; w: 600 }
                            UiText { anchors.right: parent.right; anchors.rightMargin: 62; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.est ? "? kcal" : Math.round(row.modelData.kcal) + " kcal"; fam: "n"; px: 11; w: 900; color: row.modelData.est ? Theme.berry : Theme.text }
                            UiText { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.est ? "? g" : Math.round(row.modelData.prot) + " g"; fam: "n"; px: 11; w: 900; color: row.modelData.est ? Theme.berry : Theme.leafDeep }
                            MouseArea { id: rowMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.editing = row.modelData.id }
                        }
                        Row {
                            visible: row.open; spacing: 4; y: 2
                            onVisibleChanged: if (visible) {
                                eTime.input.text = row.modelData.time; eName.input.text = row.modelData.name
                                eKcal.input.text = Math.round(row.modelData.kcal); eProt.input.text = Math.round(row.modelData.prot); eName.input.forceActiveFocus()
                            }
                            FitField { id: eTime; width: 52; hint: "time"; onAccepted: row.save() }
                            FitField { id: eName; width: list.width - 52 - 52 - 44 - 2 * 30 - 5 * 4; hint: "food"; onAccepted: row.save() }
                            FitField { id: eKcal; width: 52; hint: "kcal"; onAccepted: row.save(); validator: IntValidator { bottom: 0; top: 5000 } }
                            FitField { id: eProt; width: 44; hint: "g"; onAccepted: row.save(); validator: IntValidator { bottom: 0; top: 500 } }
                            UiCandy { width: 30; height: 34; radius: 10; bw: 2; drop: 2; hi: 0; fill: Theme.gGo; pressable: true; onClicked: row.save()
                                Glyph { anchors.centerIn: parent; name: "check"; size: 14; stroke: 3 } }
                            UiCandy { width: 30; height: 34; radius: 10; bw: 2; drop: 2; hi: 0; fill: Theme.pinkSoft; pressable: true
                                onClicked: { f.fit.remove(row.modelData.id); f.editing = "" }
                                Glyph { anchors.centerIn: parent; name: "trash"; size: 13; stroke: 2.6 } }
                        }
                    }
                }
            }
        }
    }
}
