import QtQuick
import "When.js" as W

// "⏰ Tomorrow 09:00 · weekly" on a to-do, a board or a note; pink when it's past and nothing was done about it. Click = change it.
UiCandy {
    id: c
    property string at: ""
    property string every: ""
    property bool over: false                 // done: never late
    property real k: 1
    property real maxW: 999
    readonly property int minute: Services.now.getHours() * 60 + Services.now.getMinutes()   // reads anew every minute
    readonly property bool late: { minute; return !over && W.late(at, every, new Date()) }
    visible: at !== ""
    width: Math.min(maxW, t.implicitWidth + 30 * k); height: 21 * k; radius: 8 * k; bw: 1.5; drop: 0; hi: 0
    fill: late ? Theme.pinkSoft : over ? Theme.sand : Theme.gSun; pressable: true
    Glyph { x: 7 * c.k; anchors.verticalCenter: parent.verticalCenter; name: "alarm"; size: 12 * c.k; stroke: 2.6; color: Theme.textDeep }
    UiText { id: t; x: 22 * c.k; width: Math.min(implicitWidth, c.maxW - 30 * c.k); anchors.verticalCenter: parent.verticalCenter; fam: "n"; px: 11 * c.k; w: 900; color: Theme.textDeep
        text: { c.minute; return W.say(c.at, c.every, new Date()) } }
}
