import QtQuick
import Quickshell.Services.Pipewire
import Quickshell.Bluetooth

// Bar dropdown for the status pill icons: kind = "wifi" · "bt" · "sound".
DropCard {
    id: d
    property var svc
    property string kind: "wifi"
    readonly property var info: kind === "wifi" ? (svc.wired.dev ? [svc.wiredIcon, "Network", svc.wiredTitle + " · " + svc.wiredSub, Theme.gSea[1]] : ["wifi", "Wi-Fi", svc.wifi.on ? (svc.wifi.ssid || "Not connected") : "Off", Theme.gSea[1]])
                              : kind === "bt" ? ["bluetooth", "Bluetooth", btText, Theme.gChip[1]]
                              : ["volume", "Sound", Pipewire.defaultAudioSink ? (Pipewire.defaultAudioSink.description || "Output") : "", Theme.gLeaf[1]]
    readonly property string btText: {
        const a = Bluetooth.defaultAdapter; if (!a || !a.enabled) return "Off";
        const c = a.devices.values.filter(x => x.connected).map(x => x.name);
        return c.length ? c.join(", ") : "No device connected";
    }
    width: 360; height: headerH + 14 + loader.height + 16
    headerH: 76

    UiCandy { x: 22; y: 19; width: 40; height: 40; bw: 2.5; drop: 3; hi: 0; fill: Theme.paper
        Glyph { anchors.centerIn: parent; name: d.info[0]; size: 21; stroke: 2.4 } }
    Column { x: 74; y: 19; width: d.width - 74 - 22
        UiText { text: d.info[1]; px: 21; w: 700; height: 24 }
        UiText { width: parent.width; text: d.info[2]; fam: "n"; px: 11; w: 800; color: Theme.textMuted } }

    Loader {
        id: loader
        x: 16; y: d.headerH + 14; width: d.width - 32
        height: item ? item.implicitHeight : 0
        sourceComponent: d.kind === "wifi" ? cWifi : d.kind === "bt" ? cBt : cSound
    }
    Component { id: cWifi; WifiPanel { svc: d.svc; listH: 460 } }
    Component { id: cBt; BtPanel { svc: d.svc; listH: 300 } }
    Component { id: cSound; SoundPanel { svc: d.svc } }
}
