import QtQuick

// Calendar side panel: one day's fitness (the day open in DropCalendar). What you ate, kcal / protein / water against
// that day's targets, gym notes, weigh-in, the coach's note for the day. Data: Services.fit.dayD (`fit json DAY`).
DropCard {
    id: p
    property var fit
    readonly property var s: fit.dayD
    readonly property bool empty: !s || (!s.today.length && !s.gym.length && !s.weight)
    width: 280; headerH: 100
    height: headerH + 10 + body.implicitHeight + 16

    UiText { x: 22; y: 18; text: "FITNESS" + (p.s && p.s.gym.length ? " · GYM ✓" : "") + (p.s && p.s.burn ? " · 🔥 ~" + Math.round(p.s.burn) : ""); fam: "n"; px: 11; w: 900; track: 1.4; color: Theme.textDeep }
    Row {
        x: 20; y: 34; spacing: 6
        UiStrokeText { text: p.s ? Math.round(p.s.kcal) : "--"; px: 40; weight: 700; strokeW: 6; strokeColor: Theme.ink }
        Column { y: 6
            UiStrokeText { text: "kcal"; px: 16; weight: 700; strokeW: 4; strokeColor: Theme.ink }
            UiText { text: p.s ? Math.round(p.s.prot) + " g protein" : ""; fam: "n"; px: 11; w: 900; color: Theme.textDeep } }
    }
    UiCandy {
        visible: !!(p.s && p.s.weight); x: p.width - 82; y: 18; width: 62; height: 62; radius: 31; bw: 2.5; drop: 3; hi: 0; fill: Theme.gSun; rotation: Theme.tilt(3)
        Column { anchors.centerIn: parent; spacing: -3
            UiText { anchors.horizontalCenter: parent.horizontalCenter; text: p.s && p.s.weight ? p.s.weight.toFixed(1) : ""; px: 17; w: 700; color: Theme.textDeep }
            UiText { anchors.horizontalCenter: parent.horizontalCenter; text: "kg"; fam: "n"; px: 9; w: 900; color: Theme.textMuted } }
    }

    Column {
        id: body
        x: 16; y: p.headerH + 10; width: p.width - 32; spacing: 10
        UiText { visible: !p.s; text: "Loading…"; fam: "n"; px: 12; w: 800; color: Theme.textSoft }
        UiText { visible: !!p.s && p.empty; width: parent.width; wrapMode: Text.WordWrap; text: "Nothing logged this day."; fam: "n"; px: 12; w: 800; color: Theme.textSoft }
        Column {
            visible: !!p.s && !p.empty; width: parent.width; spacing: 8
            FitBar { label: "CALORIES"; value: p.s ? p.s.kcal : 0; goal: p.s ? p.s.plan.kcal : 1; tint: Theme.sun }
            FitBar { label: "PROTEIN"; value: p.s ? p.s.prot : 0; goal: p.s ? p.s.plan.protein : 1; unit: " g"; tint: Theme.leaf; overOk: true }
            FitBar { visible: !!(p.s && p.s.water); label: "WATER"; value: p.s ? p.s.water : 0; goal: p.s ? p.s.plan.waterMl : 1; unit: " ml"; tint: Theme.sea; overOk: true }
        }
        // what you ate, then the gym notes
        Column {
            width: parent.width; spacing: 3
            Repeater {
                model: p.s ? p.s.today : []
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: parent.width; height: 24; radius: 7; color: index % 2 ? "transparent" : Theme.cream
                    UiText { x: 6; anchors.verticalCenter: parent.verticalCenter; text: modelData.time; fam: "n"; px: 10.5; w: 900; color: Theme.textSoft }
                    UiText { x: 48; width: parent.width - 48 - 100; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; px: 12.5; w: 600 }
                    UiText { anchors.right: parent.right; anchors.rightMargin: 44; anchors.verticalCenter: parent.verticalCenter; text: modelData.est ? "?" : Math.round(modelData.kcal); fam: "n"; px: 11; w: 900; color: modelData.est ? Theme.berry : Theme.text }
                    UiText { anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; text: modelData.est ? "? g" : Math.round(modelData.prot) + " g"; fam: "n"; px: 11; w: 900; color: modelData.est ? Theme.berry : Theme.leafDeep }
                }
            }
            Repeater {
                model: p.s ? p.s.gym : []
                delegate: UiCandy {
                    required property string modelData
                    width: parent.width; height: gt.implicitHeight + 12; radius: 9; bw: 2; drop: 0; hi: 0; fill: Theme.gLeaf
                    UiText { id: gt; x: 8; y: 6; width: parent.width - 16; wrapMode: Text.WordWrap; text: "🏋 " + modelData; px: 12.5; w: 600 }
                }
            }
        }
        UiText { visible: !!(p.s && p.s.plan.note && p.s.plan.days && p.s.plan.days[p.s.day]); width: parent.width; wrapMode: Text.WordWrap
            text: p.s ? "💬 " + p.s.plan.note : ""; fam: "n"; px: 11.5; w: 800; color: Theme.textMuted }
    }
}
