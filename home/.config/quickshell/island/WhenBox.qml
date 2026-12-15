import QtQuick
import "When.js" as W

// Picks a time for a to-do, a board or a note: quick answers, the day (click it for a month to pick from, scroll to step),
// hour : minutes, repeat. Enter = Set, Esc = close.
UiCandy {
    id: b
    property string at: ""
    property string every: ""
    property real k: 1
    signal picked(string at, string every)
    signal closed()
    property date t: new Date()
    property string rep: ""
    property bool cal: false
    readonly property bool past: !rep && t <= Services.now
    height: col.implicitHeight + 20 * k; radius: 12 * k; bw: 2.5; drop: 2; hi: 0; fill: Theme.cream
    Component.onCompleted: {
        const now = new Date(); rep = every;
        put(W.next(at, every, now) || new Date(now.getFullYear(), now.getMonth(), now.getDate(), now.getHours() + 1));
        hour.forceActiveFocus();
    }
    function put(d) { t = d; hour.text = W.two(d.getHours()); min.text = W.two(d.getMinutes()) }
    function shift(n) { const d = new Date(t.getFullYear(), t.getMonth(), t.getDate() + n, t.getHours(), t.getMinutes()); if (W.dayKey(d) >= W.dayKey(new Date())) put(d) }
    function typed() { t = new Date(t.getFullYear(), t.getMonth(), t.getDate(), Math.min(23, +hour.text || 0), Math.min(59, +min.text || 0)) }
    function ok() { if (!past) picked(W.code(W.next(W.code(t), rep, new Date())), rep) }

    component Pill: UiCandy { id: pl; property string label; property bool on: false; width: pt.implicitWidth + 16 * b.k; height: 23 * b.k; radius: 8 * b.k; bw: 2; drop: 0; hi: 0; fill: on ? Theme.gActive : Theme.paper; pressable: true
        UiText { id: pt; anchors.centerIn: parent; text: pl.label; fam: "n"; px: 11 * b.k; w: 900; color: Theme.textDeep } }
    component Num: UiCandy { id: nm; property alias text: ti.text; property int maxv: 59; property Item other: null; property alias field: ti
        function forceActiveFocus() { ti.forceActiveFocus() }
        width: 36 * b.k; height: 25 * b.k; radius: 8 * b.k; bw: 2; drop: 0; hi: 0; fill: ti.activeFocus ? Theme.gActive : Theme.paper
        TextInput { id: ti; anchors.centerIn: parent; width: parent.width - 8; horizontalAlignment: TextInput.AlignHCenter; font.family: Theme.display; font.weight: 700; font.pixelSize: 14 * b.k; color: Theme.textDeep; selectByMouse: true
            validator: IntValidator { bottom: 0; top: nm.maxv }
            maximumLength: 2
            onTextEdited: b.typed()
            onActiveFocusChanged: if (activeFocus) selectAll(); else text = W.two(+text || 0)
            KeyNavigation.tab: nm.other; KeyNavigation.backtab: nm.other
            Keys.onReturnPressed: b.ok(); Keys.onEnterPressed: b.ok(); Keys.onEscapePressed: b.closed() } }

    Column {
        id: col
        x: 10 * b.k; y: 10 * b.k; width: b.width - 20 * b.k; spacing: 7 * b.k
        Flow { width: parent.width; spacing: 5 * b.k
            Repeater { model: W.quick(new Date()); delegate: Pill { required property var modelData; label: modelData[0]; on: W.code(modelData[1]) === W.code(b.t); onClicked: b.put(modelData[1]) } } }
        Row { spacing: 5 * b.k
            Pill { label: "‹"; onClicked: b.shift(-1) }
            Pill { label: { Services.now; return W.day(b.t, new Date()) }
                on: b.cal; onClicked: b.cal = !b.cal; WheelHandler { onWheel: e => b.shift(e.angleDelta.y > 0 ? 1 : -1) } }
            Pill { label: "›"; onClicked: b.shift(1) }
            Item { width: 4 * b.k; height: 1 }
            Num { id: hour; maxv: 23; other: min.field }
            UiText { text: ":"; px: 15 * b.k; w: 700; color: Theme.textDeep; anchors.verticalCenter: parent.verticalCenter }
            Num { id: min; other: hour.field }
        }
        // the month of the picked day
        Loader { active: b.cal; visible: active; width: parent.width
            sourceComponent: Column { id: mo; spacing: 3 * b.k
                readonly property date first: new Date(b.t.getFullYear(), b.t.getMonth(), 1)
                readonly property string today: W.dayKey(Services.now)
                function month(n) { const now = new Date(), d = new Date(first.getFullYear(), first.getMonth() + n, 1), last = new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate();
                    const t = new Date(d.getFullYear(), d.getMonth(), Math.min(b.t.getDate(), last), b.t.getHours(), b.t.getMinutes()); b.put(W.dayKey(t) < W.dayKey(now) ? new Date(now.getFullYear(), now.getMonth(), now.getDate(), b.t.getHours(), b.t.getMinutes()) : t) }
                Row { spacing: 5 * b.k
                    Pill { label: "‹"; onClicked: mo.month(-1) }
                    UiText { width: 110 * b.k; height: 23 * b.k; horizontalAlignment: Text.AlignHCenter; text: W.MONTHS[mo.first.getMonth()] + " " + mo.first.getFullYear(); px: 13 * b.k; w: 700 }
                    Pill { label: "›"; onClicked: mo.month(1) } }
                Grid { columns: 7; spacing: 2 * b.k
                    Repeater { model: 42
                        delegate: UiCandy { id: dc; required property int index
                            readonly property date d: new Date(mo.first.getFullYear(), mo.first.getMonth(), 1 - mo.first.getDay() + index)
                            readonly property bool ok: d.getMonth() === mo.first.getMonth() && W.dayKey(d) >= mo.today
                            width: Math.min(34 * b.k, (col.width - 12 * b.k) / 7); height: 21 * b.k; radius: 7 * b.k; bw: W.dayKey(d) === mo.today ? 1.5 : 0; drop: 0; hi: 0; visible: index < 35 || new Date(mo.first.getFullYear(), mo.first.getMonth(), 1 - mo.first.getDay() + 35).getMonth() === mo.first.getMonth()
                            fill: W.dayKey(d) === W.dayKey(b.t) ? Theme.gActive : Theme.sand; pressable: ok; opacity: ok ? 1 : .35
                            onClicked: b.put(new Date(d.getFullYear(), d.getMonth(), d.getDate(), b.t.getHours(), b.t.getMinutes()))
                            UiText { anchors.centerIn: parent; text: dc.d.getDate(); px: 11 * b.k; w: 700 } } } } } }
        Row { spacing: 5 * b.k
            Repeater { model: Object.keys(W.REPEATS); delegate: Pill { required property string modelData; label: W.REPEATS[modelData]; on: b.rep === modelData; onClicked: b.rep = modelData } } }
        Row { spacing: 6 * b.k
            UiCandy { width: 62 * b.k; height: 27 * b.k; radius: 9 * b.k; bw: 2; drop: 2; hi: 2; fill: b.past ? Theme.sand : Theme.gGo; pressable: !b.past; onClicked: b.ok()
                UiText { anchors.centerIn: parent; text: "Set"; px: 13 * b.k; w: 700; color: b.past ? Theme.textSoft : "#FFFFFF" } }
            Pill { visible: b.at !== ""; height: 27 * b.k; label: "No time"; onClicked: b.picked("", "") }
            Pill { height: 27 * b.k; label: "Cancel"; onClicked: b.closed() }
            UiText { visible: b.past; anchors.verticalCenter: parent.verticalCenter; text: "That's over"; fam: "n"; px: 11 * b.k; w: 800; color: Theme.berry } }
    }
}
