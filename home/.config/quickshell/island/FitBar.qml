import QtQuick

// One fitness progress bar: label, value / goal, sand track with an ink border (DropFit card, FitDay panel).
// Past the goal it turns berry, unless over is fine (protein, water).
Column {
    property string label
    property real value
    property real goal
    property string unit
    property color tint
    property bool overOk: false
    spacing: 4; width: parent ? parent.width : 0
    Item { width: parent.width; height: 16
        UiText { text: label; fam: "n"; px: 11; w: 900; track: 1; color: Theme.textMuted }
        UiText { anchors.right: parent.right; text: Math.round(value) + " / " + goal + unit; px: 13; w: 700 } }
    Rectangle { width: parent.width; height: 14; radius: 7; color: Theme.sand; border.width: 2; border.color: Theme.ink
        Rectangle { x: 2; y: 2; height: parent.height - 4; radius: 5; color: value > goal && !overOk ? Theme.berry : tint
            width: (parent.width - 4) * Math.min(1, value / Math.max(1, goal))
            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } } } }
}
