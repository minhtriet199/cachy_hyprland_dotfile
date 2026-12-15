import QtQuick
import Quickshell

// Fitness card (bar dumbbell), the same three tabs as the phone app. Header: kcal left (big), weight sticker, "Coach" =
// a new Claude chat in kitty with FITNESS-GUIDE.md + today pasted in.
//   Food = bars, search + tap to log, today's list · Gym = where the loop is, each exercise with its goal, log in place
//   Week = weigh-in, last 7 days, habits, the coach's last report, every lift
// Data, writes and all maths: SvcFit (the `fit` CLI).
DropCard {
    id: d
    property var svc
    readonly property var fit: svc.fit
    readonly property var s: svc.fit.d               // today, plan, week, habits (fit json)
    property string tab: "food"                    // food · gym · week
    width: 380; headerH: 124
    height: headerH + 10 + body.implicitHeight + 16
    Component.onCompleted: fit.start()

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

        Row {
            width: parent.width; spacing: 6
            Repeater {
                model: [["food", "Food"], ["gym", "Gym"], ["week", "Week"]]
                delegate: UiCandy {
                    id: tb
                    required property var modelData
                    readonly property bool on: d.tab === modelData[0]
                    width: (body.width - 12 - 40) / 3; height: 32; radius: 11; bw: 2; drop: on ? 0 : 2; hi: 0; fill: on ? Theme.inkPhone : Theme.paper; pressable: true
                    onClicked: d.tab = modelData[0]
                    UiText { anchors.centerIn: parent; text: tb.modelData[1]; px: 14; w: 700; color: tb.on ? "#FFFFFF" : Theme.text }
                }
            }
            // pin: this tab (Food or Gym) as a card on the desktop, and off again (DeskWidget)
            UiCandy {
                readonly property bool pinned: !!Prefs.desk[d.tab]
                opacity: d.tab === "week" ? 0.35 : 1; width: 34; height: 32; radius: 11; bw: 2; drop: pinned ? 0 : 2; hi: 0
                fill: pinned ? Theme.gSun : Theme.paper; pressable: d.tab !== "week"; rotation: Theme.tilt(7)
                onClicked: { const o = Object.assign({}, Prefs.desk); if (pinned) delete o[d.tab]; else o[d.tab] = { screen: d.QsWindow.window.screen.name }; Prefs.set("desk", o) }
                Glyph { anchors.centerIn: parent; name: "pin"; size: 14; stroke: 2.6 }
            }
        }
        Loader { width: parent.width; sourceComponent: ({ food: cFood, gym: cGym, week: cWeek })[d.tab] }
    }

    // ── Food ──
    Component { id: cFood; FitFood { s: d.s; fit: d.fit } }

    // ── Gym ──
    Component { id: cGym; FitGym { plan: d.s.gymPlan; fit: d.fit; notes: d.s.gym } }

    // ── Week ──
    Component { id: cWeek; Column {
        spacing: 12
        FitField { width: parent.width; hint: "Weight today, kg ↵"; onAccepted: t => d.fit.weigh(t); validator: DoubleValidator { bottom: 20; top: 300; decimals: 1 } }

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

        // ── the coach's last report ──
        Column {
            id: rep
            readonly property var r: d.s.report
            visible: !!r.summary; width: parent.width; spacing: 4
            UiText { text: "COACH · " + String(rep.r.period).toUpperCase() + " TO " + rep.r.to; fam: "n"; px: 11; w: 900; track: 1; color: Theme.textMuted }
            UiText { width: parent.width; wrapMode: Text.Wrap; text: rep.r.summary; fam: "n"; px: 12.5; w: 800; maximumLineCount: 5 }
            Repeater { model: (rep.r.next || []).slice(0, 3)
                delegate: UiText { required property string modelData; width: rep.width; wrapMode: Text.Wrap; maximumLineCount: 2; text: "→ " + modelData; fam: "n"; px: 12; w: 800; color: Theme.leafDeep } }
        }

        // ── every lift: last day's best set, and what it gained since the first time ──
        Column {
            visible: d.s.lifts.length > 0; width: parent.width; spacing: 3
            UiText { text: "LIFTS · SINCE YOU STARTED"; fam: "n"; px: 11; w: 900; track: 1; color: Theme.textMuted }
            Flickable {
                width: parent.width; height: Math.min(156, lifts.implicitHeight); contentHeight: lifts.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
                Column { id: lifts; width: parent.width
                    Repeater { model: d.s.lifts
                        delegate: Rectangle { id: lr; required property var modelData; required property int index
                            readonly property var m: modelData
                            width: lifts.width; height: 26; radius: 8; color: index % 2 ? "transparent" : Theme.cream
                            UiText { x: 8; width: parent.width - 16 - 172; anchors.verticalCenter: parent.verticalCenter; text: lr.m.name; px: 13; w: 600 }
                            UiText { anchors.right: parent.right; anchors.rightMargin: 74; anchors.verticalCenter: parent.verticalCenter; text: (lr.m.kg ? lr.m.kg + " kg × " : "") + lr.m.reps + (lr.m.kg ? "" : " reps"); fam: "n"; px: 11.5; w: 900 }
                            UiText { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; fam: "n"; px: 11.5; w: 900
                                readonly property real up: lr.m.upKg || lr.m.upReps
                                text: lr.m.times < 2 ? "first" : !up ? "same" : (up > 0 ? "+" : "") + up + (lr.m.upKg ? " kg" : " reps"); color: up > 0 ? Theme.leafDeep : Theme.textSoft } } } }
            }
        }
    } }
}
