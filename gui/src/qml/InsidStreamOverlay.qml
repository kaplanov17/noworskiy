// INSID: time left while playing a booking.
// - small timer in the top right corner;
// - a banner that stays on screen for the last 10 minutes;
// - when the next hour is also booked, the session is extended automatically;
// - when time is up, the stream is stopped and the app shows "time is over".
// With the OpenGL renderer overlays can't be drawn over the video, so the same
// content is shown in a small transparent window on top (like chiaki-ng's menus).

import QtQuick
import QtQuick.Window

import org.streetpea.chiaking

Item {
    id: ov

    property bool separateMode: false
    property var hostWindow: null
    property int windowX: 0
    property int windowY: 0
    property int windowWidth: 0

    readonly property bool active: Chiaki.insidEndsAt > 0 && Chiaki.session !== null
    property real now: Date.now()
    readonly property real remaining: Math.max(0, (Chiaki.insidEndsAt - now) / 1000)
    readonly property bool warn: active && remaining <= Chiaki.insidWarnSeconds
    property bool extending: false
    signal timeUp()
    property int extendCheckedFor: 0

    function api(method, path, body, onOk, onErr) {
        let xhr = new XMLHttpRequest();
        xhr.open(method, Chiaki.settings.insidServer + "/api/v1" + path);
        xhr.setRequestHeader("Content-Type", "application/json");
        xhr.setRequestHeader("Authorization", "Bearer " + Chiaki.settings.insidToken);
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            let data = null;
            try { data = JSON.parse(xhr.responseText); } catch (e) { data = null; }
            if (xhr.status >= 200 && xhr.status < 300 && data)
                onOk(data);
            else if (onErr)
                onErr();
        };
        xhr.send(body ? JSON.stringify(body) : "");
    }

    // The picture was lost mid-game: ask the server for «Играть» again (the gate lets the current
    // address in — it may have changed, e.g. cable → Wi-Fi → mobile) and reconnect. While the
    // internet is still down the request fails: try again every 5 s for 90 s.
    property bool reconnectBusy: false
    property real reconnectUntil: 0
    function reconnect() {
        if (reconnectBusy || Chiaki.insidBookingId <= 0)
            return;
        reconnectBusy = true;
        if (reconnectUntil < Date.now())
            reconnectUntil = Date.now() + 90000;
        let xhr = new XMLHttpRequest();
        xhr.open("POST", Chiaki.settings.insidServer + "/api/v1/play");
        xhr.setRequestHeader("Content-Type", "application/json");
        xhr.setRequestHeader("Authorization", "Bearer " + Chiaki.settings.insidToken);
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            let data = null;
            try { data = JSON.parse(xhr.responseText); } catch (e) { data = null; }
            if (xhr.status >= 200 && xhr.status < 300 && data) {
                reconnectBusy = false;
                reconnectUntil = 0;
                let skew = data.server_time - Date.now() / 1000;
                Chiaki.insidEndsAt = (data.ends_at - skew) * 1000;
                if (!Chiaki.insidReconnect(data))
                    Chiaki.insidReconnectFailed("Не получилось переподключиться к приставке. Нажмите «Играть», чтобы вернуться в игру — время брони идёт.");
            } else if (xhr.status >= 400 && xhr.status < 500) {
                // the server answered no (the booking is over, …): nothing to wait for
                reconnectBusy = false;
                reconnectUntil = 0;
                Chiaki.insidReconnectFailed((data && data.detail) ? String(data.detail)
                                            : "Не получилось вернуться в игру. Нажмите «Играть» на главном экране.");
            } else if (Date.now() < reconnectUntil) {
                reconnectRetry.start();     // no internet yet
            } else {
                reconnectBusy = false;
                reconnectUntil = 0;
                Chiaki.insidReconnectFailed("Интернет так и не появился. Когда он вернётся, нажмите «Играть» — время брони идёт.");
            }
        };
        xhr.send(JSON.stringify({booking_id: Chiaki.insidBookingId}));
    }
    Timer {
        id: reconnectRetry
        interval: 5000
        onTriggered: { ov.reconnectBusy = false; ov.reconnect(); }
    }

    // The game did not start (or the stream broke): the admin shows it in the booking's row.
    function reportPlayError(code, text, attempts, duringGame) {
        if (Chiaki.insidBookingId <= 0)
            return;
        api("POST", "/play-error", {booking_id: Chiaki.insidBookingId, code: String(code).substring(0, 80),
                                    text: String(text).substring(0, 300), attempts: attempts, during_game: duringGame},
            function() { }, function() { });
    }

    // If the player also booked the next hour(s), move the end without stopping the game.
    function tryExtend() {
        if (extending || extendCheckedFor === Chiaki.insidBookingId)
            return;
        extending = true;
        api("GET", "/me", null, function(me) {
            let skew = me.server_time - Date.now() / 1000;
            let endServer = Chiaki.insidEndsAt / 1000 + skew;
            let next = null;
            for (let i = 0; i < (me.bookings || []).length; i++) {
                let b = me.bookings[i];
                if (b.id !== Chiaki.insidBookingId && Math.abs(b.start - endServer) < 90) {
                    next = b;
                    break;
                }
            }
            if (!next) {
                extendCheckedFor = Chiaki.insidBookingId;
                extending = false;
                return;
            }
            api("POST", "/play", {booking_id: next.id}, function(data) {
                let skew2 = data.server_time - Date.now() / 1000;
                Chiaki.insidBookingId = next.id;
                Chiaki.insidEndsAt = (data.ends_at - skew2) * 1000;
                extending = false;
            }, function() {
                extending = false;
            });
        }, function() {
            extending = false;
        });
    }

    // Every two minutes (and when the warning is about to show) ask the server when the game ends:
    // an hour bought during the game extends it, a cancelled one shortens it.
    property bool statusBusy: false
    function refreshEnd() {
        if (statusBusy || Chiaki.insidBookingId <= 0)
            return;
        statusBusy = true;
        api("GET", "/play-status?booking_id=" + Chiaki.insidBookingId, null, function(data) {
            statusBusy = false;
            if (!data.ends_at || !data.server_time || Chiaki.insidEndsAt <= 0)
                return;
            let skew = data.server_time - Date.now() / 1000;
            let end = (data.ends_at - skew) * 1000;
            if (Math.abs(end - Chiaki.insidEndsAt) > 5000)
                Chiaki.insidEndsAt = end;
        }, function() {
            statusBusy = false;
        });
    }
    property bool warnChecked: false
    onWarnChanged: {
        if (warn && !warnChecked) {
            warnChecked = true;
            refreshEnd();
        } else if (!warn) {
            warnChecked = false;
        }
    }
    Timer {
        interval: 120000
        repeat: true
        running: ov.active
        onTriggered: ov.refreshEnd()
    }

    Timer {
        interval: 1000
        repeat: true
        running: ov.active
        onTriggered: {
            ov.now = Date.now();
            if (ov.remaining <= 150)
                ov.tryExtend();
            if (ov.remaining <= 0 && !ov.extending) {
                Chiaki.insidEndsAt = 0;
                ov.timeUp();   // StreamView shows "the game is closing" and puts the console to sleep
            }
            Chiaki.window.requestOverlayUpdate();
        }
    }

    component Content: Item {
        id: content
        property real remaining: 0
        property bool warn: false

        function twoDigits(n) {
            return (n < 10 ? "0" : "") + n;
        }
        function clock(sec) {
            sec = Math.floor(sec);
            let h = Math.floor(sec / 3600);
            let m = Math.floor((sec % 3600) / 60);
            let s = sec % 60;
            return (h > 0 ? h + ":" + twoDigits(m) : m) + ":" + twoDigits(s);
        }

        Rectangle {
            id: timerPill
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 18
            height: 40
            width: timerText.implicitWidth + 32
            radius: 20
            // quiet while there is plenty of time; bright again in the last minutes
            color: content.warn ? Qt.rgba(1.0, 0.24, 0.5, 0.85) : Qt.rgba(0.06, 0.02, 0.12, 0.28)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, content.warn ? 0.18 : 0.08)
            Text {
                id: timerText
                anchors.centerIn: parent
                text: "Осталось " + content.clock(content.remaining)
                color: content.warn ? "white" : Qt.rgba(1, 1, 1, 0.6)
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }
        }

        Rectangle {
            visible: content.warn
            anchors.top: parent.top
            anchors.topMargin: 18
            anchors.horizontalCenter: parent.horizontalCenter
            height: 48
            width: Math.min(parent.width - 260, warnText.implicitWidth + 48)
            radius: 24
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#ff3d7f" }
                GradientStop { position: 1.0; color: "#ff8a3d" }
            }
            SequentialAnimation on opacity {
                loops: Animation.Infinite
                running: content.warn
                NumberAnimation { from: 1.0; to: 0.75; duration: 900; easing.type: Easing.InOutSine }
                NumberAnimation { from: 0.75; to: 1.0; duration: 900; easing.type: Easing.InOutSine }
            }
            Text {
                id: warnText
                anchors.centerIn: parent
                text: "Осталось " + Math.max(1, Math.ceil(content.remaining / 60)) + " мин — сохранитесь. Чтобы продлить время, нажмите F1 и выберите «Забронировать время»"
                color: "white"
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }
        }
    }

    Content {
        anchors.fill: parent
        visible: ov.active && !ov.separateMode
        remaining: ov.remaining
        warn: ov.warn
    }

    Window {
        visible: ov.active && ov.separateMode && ov.windowWidth > 0
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus
        color: "transparent"
        transientParent: ov.hostWindow
        x: ov.windowX
        y: ov.windowY
        width: ov.windowWidth
        height: 90
        Content {
            anchors.fill: parent
            remaining: ov.remaining
            warn: ov.warn
        }
    }
}
