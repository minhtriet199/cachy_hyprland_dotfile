import QtQuick

// A picture in a note, as wide as fits (half = half of that). Until the phone has sent it: a pale box with its shape.
Item {
    id: p
    property var pic                               // { k, w, h, half }
    property var svc
    property real maxW: 100
    property real maxH: 100
    width: pic && pic.w ? Math.min(maxW * (pic.half ? 0.5 : 1), maxH * pic.w / pic.h) : 0; height: pic && pic.w ? width * pic.h / pic.w : 0
    Rectangle { anchors.fill: parent; visible: im.status !== Image.Ready; radius: 8; color: "#143E3226"
        Glyph { anchors.centerIn: parent; name: "image"; size: Math.min(24, parent.height * .6); stroke: 2; color: "#803E3226" } }
    Image { id: im; anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectFit; sourceSize.width: Math.max(1, Math.ceil(p.width * 2))
        source: p.pic && p.pic.k ? "file://" + p.svc.img + "/" + p.pic.k : "" }
    Connections { target: p.svc; function onPicsChanged() { if (im.status === Image.Error) { const s = im.source; im.source = ""; im.source = s } } }
}
