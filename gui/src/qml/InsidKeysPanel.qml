// INSID: the key layout during the game.
// - A small half-transparent tab sticks out at the middle of the right edge;
// - F1, or a click on the tab when the cursor is free, slides a half-transparent panel out of the
//   right side (~15% of the screen) with every key; "Скрыть" puts it back into the tab,
//   "Закрыть" removes the tab too for this game (F1 still opens the panel).
// With the OpenGL renderer QML can't be drawn over the video, so the same content is shown
// in small windows on top of the stream (like InsidGameMenu).
import QtQuick
import QtQuick.Window

import org.streetpea.chiaking

Item {
    id: kp

    property bool separateMode: false
    property var hostWindow: null
    property int windowX: 0
    property int windowY: 0
    property int windowWidth: 0
    property int windowHeight: 0
    property bool blocked: false        // while the game starts or closes

    property bool open: false
    property bool tabClosed: false
    readonly property int panelWidth: Math.max(340, Math.round((separateMode ? windowWidth : width) * 0.2))
    readonly property int tabWidth: 62
    readonly property int tabHeight: 58
    readonly property bool tabShown: !tabClosed && !open && !blocked && Chiaki.session !== null

    function show() {
        if (open || blocked)
            return;
        open = true;
        Chiaki.window.grabInput();
        Chiaki.window.setOverlayInteractionActive(true);
        if (separateMode)
            panelWindow.requestActivate();
        else
            inlinePanel.forceActiveFocus();
        Chiaki.window.requestOverlayUpdate();
    }
    function hide() {
        if (!open)
            return;
        open = false;
        Chiaki.window.releaseInput();
        Chiaki.window.setOverlayInteractionActive(false);
        if (hostWindow)
            hostWindow.requestActivate();
        Chiaki.window.requestOverlayUpdate();
    }
    function closeAll() {
        tabClosed = true;
        hide();
    }

    // where the inline tab is, so a click on it (with a free cursor) opens the panel instead of the game
    function reportTab() {
        if (separateMode || !tabShown) {
            Chiaki.window.insidSetKeysTabRect(0, 0, 0, 0);
            return;
        }
        const p = inlineTab.mapToItem(null, 0, 0);
        Chiaki.window.insidSetKeysTabRect(p.x - 8, p.y - 8, inlineTab.width + 16, inlineTab.height + 16);
    }
    onTabShownChanged: { reportTab(); Chiaki.window.requestOverlayUpdate(); }
    onWidthChanged: reportTab()
    onHeightChanged: reportTab()
    Component.onCompleted: reportTab()
    Component.onDestruction: Chiaki.window.insidSetKeysTabRect(0, 0, 0, 0)

    Connections {
        target: Chiaki.window
        function onInsidKeysToggleRequested() {
            if (kp.open)
                kp.hide();
            else
                kp.show();
        }
    }
    Connections {
        target: Chiaki
        function onSessionChanged() {
            if (!Chiaki.session)
                kp.hide();
        }
    }
    onBlockedChanged: if (blocked) hide()

    // keep the overlay redrawn while the panel slides
    Timer {
        id: animTick
        interval: 16
        repeat: true
        onTriggered: Chiaki.window.requestOverlayUpdate()
    }
    Timer {
        id: stopAnim
        interval: 400
        onTriggered: animTick.stop()
    }
    onOpenChanged: {
        animTick.restart();
        stopAnim.restart();
    }

    // a tiny W A S D keycap sign: barely visible over the game, brighter under the cursor
    component Tab: Rectangle {
        id: tab
        property bool hot: false
        radius: 10
        color: Qt.rgba(0.08, 0.06, 0.12, hot ? 0.7 : 0.38)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, hot ? 0.4 : 0.16)
        opacity: hot ? 1.0 : 0.6
        Behavior on opacity { NumberAnimation { duration: 150 } }
        component Cap: Rectangle {
            property string letter
            width: 15; height: 15; radius: 4
            color: Qt.rgba(1, 1, 1, 0.14)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.55)
            Text {
                anchors.centerIn: parent
                text: parent.letter
                color: "white"
                font.pixelSize: 9
                font.weight: Font.Bold
            }
        }
        Column {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -2      // a bit of the tab hides behind the screen edge
            spacing: 2
            Cap { letter: "W"; anchors.horizontalCenter: parent.horizontalCenter }
            Row {
                spacing: 2
                Cap { letter: "A" }
                Cap { letter: "S" }
                Cap { letter: "D" }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                topPadding: 2
                text: "F1"
                color: Qt.rgba(1, 1, 1, 0.75)
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }
        }
    }

    component PanelButton: Rectangle {
        id: pb
        property string text
        signal activated()
        height: 44
        radius: 12
        color: pbHover.hovered ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.2)
        Text {
            anchors.centerIn: parent
            text: pb.text
            color: "white"
            font.pixelSize: 16
            font.weight: Font.DemiBold
        }
        HoverHandler { id: pbHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: pb.activated() }
    }

    component Panel: FocusScope {
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.04, 0.02, 0.09, 0.78)
        }
        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#ff3d7f" }
                GradientStop { position: 1.0; color: "#ff9d4d" }
            }
        }
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_F1 || event.key === Qt.Key_Escape) {
                event.accepted = true;
                if (!event.isAutoRepeat)
                    kp.hide();
            }
        }
        Text {
            id: panelTitle
            anchors.left: parent.left
            anchors.leftMargin: 22
            anchors.top: parent.top
            anchors.topMargin: 20
            text: "Клавиши"
            color: "white"
            font.pixelSize: 24
            font.weight: Font.DemiBold
        }
        Flickable {
            id: flick
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: panelTitle.bottom
            anchors.bottom: buttons.top
            anchors.margins: 18
            anchors.leftMargin: 22
            contentHeight: keysList.implicitHeight
            clip: true
            InsidKeysList {
                id: keysList
                width: flick.width
                fontSize: 14
            }
        }
        Column {
            id: buttons
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 18
            anchors.leftMargin: 22
            spacing: 8
            PanelButton {
                width: parent.width
                text: "Скрыть"
                onActivated: kp.hide()
            }
            PanelButton {
                width: parent.width
                text: "Закрыть"
                onActivated: kp.closeAll()
            }
        }
    }

    // ---------- inline (Vulkan renderer): drawn straight over the video ----------
    Tab {
        id: inlineTab
        visible: !kp.separateMode && kp.tabShown
        width: kp.tabWidth
        height: kp.tabHeight
        x: parent.width - width + 8     // a bit of it hides behind the edge
        hot: kpTabHover.hovered
        HoverHandler { id: kpTabHover }
        y: Math.round((parent.height - height) / 2)
        onXChanged: kp.reportTab()
        onYChanged: kp.reportTab()
    }
    Panel {
        id: inlinePanel
        visible: !kp.separateMode && (kp.open || x < kp.width)
        width: kp.panelWidth
        height: parent.height
        x: kp.open ? parent.width - width : parent.width
        Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    }

    // ---------- separate windows (OpenGL renderer) ----------
    Window {
        visible: kp.separateMode && kp.tabShown && kp.windowWidth > 0
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
        color: "transparent"
        transientParent: kp.hostWindow
        x: kp.windowX + kp.windowWidth - kp.tabWidth + 8
        y: kp.windowY + Math.round((kp.windowHeight - kp.tabHeight) / 2)
        width: kp.tabWidth
        height: kp.tabHeight
        Tab {
            anchors.fill: parent
            hot: winTabHover.hovered
            HoverHandler { id: winTabHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: kp.show() }
        }
    }
    Window {
        id: panelWindow
        visible: kp.separateMode && kp.open && kp.windowWidth > 0
        flags: Qt.Tool | Qt.FramelessWindowHint
        color: "transparent"
        transientParent: kp.hostWindow
        x: kp.windowX + kp.windowWidth - kp.panelWidth
        y: kp.windowY
        width: kp.panelWidth
        height: kp.windowHeight
        onVisibleChanged: if (visible) { requestActivate(); windowPanel.forceActiveFocus(); }
        Panel {
            id: windowPanel
            anchors.fill: parent
        }
    }
}
