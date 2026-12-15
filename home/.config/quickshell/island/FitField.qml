import QtQuick

// Small input box with a hint (fitness card): Enter = accepted(text) and clears.
UiCandy {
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
