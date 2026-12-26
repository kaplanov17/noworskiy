import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Window

import org.streetpea.chiaking

import "controls" as C

Item {
    id: view

    readonly property var hostWindow: view.Window.window
    property bool sessionError: false
    property bool sessionLoading: true
    property list<Item> restoreFocusItems
    readonly property bool useSeparateMenuWindow: Chiaki.window.runtimeRendererBackend === 1
    readonly property int streamMenuHeight: 200
    readonly property bool streamStatsVisible: Chiaki.settings.showStreamStats && Chiaki.session && !(menuController.open || menuController.closing) && !sessionLoading && !sessionError && !(Chiaki.settings.audioVideoDisabled & 0x02)
    property int separateMenuX: 0
    property int separateMenuY: 0
    property int separateMenuWidth: 0
    property int separateStatsX: 0
    property int separateStatsY: 0
    property int separateStatsWidth: 0
    property int separateStatsHeight: 0
    property int separateDialogX: 0
    property int separateDialogY: 0
    property bool sessionStopDialogActive: false
    property bool sessionPinDialogActive: false

    function grabInput(item) {
        Chiaki.window.grabInput();
        restoreFocusItems.push(hostWindow ? hostWindow.activeFocusItem : null);
        if (item)
            item.forceActiveFocus(Qt.TabFocusReason);
    }

    function releaseInput() {
        Chiaki.window.releaseInput();
        let item = restoreFocusItems.pop();
        if (item && item.visible)
            item.forceActiveFocus(Qt.TabFocusReason);
    }

    function updateSeparateMenuGeometry() {
        if (!hostWindow)
            return;
        const topLeft = view.mapToGlobal(0, 0);
        if (useSeparateMenuWindow) {
            separateMenuX = Math.round(topLeft.x);
            separateMenuY = Math.round(topLeft.y + view.height - streamMenuHeight);
            separateMenuWidth = Math.round(view.width);
            separateStatsX = Math.round(topLeft.x);
            separateStatsY = Math.round(topLeft.y);
            separateStatsWidth = Math.round(view.width);
            separateStatsHeight = Math.round(view.height);
        }
    }

    function updateSeparateDialogGeometry(width, height) {
        if (!useSeparateMenuWindow || !hostWindow)
            return;
        separateDialogX = Math.round(hostWindow.x + (hostWindow.width - width) / 2);
        separateDialogY = Math.round(hostWindow.y + (hostWindow.height - height) / 2);
    }

    function updateOverlayInteractionActive() {
        Chiaki.window.setOverlayInteractionActive(
            menuController.open ||
            menuController.closing ||
            sessionStopDialogActive ||
            separateSessionStopWindow.visible ||
            sessionPinDialogActive ||
            separateSessionPinWindow.visible
        );
    }

    StackView.onActivating: {
        Chiaki.window.keepVideo = true;
        sessionError = false;
        errorTitleLabel.text = "";
        errorTextLabel.text = "";
        sessionLoading = !(Chiaki.window.loadingTransitionComplete || (Chiaki.settings.audioVideoDisabled & 0x02));
    }
    StackView.onDeactivated: Chiaki.window.keepVideo = false

    Component.onCompleted: {
        insidPrepareLaunch();
        updateSeparateMenuGeometry();
        updateOverlayInteractionActive();
        Chiaki.window.setStatsOverlayActive(streamStatsVisible);
    }
    onStreamStatsVisibleChanged: {
        if (Chiaki.window)
            Chiaki.window.setStatsOverlayActive(streamStatsVisible);
    }
    onWidthChanged: updateSeparateMenuGeometry()
    onHeightChanged: updateSeparateMenuGeometry()
    onUseSeparateMenuWindowChanged: updateSeparateMenuGeometry()

    Connections {
        target: view.hostWindow
        function onXChanged() { view.updateSeparateMenuGeometry() }
        function onYChanged() { view.updateSeparateMenuGeometry() }
        function onWidthChanged() { view.updateSeparateMenuGeometry() }
        function onHeightChanged() { view.updateSeparateMenuGeometry() }
        function onVisibilityChanged() { view.updateSeparateMenuGeometry() }
    }

    QtObject {
        id: menuController
        property bool closing: false
        property bool open: false

        property real lastToggleTime: 0
        function toggle() {
            var now = Date.now();
            if (now - lastToggleTime < 200)
                return;
            lastToggleTime = now;
            if (open)
                close();
            else {
                if (useSeparateMenuWindow) {
                    view.updateSeparateMenuGeometry();
                    view.grabInput(null);
                }
                open = true;
            }
            view.updateOverlayInteractionActive();
        }

        function close() {
            if (!open || closing)
                return;
            closing = true;
            open = false;
            view.releaseInput();
            view.updateOverlayInteractionActive();
        }
    }

    Item {
        id: loadingView
        anchors.fill: parent
        // INSID: stays up while the app starts GTA VI, so the PS5 menu never shows
        readonly property bool launching: view.insidLaunching && !view.insidClosing
        // INSID: the console didn't answer the first time, the app wakes it and tries again
        readonly property bool waking: Chiaki.insidWaking && !view.insidClosing
        opacity: sessionError || sessionLoading || launching || waking ? 1.0 : 0.0
        visible: opacity

        Behavior on opacity { NumberAnimation { duration: 350 } }

        InsidSplash {
            anchors.fill: parent
            busy: (sessionLoading || loadingView.launching || loadingView.waking) && !sessionError
            title: sessionError ? (errorTitleLabel.text || "Не получилось запустить игру")
                   : loadingView.waking && Chiaki.insidReconnecting ? "Связь пропала — переподключаемся…"
                   : loadingView.waking ? "Будим приставку…"
                   : loadingView.launching ? "Запускаем GTA VI…" : "Игра запускается…"
            subtitle: sessionError ? errorTextLabel.text
                      : loadingView.waking && Chiaki.insidReconnecting ? "Игра на приставке не прервалась, вы вернётесь туда же. Обычно это занимает до минуты."
                      : loadingView.waking ? "Она спала или ещё заканчивает прошлую игру. Обычно это меньше минуты."
                      : loadingView.launching ? view.insidLaunchSubtitle : "Приятной игры!"
            vehicleHint: !sessionError && Chiaki.insidBookingId > 0
            tips: sessionError || Chiaki.insidBookingId <= 0 ? ""
                  : "Для стабильной и чёткой картинки рекомендуем подключиться к роутеру кабелем (Ethernet) или по Wi‑Fi 5 ГГц,\n"
                    + "а на время игры закрыть видео, загрузки и торренты.\n\n"
                    + "Чтобы открыть меню, зажмите Esc.\n"
                    + "Раскладка клавиш — Ё или F1."
        }

        // chiaki fills these in on errors; they are shown through the splash above
        Label {
            id: errorTitleLabel
            visible: false
            onTextChanged: if (text) view.grabInput(errorTitleLabel)
            Keys.onReturnPressed: root.showMainView()
            Keys.onEscapePressed: root.showMainView()
        }
        Label {
            id: errorTextLabel
            visible: false
        }
    }

    // INSID: "the game is closing" — after "Завершить игру", Alt+F4 or when the time is over
    property bool insidClosing: false
    property bool insidQuitAfter: false
    property real insidClosingSince: 0

    function endGame(quitApp) {
        if (insidClosing) {
            if (quitApp)
                insidQuitAfter = true;
            return;
        }
        insidClosing = true;
        insidQuitAfter = quitApp;
        insidClosingSince = Date.now();
        gameMenu.close();
        Chiaki.window.insidFreeCursor();
        Chiaki.window.requestOverlayUpdate();
        insidStopTimer.start();
        insidClosingFallback.start();
    }

    function finishClosing() {
        insidClosingFallback.stop();
        if (insidQuitAfter)
            Chiaki.window.close();
        else
            root.showMainView();
    }

    Timer {
        id: insidStopTimer
        interval: 700           // let the screen fade in first
        onTriggered: Chiaki.stopSession(true)   // always: the console goes to sleep after a game
    }
    Timer {
        id: insidFinishTimer
        onTriggered: view.finishClosing()
    }
    Timer {
        id: insidClosingFallback
        interval: 9000          // the console did not answer: don't keep the player waiting
        onTriggered: {
            if (Chiaki.session)
                Chiaki.stopSession(false);
            view.finishClosing();
        }
    }

    // INSID: the game starts by itself. Until it is running the picture is held back (our splash
    // stays up, in every renderer) and the player's keys and gamepad are ignored, so the PS5 menu
    // (and deleting games or saves there) is never in their hands.
    property bool insidLaunching: false     // the splash says "Запускаем GTA VI…" and input is locked
    property bool insidLaunchDone: false
    function insidPrepareLaunch() {
        // a reconnect mid-game: the game is already running, nothing to press
        if (Chiaki.insidReconnecting) {
            insidLaunchDone = true;
            return;
        }
        if (insidLaunchDone || !Chiaki.session || !Chiaki.session.insidMode || !Chiaki.insidAutostart || Chiaki.insidBookingId <= 0)
            return;
        insidLaunchDone = true;
        insidLaunching = true;
        Chiaki.window.insidHideVideo = true;
        Chiaki.session.insidSetInputLocked(true);
        insidLaunchStep = 0;
        // As the owner set it: the console is up ~18 s after «Играть», so the presses start at 22 s,
        // and the player gets picture and sound at 35 s.
        insidLaunchPress.interval = 22000;
        insidLaunchPress.start();
        insidLaunchGuard.start();
    }
    function insidFinishLaunch() {
        insidLaunchPress.stop();
        insidLaunchGuard.stop();
        if (Chiaki.window)
            Chiaki.window.insidHideVideo = false;
        if (Chiaki.session)
            Chiaki.session.insidSetInputLocked(false);
        insidLaunching = false;
    }
    Component.onDestruction: {
        if (insidLaunching && Chiaki.window)
            Chiaki.window.insidHideVideo = false;
    }
    // As the owner set it: the d-pad arrow right once, then ✕ seven times, every 1.5 s (nothing else).
    property var insidLaunchSteps: [
        { button: "right", wait: 1500 },
        { button: "cross", wait: 1500 }, { button: "cross", wait: 1500 }, { button: "cross", wait: 1500 },
        { button: "cross", wait: 1500 }, { button: "cross", wait: 1500 }, { button: "cross", wait: 1500 },
        { button: "cross", wait: 0 }
    ]
    property int insidLaunchStep: 0
    Timer {
        id: insidLaunchPress
        onTriggered: {
            if (!Chiaki.session || view.insidLaunchStep >= view.insidLaunchSteps.length)
                return;         // done: the picture comes at 30 s (insidLaunchGuard)
            const step = view.insidLaunchSteps[view.insidLaunchStep];
            Chiaki.session.insidPressButton(step.button);
            view.insidLaunchStep++;
            interval = step.wait;
            start();
        }
    }
    Timer {
        id: insidLaunchGuard
        interval: 35000         // 35 s after «Играть» (the last ✕ is at 32.5 s): picture and sound for the player
        onTriggered: view.insidFinishLaunch()
    }
    // INSID: the picture stopped coming (the internet dropped): say so over the game until it comes back
    property bool insidNetLost: false
    readonly property string insidNetTitle: "Сетевое подключение потеряно"
    readonly property string insidNetText: "Пожалуйста, проверьте интернет. Советуем подключить компьютер кабелем к роутеру и выключить YouTube, торренты и загрузки. Как только связь вернётся, игра продолжится."
    Timer {
        interval: 500
        repeat: true
        running: Chiaki.session !== null && Chiaki.insidBookingId > 0
        onTriggered: {
            const watching = Chiaki.session && !view.sessionLoading && !view.sessionError
                             && !view.insidLaunching && !view.insidClosing;
            const ms = Chiaki.window.insidMsSinceFrame();
            view.insidNetLost = watching && ms > 2000;
            // no picture for 6 s (e.g. the cable was pulled and the computer went on Wi-Fi): the old
            // stream won't come back by itself, so connect again (once every 20 s at most)
            if (watching && ms > 6000 && !Chiaki.insidReconnecting && !insidOverlay.reconnectBusy
                    && Date.now() - view.insidReconnectAskedAt > 20000) {
                view.insidReconnectAskedAt = Date.now();
                insidOverlay.reconnect();
            }
        }
    }
    property real insidReconnectAskedAt: 0
    onInsidNetLostChanged: Chiaki.window.requestOverlayUpdate()
    InsidSplash {
        anchors.fill: parent
        z: 1400
        visible: view.insidNetLost && !view.useSeparateMenuWindow
        busy: true
        title: view.insidNetTitle
        subtitle: view.insidNetText
    }
    // with the OpenGL picture nothing can be drawn over the video, so here it's a window on top
    Window {
        visible: view.insidNetLost && view.useSeparateMenuWindow && view.separateStatsWidth > 0
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowTransparentForInput
        color: "#1a0f2e"
        transientParent: view.hostWindow
        x: view.separateStatsX
        y: view.separateStatsY
        width: view.separateStatsWidth
        height: view.separateStatsHeight
        InsidSplash {
            anchors.fill: parent
            busy: true
            title: view.insidNetTitle
            subtitle: view.insidNetText
        }
    }
    readonly property string insidLaunchSubtitle: Chiaki.insidProfileNote || "Ещё пара секунд — и ты в Вайс-Сити."

    InsidSplash {
        id: closingView
        anchors.fill: parent
        z: 2000
        visible: opacity > 0 && !view.useSeparateMenuWindow
        opacity: view.insidClosing ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 400 } }
        busy: true
        title: "Игра закрывается…"
        subtitle: Chiaki.insidEndReason === "time" ? "Время брони закончилось. Спасибо за игру!" : "Спасибо за игру! Возвращайся в Вайс-Сити."
    }
    Window {
        visible: view.insidClosing && view.useSeparateMenuWindow && view.separateStatsWidth > 0
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
        color: "#1a0f2e"
        transientParent: view.hostWindow
        x: view.separateStatsX
        y: view.separateStatsY
        width: view.separateStatsWidth
        height: view.separateStatsHeight
        InsidSplash {
            anchors.fill: parent
            busy: true
            title: "Игра закрывается…"
            subtitle: Chiaki.insidEndReason === "time" ? "Время брони закончилось. Спасибо за игру!" : "Спасибо за игру! Возвращайся в Вайс-Сити."
        }
    }

    Rectangle {
        id: cantDisplayMessage
        anchors.centerIn: parent
        width: cantText.implicitWidth + 60
        height: cantText.implicitHeight + 40
        radius: 16
        color: Qt.rgba(0.05, 0.03, 0.11, 0.88)
        opacity: Chiaki.window.hasVideo && Chiaki.session && Chiaki.session.cantDisplay ? 1.0 : 0.0
        visible: opacity
        Behavior on opacity { NumberAnimation { duration: 250 } }
        Text {
            id: cantText
            anchors.centerIn: parent
            horizontalAlignment: Text.AlignHCenter
            text: "Эту сцену приставка не разрешает показывать.\nПодожди немного — картинка вернётся сама."
            color: "white"
            font.pixelSize: 20
        }
    }

    // weak connection: a small grey badge with a white icon and a short caption (INSID style)
    Rectangle {
        anchors {
            right: parent.right
            top: parent.top
            margins: 28
        }
        width: weakRow.implicitWidth + 24
        height: 40
        radius: 20
        color: Qt.rgba(0.32, 0.32, 0.36, 0.72)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)
        opacity: networkIndicatorTimer.running && !view.insidNetLost ? 1.0 : 0.0
        visible: opacity
        Behavior on opacity { NumberAnimation { duration: 400 } }
        Row {
            id: weakRow
            anchors.centerIn: parent
            spacing: 8
            Image {
                anchors.verticalCenter: parent.verticalCenter
                source: "insid/wifi-off-white.svg"
                width: 20
                height: 20
                sourceSize.width: 40
                sourceSize.height: 40
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Слабый интернет"
                color: "white"
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }

        Timer {
            id: networkIndicatorTimer
            running: Chiaki.session?.averagePacketLoss > (Chiaki.settings.wifiDroppedNotif * 0.01)
            interval: 400
        }
    }

    Component {
        id: streamStatsContent
        Item {
            id: streamStatsContentRoot
            anchors.fill: parent
            ColumnLayout {
                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    rightMargin: 5
                }

                Label {
                    Layout.alignment: Qt.AlignRight
                    text: "Mbps"
                    font.pixelSize: 18
                    visible: Chiaki.session ? true : false

                    Label {
                        anchors {
                            right: parent.left
                            baseline: parent.baseline
                            rightMargin: 5
                        }
                        text: parent.visible ? Chiaki.session.measuredBitrate.toFixed(1) : ""
                        color: Material.accent
                        font.bold: true
                        font.pixelSize: 28
                    }
                }

                Label {
                    Layout.alignment: Qt.AlignRight
                    text: qsTr("queue depth avg")
                    font.pixelSize: 15
                    opacity: Chiaki.session ? 1 : 0
                    visible: opacity > 0

                    Behavior on opacity { NumberAnimation { duration: 250 } }

                    Label {
                        anchors {
                            right: parent.left
                            baseline: parent.baseline
                            rightMargin: 5
                        }
                        text: parent.visible ? Chiaki.window.queueDepthAverage.toFixed(1) : ""
                        font.bold: true
                        color: "#90caf9"
                        font.pixelSize: 18
                    }
                }

                Label {
                    Layout.alignment: Qt.AlignRight
                    text: qsTr("pending frame age")
                    font.pixelSize: 15
                    opacity: Chiaki.session ? 1 : 0
                    visible: opacity > 0

                    Behavior on opacity { NumberAnimation { duration: 250 } }

                    Label {
                        anchors {
                            right: parent.left
                            baseline: parent.baseline
                            rightMargin: 5
                        }
                        text: parent.visible ? qsTr("%1 ms").arg((Chiaki.window.pendingFrameAge * 1000.0).toFixed(0)) : ""
                        font.bold: true
                        color: "#90caf9"
                        font.pixelSize: 18
                    }
                }

                Label {
                    Layout.alignment: Qt.AlignRight
                    id: statsPacketLossLabel
                    text: qsTr("packet loss")
                    font.pixelSize: 15
                    opacity: Chiaki.session ? 1 : 0
                    visible: opacity > 0

                    Behavior on opacity { NumberAnimation { duration: 250 } }

                    Label {
                        anchors {
                            right: parent.left
                            baseline: parent.baseline
                            rightMargin: 5
                        }
                        text: parent.visible ? "%1<font size=\"1\">%</font>".arg((((Chiaki.session && isFinite(Chiaki.session.averagePacketLoss)) ? Chiaki.session.averagePacketLoss : 0) * 100).toFixed(1)) : ""
                        font.bold: true
                        color: "#ef9a9a"
                        font.pixelSize: 18
                    }
                }

                Label {
                    Layout.alignment: Qt.AlignRight
                    text: qsTr("dropped frames")
                    font.pixelSize: 15
                    opacity: Chiaki.session ? 1 : 0
                    visible: opacity > 0

                    Behavior on opacity { NumberAnimation { duration: 250 } }

                    Label {
                        id: statsDroppedFramesLabel
                        anchors {
                            right: parent.left
                            baseline: parent.baseline
                            rightMargin: 5
                        }
                        text: parent.visible ? Chiaki.window.droppedFrames : ""
                        color: "#ef9a9a"
                        font.bold: true
                        font.pixelSize: 18
                    }
                }

                Label {
                    Layout.alignment: Qt.AlignRight
                    text: qsTr("lost frames")
                    font.pixelSize: 15
                    opacity: Chiaki.session ? 1 : 0
                    visible: opacity > 0

                    Behavior on opacity { NumberAnimation { duration: 250 } }

                    Label {
                        anchors {
                            right: parent.left
                            baseline: parent.baseline
                            rightMargin: 5
                        }
                        text: parent.visible ? ((Chiaki.session && isFinite(Chiaki.session.framesLost)) ? Chiaki.session.framesLost : 0) : ""
                        color: "#ef9a9a"
                        font.bold: true
                        font.pixelSize: 18
                    }
                }
            }
        }
    }

    Component {
        id: menuContentComponent

        Item {
            property Item initialFocusItem: closeButton
            anchors.fill: parent

            Canvas {
                anchors.fill: parent
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    let ctx = getContext("2d");
                    let gradient = ctx.createLinearGradient(0, 0, 0, height);
                    gradient.addColorStop(0.0, Qt.rgba(0.0, 0.0, 0.0, 0.0));
                    gradient.addColorStop(0.7, Qt.rgba(0.5, 0.5, 0.5, 0.7));
                    gradient.addColorStop(1.0, Qt.rgba(0.5, 0.5, 0.5, 0.9));
                    ctx.fillStyle = gradient;
                    ctx.fillRect(0, 0, width, height);
                }
            }

            RowLayout {
                anchors {
                    left: parent.left
                    bottom: parent.bottom
                    leftMargin: 30
                    bottomMargin: 40
                }
                spacing: 0

                ToolButton {
                    id: closeButton
                    Layout.rightMargin: 20
                    text: "×"
                    padding: 10
                    font.pixelSize: 50
                    down: activeFocus
                    onClicked: {
                        if (Chiaki.session)
                            Chiaki.window.close();
                        else
                            root.showMainView();
                    }
                    KeyNavigation.right: volumeSlider
                    Keys.onReturnPressed: clicked()
                    Keys.onEscapePressed: menuController.close()
                }

            ToolSeparator {
                Layout.leftMargin: -10
                Layout.rightMargin: 10
            }

            Slider {
                id: volumeSlider
                Layout.rightMargin: 20
                orientation: Qt.Vertical
                from: 0
                to: 128
                Layout.preferredHeight: 100
                padding: 10
                stepSize: 1
                value: Chiaki.settings.audioVolume
                onMoved: Chiaki.settings.audioVolume = value
                KeyNavigation.left: closeButton
                KeyNavigation.right: muteButton
                Keys.onEscapePressed: menuController.close()
                Label {
                    anchors {
                        top: parent.bottom
                        horizontalCenter: parent.horizontalCenter
                        leftMargin: 10
                    }
                    text: {
                        ((parent.value / 128.0) * 100).toFixed(0) + qsTr("% Volume")
                    }
                }
            }

            ToolSeparator {
                Layout.leftMargin: -10
                Layout.rightMargin: -10
            }

            ToolButton {
                id: muteButton
                Layout.rightMargin: 20
                text: qsTr("Mic")
                padding: 10
                checkable: true
                enabled: Chiaki.session && Chiaki.session.connected
                checked: Chiaki.session && !Chiaki.session.muted
                onToggled: Chiaki.session.muted = !Chiaki.session.muted
                KeyNavigation.left: volumeSlider
                KeyNavigation.right: zoomButton
                Keys.onReturnPressed: toggled()
                Keys.onEscapePressed: menuController.close()
            }

            ToolButton {
                id: zoomButton
                text: qsTr("Zoom")
                padding: 10
                checkable: true
                checked: Chiaki.window.videoMode == ChiakiWindow.VideoMode.Zoom
                onToggled: Chiaki.window.videoMode = Chiaki.window.videoMode == ChiakiWindow.VideoMode.Zoom ? ChiakiWindow.VideoMode.Normal : ChiakiWindow.VideoMode.Zoom
                KeyNavigation.left: muteButton
                KeyNavigation.right: {
                    if(Chiaki.window.videoMode == ChiakiWindow.VideoMode.Zoom)
                        zoomFactor
                    else
                        stretchButton
                }
                Keys.onReturnPressed: toggled()
                Keys.onEscapePressed: menuController.close()
            }

            Slider {
                id: zoomFactor
                orientation: Qt.Vertical
                from: -1
                to: 4
                Layout.preferredHeight: 100
                stepSize: 0.01
                visible: Chiaki.window.videoMode == ChiakiWindow.VideoMode.Zoom
                value: Chiaki.window.ZoomFactor
                onMoved: {
                    Chiaki.window.ZoomFactor = value
                    Chiaki.settings.sZoomFactor = value
                }
                Label {
                    anchors {
                        top: parent.bottom
                        horizontalCenter: parent.horizontalCenter
                        leftMargin: 10
                    }
                    text: {
                        if(parent.value === -1)
                            qsTr("No Black Bars")
                        else if(parent.value >= 0)
                            qsTr((parent.value + 1).toFixed(2)) + qsTr(" x")
                        else
                            qsTr(parent.value.toFixed(2)) + qsTr(" x")
                    }

                }
            }

            ToolSeparator {
                Layout.leftMargin: -10
                Layout.rightMargin: -10
            }

            ToolButton {
                id: stretchButton
                Layout.rightMargin: 50
                text: qsTr("Stretch")
                padding: 10
                checkable: true
                checked: Chiaki.window.videoMode == ChiakiWindow.VideoMode.Stretch
                onToggled: Chiaki.window.videoMode = Chiaki.window.videoMode == ChiakiWindow.VideoMode.Stretch ? ChiakiWindow.VideoMode.Normal : ChiakiWindow.VideoMode.Stretch
                KeyNavigation.left: {
                    if(Chiaki.window.videoMode == ChiakiWindow.VideoMode.Zoom)
                        zoomFactor
                    else
                        zoomButton
                }
                KeyNavigation.right: defaultButton
                Keys.onReturnPressed: toggled()
                Keys.onEscapePressed: menuController.close()
            }

            ToolButton {
                id: defaultButton
                text: qsTr("Default")
                padding: 10
                checkable: true
                checked: Chiaki.window.videoPreset == ChiakiWindow.VideoPreset.Default
                onToggled: {
                    Chiaki.window.videoPreset = ChiakiWindow.VideoPreset.Default
                    Chiaki.settings.videoPreset = ChiakiWindow.VideoPreset.Default
                }
                KeyNavigation.left: stretchButton
                KeyNavigation.right: highQualityButton
                Keys.onReturnPressed: toggled()
                Keys.onEscapePressed: menuController.close()
            }

            ToolSeparator {
                Layout.leftMargin: -10
                Layout.rightMargin: -10
            }

            ToolButton {
                id: highQualityButton
                text: qsTr("High Quality")
                padding: 10
                checkable: true
                checked: Chiaki.window.videoPreset == ChiakiWindow.VideoPreset.HighQuality
                onToggled: {
                    Chiaki.window.videoPreset = ChiakiWindow.VideoPreset.HighQuality
                    Chiaki.settings.videoPreset = ChiakiWindow.VideoPreset.HighQuality
                }
                KeyNavigation.left: defaultButton
                KeyNavigation.right: highQualitySpatialButton
                Keys.onReturnPressed: toggled()
                Keys.onEscapePressed: menuController.close()
            }

            ToolButton {
                id: highQualitySpatialButton
                text: qsTr("HQ + Spatial")
                padding: 10
                checkable: true
                checked: Chiaki.window.videoPreset == ChiakiWindow.VideoPreset.HighQualitySpatial
                onToggled: {
                    Chiaki.window.videoPreset = ChiakiWindow.VideoPreset.HighQualitySpatial
                    Chiaki.settings.videoPreset = ChiakiWindow.VideoPreset.HighQualitySpatial
                }
                KeyNavigation.left: highQualityButton
                KeyNavigation.right: highQualityAdvancedSpatialButton
                Keys.onReturnPressed: toggled()
                Keys.onEscapePressed: menuController.close()
            }

            ToolButton {
                id: highQualityAdvancedSpatialButton
                text: qsTr("HQ + Adv Spatial")
                padding: 10
                checkable: true
                checked: Chiaki.window.videoPreset == ChiakiWindow.VideoPreset.HighQualityAdvancedSpatial
                onToggled: {
                    Chiaki.window.videoPreset = ChiakiWindow.VideoPreset.HighQualityAdvancedSpatial
                    Chiaki.settings.videoPreset = ChiakiWindow.VideoPreset.HighQualityAdvancedSpatial
                }
                KeyNavigation.left: highQualitySpatialButton
                KeyNavigation.right: customButton
                Keys.onReturnPressed: toggled()
                Keys.onEscapePressed: menuController.close()
            }

            ToolSeparator {
                Layout.leftMargin: -10
                Layout.rightMargin: -10
            }

            ToolButton {
                id: customButton
                text: qsTr("Custom")
                Layout.rightMargin: 40
                padding: 10
                checkable: true
                checked: Chiaki.window.videoPreset == ChiakiWindow.VideoPreset.Custom
                onToggled: {
                    Chiaki.window.videoPreset = ChiakiWindow.VideoPreset.Custom
                    Chiaki.settings.videoPreset = ChiakiWindow.VideoPreset.Custom
                }
                KeyNavigation.left: highQualityAdvancedSpatialButton
                KeyNavigation.right: displaySettingsButton
                Keys.onReturnPressed: toggled()
                Keys.onEscapePressed: menuController.close()
            }

            ToolButton {
                id: displaySettingsButton
                text: qsTr("Display")
                padding: 10
                checkable: false
                icon.source: "qrc:/icons/settings-20px.svg";
                onClicked: root.openDisplaySettings()
                KeyNavigation.left: customButton
                KeyNavigation.right: {
                    if(Chiaki.window.videoPreset == ChiakiWindow.VideoPreset.Custom)
                        placeboSettingsButton;
                    else
                        displaySettingsButton;
                }
                Keys.onReturnPressed: {
                    menuController.close();
                    clicked();
                }
                Keys.onEscapePressed: menuController.close()
            }

            ToolButton {
                id: placeboSettingsButton
                text: qsTr("Placebo")
                icon.source: "qrc:/icons/settings-20px.svg";
                padding: 10
                checkable: false
                onClicked: root.openPlaceboSettings()
                KeyNavigation.left: displaySettingsButton
                visible: Chiaki.window.videoPreset == ChiakiWindow.VideoPreset.Custom
                Keys.onReturnPressed: {
                    menuController.close();
                    clicked();
                }
                Keys.onEscapePressed: menuController.close()
            }
            }

            Label {
                anchors {
                    right: consoleNameLabel.right
                    bottom: consoleNameLabel.top
                    bottomMargin: 5

                }
                text: "Mbps"
                font.pixelSize: 18
                visible: Chiaki.session

                Label {
                    anchors {
                        right: parent.left
                        baseline: parent.baseline
                        rightMargin: 5
                    }
                        text: visible && Chiaki.session ? Chiaki.session.measuredBitrate.toFixed(1) : ""
                    color: Material.accent
                    font.bold: true
                    font.pixelSize: 28
                }
            }

            Label {
                id: consoleNameLabel
                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    rightMargin: 30
                }
                text: {
                    if (!Chiaki.session)
                        return "";
                    if (Chiaki.session.connected)
                        return qsTr("Connected to <b>%1</b>").arg(Chiaki.settings.streamerMode ? "hidden" : Chiaki.session.host);
                    return qsTr("Connecting to <b>%1</b>").arg(Chiaki.settings.streamerMode ? "hidden" : Chiaki.session.host);
                }

                RowLayout {
                    anchors {
                        right: parent.right
                        top: parent.bottom
                        topMargin: 12
                    }

                    Label {
                        text: qsTr("packet loss")
                        font.pixelSize: 15
                        opacity: parent.visible && Chiaki.session ? 1.0 : 0.0
                        visible: opacity

                        Behavior on opacity { NumberAnimation { duration: 250 } }

                        Label {
                            anchors {
                                right: parent.left
                                baseline: parent.baseline
                                rightMargin: 5
                            }
                            text: visible ? "%1<font size=\"1\">%</font>".arg((((Chiaki.session && isFinite(Chiaki.session.averagePacketLoss)) ? Chiaki.session.averagePacketLoss : 0) * 100).toFixed(1)) : ""
                            color: "#ef9a9a" // Material.Red
                            font.bold: true
                            font.pixelSize: 18
                        }
                    }

                    Label {
                        Layout.leftMargin: droppedFramesLabel.width + 6
                        text: qsTr("dropped frames")
                        font.pixelSize: 15
                        opacity: parent.visible && Chiaki.window.droppedFrames ? 1.0 : 0.0
                        visible: opacity

                        Behavior on opacity { NumberAnimation { duration: 250 } }

                        Label {
                            id: droppedFramesLabel
                            anchors {
                                right: parent.left
                                baseline: parent.baseline
                                rightMargin: 5
                            }
                            text: visible ? Chiaki.window.droppedFrames : ""
                            color: "#ef9a9a" // Material.Red
                            font.bold: true
                            font.pixelSize: 18
                        }
                    }
                }
            }
        }
    }

    Item {
        id: menuView
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: streamMenuHeight
        y: menuController.open ? parent.height - height : parent.height
        visible: !useSeparateMenuWindow && (menuController.open || menuController.closing)
        enabled: !useSeparateMenuWindow && menuController.open
        onVisibleChanged: {
            if (visible)
                view.grabInput(inlineMenuContent.item ? inlineMenuContent.item.initialFocusItem : null);
        }

        Behavior on y {
            NumberAnimation {
                id: inlineMenuAnimation
                duration: 250
                onRunningChanged: {
                    if (!running && !menuController.open) {
                        menuController.closing = false;
                        view.updateOverlayInteractionActive();
                    }
                }
            }
        }

        Loader {
            id: inlineMenuContent
            anchors.fill: parent
            active: !useSeparateMenuWindow
            sourceComponent: menuContentComponent
        }
    }

    StreamMenuWindow {
        id: separateMenuWindow
        transientParent: view.hostWindow
        x: separateMenuX
        y: menuController.open ? separateMenuY : separateMenuY + streamMenuHeight
        width: separateMenuWidth > 0 ? separateMenuWidth : view.width
        height: streamMenuHeight
        open: useSeparateMenuWindow && menuController.open
        closing: useSeparateMenuWindow && menuController.closing
        onCloseRequested: menuController.close()
        onDisplaySettingsRequested: {
            menuController.close();
            root.openDisplaySettings();
        }
        onPlaceboSettingsRequested: {
            menuController.close();
            root.openPlaceboSettings();
        }
        onMainViewRequested: root.showMainView()
        onCloseAnimationFinished: {
            if (view.hostWindow)
                view.hostWindow.requestActivate();
            menuController.closing = false;
            view.updateOverlayInteractionActive();
        }
    }

    Popup {
        id: sessionStopDialog
        property int closeAction: 0
        parent: Overlay.overlay
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) / 2)
        modal: true
        padding: 30
        onAboutToShow: {
            closeAction = 0;
            sessionStopDialogActive = true;
            view.updateOverlayInteractionActive();
        }
        onClosed: {
            view.releaseInput();
            sessionStopDialogActive = false;
            view.updateOverlayInteractionActive();
            if (closeAction)
                Chiaki.stopSession(closeAction == 1);
        }

        ColumnLayout {
            Label {
                Layout.alignment: Qt.AlignCenter
                text: qsTr("Disconnect Session")
                font.bold: true
                font.pixelSize: 24
            }

            Label {
                Layout.topMargin: 10
                Layout.alignment: Qt.AlignCenter
                text: qsTr("Do you want the Console to go into sleep mode?")
                font.pixelSize: 20
            }

            RowLayout {
                Layout.topMargin: 30
                Layout.alignment: Qt.AlignCenter
                spacing: 30

                Button {
                    id: sleepButton
                    Layout.preferredWidth: 200
                    Layout.minimumHeight: 80
                    Layout.maximumHeight: 80
                    text: qsTr("Sleep")
                    font.pixelSize: 24
                    Material.roundedScale: Material.SmallScale
                    Material.background: activeFocus ? parent.Material.accent : undefined
                    KeyNavigation.right: noButton
                    Keys.onReturnPressed: clicked()
                    Keys.onEscapePressed: sessionStopDialog.close()
                    onVisibleChanged: if (visible) view.grabInput(sleepButton)
                    onClicked: {
                        sessionStopDialog.closeAction = 1;
                        sessionStopDialog.close();
                    }
                }

                Button {
                    id: noButton
                    Layout.preferredWidth: 200
                    Layout.minimumHeight: 80
                    Layout.maximumHeight: 80
                    text: qsTr("No")
                    font.pixelSize: 24
                    Material.roundedScale: Material.SmallScale
                    Material.background: activeFocus ? parent.Material.accent : undefined
                    KeyNavigation.left: sleepButton
                    Keys.onReturnPressed: clicked()
                    Keys.onEscapePressed: sessionStopDialog.close()
                    onClicked: {
                        sessionStopDialog.closeAction = 2;
                        sessionStopDialog.close();
                    }
                }
            }
        }
    }

    Window {
        id: separateSessionStopWindow
        property int closeAction: 0
        readonly property int dialogWidth: 700
        readonly property int dialogHeight: 260
        visible: false
        flags: Qt.Dialog | Qt.FramelessWindowHint
        color: "transparent"
        transientParent: view.hostWindow
        modality: Qt.ApplicationModal
        x: separateDialogX
        y: separateDialogY
        width: dialogWidth
        height: dialogHeight

        onVisibleChanged: {
            if (visible) {
                closeAction = 0;
                view.updateSeparateDialogGeometry(width, height);
                requestActivate();
                view.grabInput(separateSleepButton);
            } else {
                view.releaseInput();
                if (closeAction)
                    Chiaki.stopSession(closeAction === 1);
            }
            view.updateOverlayInteractionActive();
        }

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: Material.background
            border.color: "#666666"
            border.width: 1
        }

        ColumnLayout {
            anchors.centerIn: parent

            Label {
                Layout.alignment: Qt.AlignCenter
                text: qsTr("Disconnect Session")
                font.bold: true
                font.pixelSize: 24
            }

            Label {
                Layout.topMargin: 10
                Layout.alignment: Qt.AlignCenter
                text: qsTr("Do you want the Console to go into sleep mode?")
                font.pixelSize: 20
            }

            RowLayout {
                Layout.topMargin: 30
                Layout.alignment: Qt.AlignCenter
                spacing: 30

                Button {
                    id: separateSleepButton
                    Layout.preferredWidth: 200
                    Layout.minimumHeight: 80
                    Layout.maximumHeight: 80
                    text: qsTr("Sleep")
                    font.pixelSize: 24
                    Material.roundedScale: Material.SmallScale
                    Material.background: activeFocus ? parent.Material.accent : undefined
                    KeyNavigation.right: separateNoButton
                    Keys.onReturnPressed: clicked()
                    Keys.onEscapePressed: separateSessionStopWindow.visible = false
                    onClicked: {
                        separateSessionStopWindow.closeAction = 1;
                        separateSessionStopWindow.visible = false;
                    }
                }

                Button {
                    id: separateNoButton
                    Layout.preferredWidth: 200
                    Layout.minimumHeight: 80
                    Layout.maximumHeight: 80
                    text: qsTr("No")
                    font.pixelSize: 24
                    Material.roundedScale: Material.SmallScale
                    Material.background: activeFocus ? parent.Material.accent : undefined
                    KeyNavigation.left: separateSleepButton
                    Keys.onReturnPressed: clicked()
                    Keys.onEscapePressed: separateSessionStopWindow.visible = false
                    onClicked: {
                        separateSessionStopWindow.closeAction = 2;
                        separateSessionStopWindow.visible = false;
                    }
                }
            }
        }
    }

    Dialog {
        id: sessionPinDialog
        parent: Overlay.overlay
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) / 2)
        title: qsTr("Console Login PIN")
        modal: true
        closePolicy: Popup.NoAutoClose
        standardButtons: Dialog.Ok | Dialog.Cancel
        onAboutToShow: {
            standardButton(Dialog.Ok).enabled = Qt.binding(function() {
                return pinField.acceptableInput;
            });
            view.grabInput(pinField);
            sessionPinDialogActive = true;
            view.updateOverlayInteractionActive();
        }
        onClosed: {
            view.releaseInput();
            sessionPinDialogActive = false;
            view.updateOverlayInteractionActive();
        }
        onAccepted: Chiaki.enterPin(pinField.text)
        onRejected: Chiaki.stopSession(false)
        Material.roundedScale: Material.MediumScale

        TextField {
            id: pinField
            echoMode: Chiaki.settings.streamerMode ? TextInput.Password : TextInput.Normal
            implicitWidth: 200
            validator: RegularExpressionValidator { regularExpression: /[0-9]{4}/ }
            Keys.onReturnPressed: {
                if(sessionPinDialog.standardButton(Dialog.Ok).enabled)
                    sessionPinDialog.standardButton(Dialog.Ok).clicked()
            }
        }
    }

    Window {
        id: separateSessionPinWindow
        readonly property int dialogWidth: 360
        readonly property int dialogHeight: 220
        visible: false
        flags: Qt.Dialog | Qt.FramelessWindowHint
        color: "transparent"
        transientParent: view.hostWindow
        modality: Qt.ApplicationModal
        x: separateDialogX
        y: separateDialogY
        width: dialogWidth
        height: dialogHeight

        onVisibleChanged: {
            if (visible) {
                separatePinField.text = "";
                view.updateSeparateDialogGeometry(width, height);
                requestActivate();
                view.grabInput(separatePinField);
            } else {
                view.releaseInput();
            }
            view.updateOverlayInteractionActive();
        }

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: Material.background
            border.color: "#666666"
            border.width: 1
        }

        ColumnLayout {
            anchors {
                fill: parent
                margins: 24
            }

            Label {
                Layout.alignment: Qt.AlignCenter
                text: qsTr("Console Login PIN")
                font.bold: true
                font.pixelSize: 24
            }

            TextField {
                id: separatePinField
                Layout.topMargin: 20
                Layout.fillWidth: true
                echoMode: Chiaki.settings.streamerMode ? TextInput.Password : TextInput.Normal
                validator: RegularExpressionValidator { regularExpression: /[0-9]{4}/ }
                Keys.onReturnPressed: if (acceptableInput) separatePinOkButton.clicked()
                Keys.onEscapePressed: separateSessionPinWindow.visible = false
            }

            RowLayout {
                Layout.topMargin: 20
                Layout.alignment: Qt.AlignRight
                spacing: 16

                Button {
                    text: qsTr("Cancel")
                    Keys.onReturnPressed: clicked()
                    onClicked: {
                        separateSessionPinWindow.visible = false;
                        Chiaki.stopSession(false);
                    }
                }

                Button {
                    id: separatePinOkButton
                    text: qsTr("OK")
                    enabled: separatePinField.acceptableInput
                    Keys.onReturnPressed: clicked()
                    onClicked: {
                        const pin = separatePinField.text;
                        separateSessionPinWindow.visible = false;
                        Chiaki.enterPin(pin);
                    }
                }
            }
        }
    }

    Timer {
        id: closeTimer
        interval: 2000
        onTriggered: root.showMainView()
    }

    Connections {
        target: Chiaki

        function onSessionChanged() {
            if (!Chiaki.session) {
                if (view.insidLaunching)
                    view.insidFinishLaunch();
                // the player left or was thrown out: the console restarts, «Играть» waits a minute
                if (Chiaki.insidBookingId > 0 && !Chiaki.insidWaking)
                    Chiaki.insidLastExitAt = Date.now();
                if (view.insidClosing) {
                    // keep "the game is closing" on screen at least ~2 seconds in total
                    insidFinishTimer.interval = Math.max(50, 2000 - (Date.now() - view.insidClosingSince));
                    insidFinishTimer.start();
                } else if (errorTitleLabel.text)
                    closeTimer.start();
                else if (Chiaki.insidWaking) {
                    // the app tries again by itself: keep the splash until the next attempt starts
                } else
                    root.showMainView();
            } else {
                sessionError = false;
                errorTitleLabel.text = "";
                errorTextLabel.text = "";
                sessionLoading = !(Chiaki.window.loadingTransitionComplete || (Chiaki.settings.audioVideoDisabled & 0x02));
                view.insidPrepareLaunch();
            }
        }

        function onSessionError(title, text) {
            sessionError = true;
            sessionLoading = false;
            errorTitleLabel.text = title;
            errorTextLabel.text = text;
            // an INSID player needs time to read what happened (the text is in Russian)
            closeTimer.interval = Chiaki.insidBookingId > 0 ? 9000 : 2000;
            closeTimer.start();
        }

        // the stream broke mid-game: get a fresh «Играть» from the server and connect again
        function onInsidReconnectNeeded() {
            view.insidReconnectAskedAt = Date.now();
            insidOverlay.reconnect();
        }

        // tell the server, so the owner sees it in the admin (and gets a Telegram)
        function onInsidConnectFailed(code, text, attempts, duringGame) {
            insidOverlay.reportPlayError(code, text, attempts, duringGame);
        }

        function onSessionPinDialogRequested() {
            if (sessionPinDialog.opened || separateSessionPinWindow.visible)
                return;
            menuController.close();
            if (useSeparateMenuWindow)
                separateSessionPinWindow.visible = true;
            else
                sessionPinDialog.open();
            Chiaki.window.requestOverlayUpdate();
        }

        function onSessionStopDialogRequested() {
            // INSID: no "sleep or not?" question — show the closing screen and close the app
            menuController.close();
            view.endGame(true);
        }
    }

    Connections {
        target: Chiaki.window

        function onLoadingTransitionCompleteChanged() {
            if (Chiaki.window.loadingTransitionComplete) {
                sessionLoading = false;
                Chiaki.window.noteLoadingTransitionComplete();
                Chiaki.window.requestOverlayUpdate();
            } else if (Chiaki.session) {
                sessionLoading = !(Chiaki.settings.audioVideoDisabled & 0x02);
            }
        }

        function onMenuRequested() {
            if (sessionPinDialog.opened || sessionStopDialog.opened || separateSessionPinWindow.visible || separateSessionStopWindow.visible)
                return;
            menuController.toggle();
            Chiaki.window.requestOverlayUpdate();
        }
    }
    Connections {
        target: Chiaki

        function onSessionChanged() {
            if (!Chiaki.session)
                menuController.close();
        }
    }
    Connections {
        target: Chiaki.session

        function onConnectedChanged() {
            if (Chiaki.settings.audioVideoDisabled & 0x02)
                sessionLoading = false;
        }
    }

    // INSID: time left of the booking, warning, automatic stop
    InsidStreamOverlay {
        id: insidOverlay
        anchors.fill: parent
        z: 1000
        separateMode: view.useSeparateMenuWindow
        hostWindow: view.hostWindow
        windowX: view.separateStatsX
        windowY: view.separateStatsY
        windowWidth: view.separateStatsWidth
        onTimeUp: {
            Chiaki.insidEndReason = "time";
            view.endGame(false);
        }
    }

    // INSID: hold Esc for 3 seconds — menu with "free the cursor" and "end the game"
    InsidHints {
        anchors.fill: parent
        z: 1440
        separateMode: view.useSeparateMenuWindow
        hostWindow: view.hostWindow
        windowX: view.separateStatsX
        windowY: view.separateStatsY
        windowWidth: view.separateStatsWidth
        windowHeight: view.separateStatsHeight
        blocked: view.insidClosing || view.sessionLoading || view.insidLaunching || Chiaki.insidWaking
                 || gameMenu.open || keysPanel.open || Chiaki.insidBookingId <= 0
    }
    InsidKeysPanel {
        id: keysPanel
        anchors.fill: parent
        z: 1450
        separateMode: view.useSeparateMenuWindow
        hostWindow: view.hostWindow
        windowX: view.separateStatsX
        windowY: view.separateStatsY
        windowWidth: view.separateStatsWidth
        windowHeight: view.separateStatsHeight
        blocked: view.insidClosing || view.sessionLoading || view.insidLaunching || Chiaki.insidWaking
                 || gameMenu.open || Chiaki.insidBookingId <= 0
    }
    InsidGameMenu {
        id: gameMenu
        anchors.fill: parent
        z: 1500
        separateMode: view.useSeparateMenuWindow
        hostWindow: view.hostWindow
        windowX: view.separateStatsX
        windowY: view.separateStatsY
        windowWidth: view.separateStatsWidth
        windowHeight: view.separateStatsHeight
        blocked: view.insidClosing || view.sessionLoading || view.insidLaunching || Chiaki.insidWaking
        onEndGameRequested: view.endGame(false)
    }
}
