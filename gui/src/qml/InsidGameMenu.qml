// INSID: in-game menu.
// - Holding Esc shows a bar at the top that fills in 1.5 seconds (Chiaki.window.insidEscProgress);
// - when it is full, a menu slides down from the top: free the cursor, back to the game, end the game.
// A short Esc press is not handled here: it goes to the game as "pause".
// With the OpenGL renderer QML can't be drawn over the video, so the same content is shown
// in small windows on top of the stream (like InsidStreamOverlay).

import QtQuick
import QtQuick.Window

import org.streetpea.chiaking

Item {
    id: gm

    property bool separateMode: false
    property var hostWindow: null
    property int windowX: 0
    property int windowY: 0
    property int windowWidth: 0
    property int windowHeight: 0
    property bool blocked: false        // e.g. while the game is closing

    property bool open: false
    readonly property real progress: Chiaki.window.insidEscProgress
    // the menu rows on the left, every key on the right
    readonly property int panelHeight: Math.min(660, Math.max(300, (separateMode ? windowHeight : height) - 40))

    signal endGameRequested()

    function show() {
        if (open || blocked)
            return;
        open = true;
        Chiaki.window.grabInput();
        Chiaki.window.setOverlayInteractionActive(true);
        if (separateMode)
            menuWindow.requestActivate();
        else
            inlineMenu.forceActiveFocus();
        Chiaki.window.requestOverlayUpdate();
    }

    function close() {
        if (!open)
            return;
        open = false;
        Chiaki.window.releaseInput();
        Chiaki.window.setOverlayInteractionActive(false);
        if (hostWindow)
            hostWindow.requestActivate();
        Chiaki.window.requestOverlayUpdate();
    }

    function freeCursor() {
        close();
        Chiaki.window.insidFreeCursor();
    }

    // «Забронировать время»: the site's schedule in the browser, already signed in (as in the F1 panel).
    // The cursor is freed so the player can pick the time; the game keeps running.
    property bool bookBusy: false
    function openBooking() {
        if (bookBusy)
            return;
        bookBusy = true;
        const site = Chiaki.settings.insidServer || "https://insid.kz";
        const xhr = new XMLHttpRequest();
        xhr.open("POST", site + "/api/v1/web-session");
        xhr.setRequestHeader("Content-Type", "application/json");
        xhr.setRequestHeader("Authorization", "Bearer " + Chiaki.settings.insidToken);
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            bookBusy = false;
            let data = null;
            try { data = JSON.parse(xhr.responseText); } catch (e) { data = null; }
            freeCursor();
            if (xhr.status >= 200 && xhr.status < 300 && data && data.token)
                Qt.openUrlExternally(site + "/book#t=" + encodeURIComponent(data.token));
            else
                Qt.openUrlExternally(site + "/book");
        };
        xhr.send("");
    }

    function endGame() {
        close();
        endGameRequested();
    }

    onProgressChanged: Chiaki.window.requestOverlayUpdate()

    Connections {
        target: Chiaki.window
        function onInsidMenuRequested() { gm.show() }
    }

    Connections {
        target: Chiaki
        function onSessionChanged() {
            if (!Chiaki.session)
                gm.close();
        }
    }

    // keep the overlay redrawn while the panel slides
    Timer {
        id: animTick
        interval: 16
        repeat: true
        onTriggered: Chiaki.window.requestOverlayUpdate()
    }
    onOpenChanged: {
        animTick.restart();
        stopAnim.restart();
    }
    Timer {
        id: stopAnim
        interval: 400
        onTriggered: animTick.stop()
    }

    // ---------- the bar while Esc is held ----------
    component HoldBar: Item {
        id: bar
        property real progress: 0
        Rectangle {
            anchors.top: parent.top
            anchors.topMargin: 18
            anchors.horizontalCenter: parent.horizontalCenter
            width: 440
            height: 58
            radius: 16
            color: Qt.rgba(0.05, 0.03, 0.11, 0.86)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.14)
            Text {
                anchors.top: parent.top
                anchors.topMargin: 10
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Держи Esc, чтобы открыть меню"
                color: "white"
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - 36
                height: 6
                radius: 3
                color: Qt.rgba(1, 1, 1, 0.16)
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, bar.progress))
                    height: parent.height
                    radius: 3
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#ff3d7f" }
                        GradientStop { position: 1.0; color: "#ff9d4d" }
                    }
                }
            }
        }
    }

    // ---------- the menu ----------
    component MenuRow: Rectangle {
        id: row
        property string title
        property string hint
        property string icon
        property bool danger: false
        signal activated()
        height: 74
        radius: 14
        color: hover.hovered || row.activeFocus ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
        activeFocusOnTab: true
        Keys.onReturnPressed: activated()
        Keys.onEnterPressed: activated()
        Image {
            id: iconText
            anchors.left: parent.left
            anchors.leftMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            height: 34
            source: row.icon
            sourceSize.width: 68
            sourceSize.height: 68
            smooth: true
        }
        Text {
            anchors.left: iconText.right
            anchors.leftMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            text: row.title
            color: row.danger ? "#ffb0b0" : "white"
            font.pixelSize: 26
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            visible: row.hint !== ""
            Repeater {
                model: row.hint === "" ? [] : row.hint.split("+")
                delegate: Row {
                    spacing: 8
                    Text {
                        visible: index > 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: "+"
                        color: "#ffb15c"
                        font.pixelSize: 20
                    }
                    Rectangle {
                        height: 34
                        width: keyText.implicitWidth + 22
                        radius: 7
                        color: "transparent"
                        border.width: 2
                        border.color: "#ffb15c"
                        Text {
                            id: keyText
                            anchors.centerIn: parent
                            text: modelData.trim()
                            color: "#ffb15c"
                            font.pixelSize: 18
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: row.activated() }
    }

    component Panel: FocusScope {
        id: panel
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.04, 0.02, 0.09, 0.95)
        }
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#ff3d7f" }
                GradientStop { position: 1.0; color: "#ff9d4d" }
            }
        }
        // Esc is still held (and auto-repeats) right after the menu opens: ignore it here,
        // the menu closes only with the cross or "Вернуться в игру"
        Keys.onEscapePressed: (event) => { event.accepted = true }

        Text {
            id: menuTitle
            anchors.left: parent.left
            anchors.leftMargin: 44
            anchors.top: parent.top
            anchors.topMargin: 22
            text: "Меню"
            color: "white"
            font.pixelSize: 34
            font.weight: Font.DemiBold
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 40
            anchors.top: parent.top
            anchors.topMargin: 16
            text: "✕"
            color: closeHover.hovered ? "#ffb15c" : "white"
            font.pixelSize: 38
            HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: gm.close() }
        }
        Column {
            id: menuRows
            anchors.left: parent.left
            width: Math.min(560, parent.width * 0.42)
            anchors.top: menuTitle.bottom
            anchors.topMargin: 14
            anchors.leftMargin: 24
            MenuRow {
                id: firstRow
                width: parent.width
                focus: true
                icon: "insid/menu-cursor.svg"
                title: "Освободить курсор"
                hint: (Qt.platform.os === "osx" || Qt.platform.os === "macos") ? "Ctrl + Option" : "Ctrl + Alt"
                onActivated: gm.freeCursor()
                KeyNavigation.down: backRow
            }
            MenuRow {
                id: backRow
                width: parent.width
                icon: "insid/menu-play.svg"
                title: "Вернуться в игру"
                hint: ""
                onActivated: gm.close()
                KeyNavigation.up: firstRow
                KeyNavigation.down: bookRow
            }
            MenuRow {
                id: bookRow
                width: parent.width
                icon: "insid/menu-book.svg"
                title: gm.bookBusy ? "Подождите…" : "Забронировать время"
                hint: ""
                onActivated: gm.openBooking()
                KeyNavigation.up: backRow
                KeyNavigation.down: endRow
            }
            MenuRow {
                id: endRow
                width: parent.width
                icon: "insid/menu-power.svg"
                title: "Завершить игру"
                danger: true
                onActivated: gm.endGame()
                KeyNavigation.up: bookRow
            }
        }
        // the key layout
        Flickable {
            id: keysFlick
            anchors.left: menuRows.right
            anchors.leftMargin: 40
            anchors.right: parent.right
            anchors.rightMargin: 40
            anchors.top: menuTitle.bottom
            anchors.topMargin: 18
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            contentHeight: Math.max(keysLeft.implicitHeight, keysRight.implicitHeight)
            clip: true
            Row {
                spacing: 32
                InsidKeysList {
                    id: keysLeft
                    width: (keysFlick.width - 32) / 2
                    only: [0]
                    fontSize: 15
                }
                InsidKeysList {
                    id: keysRight
                    width: (keysFlick.width - 32) / 2
                    only: [1, 2, 3, 4]
                    showBanner: false
                    fontSize: 15
                }
            }
        }
    }

    // inline (Vulkan renderer): drawn straight over the video
    HoldBar {
        anchors.fill: parent
        visible: !gm.separateMode && gm.progress > 0 && !gm.open && Chiaki.session !== null
        progress: gm.progress
    }
    Rectangle {
        anchors.fill: parent
        visible: !gm.separateMode && opacity > 0
        color: "black"
        opacity: gm.open ? 0.45 : 0.0
        Behavior on opacity { NumberAnimation { duration: 220 } }
        TapHandler { enabled: gm.open }  // a click beside the menu doesn't close it
    }
    Panel {
        id: inlineMenu
        visible: !gm.separateMode && (gm.open || y > -height)
        width: parent.width
        height: gm.panelHeight
        y: gm.open ? 0 : -height
        Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    }

    // separate windows (OpenGL renderer)
    Window {
        visible: gm.separateMode && gm.progress > 0 && !gm.open && Chiaki.session !== null && gm.windowWidth > 0
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus
        color: "transparent"
        transientParent: gm.hostWindow
        x: gm.windowX
        y: gm.windowY
        width: gm.windowWidth
        height: 100
        HoldBar {
            anchors.fill: parent
            progress: gm.progress
        }
    }
    Window {
        id: menuWindow
        visible: gm.separateMode && gm.open && gm.windowWidth > 0
        flags: Qt.Tool | Qt.FramelessWindowHint
        color: "transparent"
        transientParent: gm.hostWindow
        x: gm.windowX
        y: gm.windowY
        width: gm.windowWidth
        height: gm.panelHeight
        onVisibleChanged: if (visible) { requestActivate(); windowPanel.forceActiveFocus(); }
        Panel {
            id: windowPanel
            anchors.fill: parent
        }
    }
}
