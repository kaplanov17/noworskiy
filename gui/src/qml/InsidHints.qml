// INSID: hints for the controller buttons the game asks for (✕ □ ○ △ …), shown over the game.
// A. A small strip in the bottom-right corner (the minimap is bottom-left), on by default,
//    F2 hides / shows it (remembered).
// B. While Tab is held (on the Mac the key left of 1): a card a bit above the middle with every button.
//    Only the hint key is taken by INSID: moving, shooting and the rest keep working while the card is up.
// With the OpenGL renderer QML can't be drawn over the video, so both are also made as small windows
// on top of the stream that never take the mouse or the keyboard.
import QtQuick
import QtQuick.Window
import QtCore

import org.streetpea.chiaking

Item {
    id: hints

    property bool separateMode: false
    property var hostWindow: null
    property int windowX: 0
    property int windowY: 0
    property int windowWidth: 0
    property int windowHeight: 0
    property bool blocked: false

    property bool held: false
    readonly property bool mac: Qt.platform.os === "osx" || Qt.platform.os === "macos"
    readonly property string holdKey: mac ? "`" : "Tab"
    readonly property real s: Math.max(0.75, Math.min(1.35, (separateMode ? windowHeight : height) / 1080))
    readonly property bool stripShown: store.strip && !blocked && Chiaki.session !== null
    readonly property bool cardShown: held && !blocked && Chiaki.session !== null

    Settings {
        id: store
        category: "insidHints"
        property bool strip: true
    }

    Connections {
        target: Chiaki.window
        function onInsidHintsHold(on) {
            hints.held = on;
            Chiaki.window.requestOverlayUpdate();
        }
        function onInsidHintsStripToggle() {
            store.strip = !store.strip;
            Chiaki.window.requestOverlayUpdate();
        }
    }
    // the key may be let go while the window is not in front: never leave the card hanging
    Connections {
        target: hints.hostWindow
        ignoreUnknownSignals: true
        function onActiveChanged() {
            if (hints.hostWindow && !hints.hostWindow.active)
                hints.held = false;
        }
    }
    onBlockedChanged: if (blocked) held = false

    readonly property bool driving: Chiaki.session ? !!Chiaki.session.insidDriving : false
    readonly property bool carHint: Chiaki.session ? !!Chiaki.session.insidCarHint : false
    // after a failed mission or a cutscene the game may not say the player is at the wheel:
    // INSID touches the brake once, and if the game still says nothing, this hint shows for 10 s
    readonly property bool badgeShown: (driving || carHint) && !blocked && Chiaki.session !== null
    readonly property string badgeLead: driving ? "Если клавиатура не работает" : "Машина не едет?"
    readonly property string badgeKey: driving ? "F" : "ПКМ"
    onCarHintChanged: Chiaki.window.requestOverlayUpdate()
    onDrivingChanged: Chiaki.window.requestOverlayUpdate()

    // ---------- inline (Vulkan renderer) ----------
    // which controls are on: shown only in the vehicle mode, so a wrong F press is noticed at once
    InsidDriveBadge {
        visible: !hints.separateMode && hints.badgeShown
        s: hints.s
        lead: hints.badgeLead
        key: hints.badgeKey
        x: parent.width - width - Math.round(10 * hints.s)
        // well above the bar: the game's phone calls and notices pop up in this corner
        y: parent.height - height - Math.round(6 * hints.s) - (hints.stripShown ? Math.round(40 * hints.s) : 0) - Math.round(120 * hints.s)
    }
    InsidHintsStrip {
        visible: !hints.separateMode && hints.stripShown
        s: hints.s
        holdKey: hints.holdKey
        x: parent.width - width - Math.round(10 * hints.s)
        y: parent.height - height - Math.round(6 * hints.s)
    }
    InsidHintsCard {
        visible: !hints.separateMode && hints.cardShown
        holdKey: hints.holdKey
        scale: hints.s
        transformOrigin: Item.Top
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.13)
    }

    // ---------- separate windows (OpenGL renderer) ----------
    Window {
        visible: hints.separateMode && hints.stripShown && hints.windowWidth > 0
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
               | Qt.WindowTransparentForInput
        color: "transparent"
        transientParent: hints.hostWindow
        width: winStrip.width
        height: winStrip.height
        x: hints.windowX + hints.windowWidth - width - Math.round(10 * hints.s)
        y: hints.windowY + hints.windowHeight - height - Math.round(6 * hints.s)
        InsidHintsStrip { id: winStrip; s: hints.s; holdKey: hints.holdKey }
    }
    Window {
        visible: hints.separateMode && hints.badgeShown && hints.windowWidth > 0
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
               | Qt.WindowTransparentForInput
        color: "transparent"
        transientParent: hints.hostWindow
        width: winBadge.width
        height: winBadge.height
        x: hints.windowX + hints.windowWidth - width - Math.round(10 * hints.s)
        y: hints.windowY + hints.windowHeight - height - Math.round(6 * hints.s) - (hints.stripShown ? Math.round(40 * hints.s) : 0) - Math.round(120 * hints.s)
        InsidDriveBadge { id: winBadge; s: hints.s; lead: hints.badgeLead; key: hints.badgeKey }
    }
    Window {
        visible: hints.separateMode && hints.cardShown && hints.windowWidth > 0
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
               | Qt.WindowTransparentForInput
        color: "transparent"
        transientParent: hints.hostWindow
        width: Math.round(winCard.width * hints.s)
        height: Math.round(winCard.height * hints.s)
        x: hints.windowX + Math.round((hints.windowWidth - width) / 2)
        y: hints.windowY + Math.round(hints.windowHeight * 0.13)
        InsidHintsCard { id: winCard; holdKey: hints.holdKey; scale: hints.s; transformOrigin: Item.TopLeft }
    }
}
