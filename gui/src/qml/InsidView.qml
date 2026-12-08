// INSID: account, "my games" and the booking schedule.
// Talks to the INSID server (Chiaki.settings.insidServer + /api/v1).

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import org.streetpea.chiaking

Pane {
    id: view
    padding: 0
    focus: true

    property string page: Chiaki.settings.insidToken ? "home" : "login"
    property bool busy: false
    property string errorText: ""
    property string infoText: ""
    property bool registerMode: false
    property string consoleKeys: ""

    property var bookings: []
    property var slots: []
    property int pricePerHour: 0
    property int maxHours: 12
    property real skew: 0                          // server clock minus this computer's clock, seconds
    property real nowTs: Date.now() / 1000

    property string selectedDay: ""
    property int selectedIndex: -1
    property int selectedHours: 1

    Component.onCompleted: {
        consoleKeys = Chiaki.insidConsoleKeys();
        if (page === "home")
            refreshMe();
    }
    StackView.onActivated: forceActiveFocus(Qt.TabFocusReason)

    // ---------- server ----------
    function api(method, path, body, onOk, onErr) {
        busy = true;
        let xhr = new XMLHttpRequest();
        xhr.open(method, Chiaki.settings.insidServer + "/api/v1" + path);
        xhr.setRequestHeader("Content-Type", "application/json");
        xhr.setRequestHeader("X-Insid-Device", "INSID " + Qt.platform.os);
        if (Chiaki.settings.insidToken)
            xhr.setRequestHeader("Authorization", "Bearer " + Chiaki.settings.insidToken);
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            busy = false;
            let data = null;
            try { data = JSON.parse(xhr.responseText); } catch (e) { data = null; }
            if (xhr.status >= 200 && xhr.status < 300) {
                if (data && data.server_time)
                    skew = data.server_time - Date.now() / 1000;
                nowTs = Date.now() / 1000 + skew;
                onOk(data || {});
                return;
            }
            let msg;
            if (xhr.status === 0)
                msg = "Нет связи с сервером. Проверьте интернет и попробуйте ещё раз.";
            else if (data && typeof data.detail === "string")
                msg = data.detail;
            else if (data && data.detail)
                msg = "Проверьте введённые данные.";
            else
                msg = "Ошибка сервера (" + xhr.status + "). Попробуйте позже.";
            if (xhr.status === 401 && path !== "/login" && path !== "/register") {
                forgetLogin();
                msg = "Войдите ещё раз.";
            }
            if (onErr)
                onErr(msg, xhr.status);
            else
                errorText = msg;
        };
        xhr.send(body ? JSON.stringify(body) : "");
    }

    function doAuth() {
        errorText = "";
        infoText = "";
        let email = emailField.text.trim();
        let password = passwordField.text;
        if (!email || !password) {
            errorText = "Введите почту и пароль.";
            return;
        }
        if (registerMode) {
            if (password.length < 6) {
                errorText = "Пароль должен быть не короче 6 символов.";
                return;
            }
            if (password !== password2Field.text) {
                errorText = "Пароли не совпадают.";
                return;
            }
        }
        api("POST", registerMode ? "/register" : "/login", {email: email, password: password}, function(data) {
            Chiaki.settings.insidToken = data.token;
            Chiaki.settings.insidEmail = data.user.email;
            passwordField.text = "";
            password2Field.text = "";
            page = "home";
            refreshMe();
        });
    }

    function forgetLogin() {
        Chiaki.settings.insidToken = "";
        bookings = [];
        page = "login";
    }

    function logout() {
        errorText = "";
        infoText = "";
        api("POST", "/logout", null, function() {}, function() {});
        forgetLogin();
    }

    function refreshMe() {
        api("GET", "/me", null, function(data) {
            bookings = data.bookings || [];
            if (data.user)
                Chiaki.settings.insidEmail = data.user.email;
        });
    }

    function openSchedule() {
        errorText = "";
        infoText = "";
        page = "schedule";
        selectedIndex = -1;
        loadSchedule();
    }

    function loadSchedule() {
        api("GET", "/schedule", null, function(data) {
            slots = data.slots || [];
            pricePerHour = data.price_per_hour || 0;
            maxHours = data.max_hours || 12;
            let days = dayList();
            if (days.indexOf(selectedDay) < 0) {
                selectedDay = days.length ? days[0] : "";
                for (let i = 0; i < slots.length; i++) {
                    if (slots[i].free) {
                        selectedDay = dayKey(slots[i].start);
                        break;
                    }
                }
            }
            if (selectedIndex >= slots.length)
                selectedIndex = -1;
        });
    }

    function book() {
        if (selectedIndex < 0)
            return;
        let s = slots[selectedIndex];
        let summary = selectionText();
        api("POST", "/bookings", {start: s.start, hours: selectedHours}, function(data) {
            selectedIndex = -1;
            page = "home";
            infoText = "Готово! Бронь: " + summary + ".";
            refreshMe();
        }, function(msg, status) {
            errorText = msg;
            if (status === 409 || status === 400)
                loadSchedule();
        });
    }

    // ---------- time and text ----------
    function dayKey(ts) {
        return Qt.formatDate(new Date(ts * 1000), "yyyy-MM-dd");
    }

    function dayLabel(key) {
        let today = dayKey(nowTs);
        let tomorrow = dayKey(nowTs + 86400);
        let parts = key.split("-");
        let d = new Date(parseInt(parts[0]), parseInt(parts[1]) - 1, parseInt(parts[2]), 12, 0, 0);
        let text = d.toLocaleDateString(Qt.locale("ru_RU"), "ddd, d MMM");
        if (key === today)
            return "Сегодня, " + text;
        if (key === tomorrow)
            return "Завтра, " + text;
        return text;
    }

    function fmtTime(ts) {
        return Qt.formatTime(new Date(ts * 1000), "HH:mm");
    }

    function plural(n, one, few, many) {
        let m10 = n % 10, m100 = n % 100;
        if (m10 === 1 && m100 !== 11)
            return one;
        if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14))
            return few;
        return many;
    }

    function fmtDuration(sec) {
        sec = Math.max(0, Math.round(sec));
        let h = Math.floor(sec / 3600);
        let m = Math.floor((sec % 3600) / 60);
        if (h > 0)
            return h + " ч " + m + " мин";
        return Math.max(1, m) + " мин";
    }

    function bookingTitle(b) {
        let start = Math.max(b.start, 0);
        return dayLabel(dayKey(start)) + ", " + fmtTime(start) + "–" + fmtTime(b.end);
    }

    function bookingStatus(b) {
        if (nowTs >= b.start)
            return "Идёт сейчас · осталось " + fmtDuration(b.end - nowTs);
        return "Начнётся через " + fmtDuration(b.start - nowTs);
    }

    // ---------- schedule selection ----------
    function dayList() {
        let out = [];
        for (let i = 0; i < slots.length; i++) {
            let k = dayKey(slots[i].start);
            if (out.indexOf(k) < 0)
                out.push(k);
        }
        return out;
    }

    function dayIndexes(key) {
        let out = [];
        for (let i = 0; i < slots.length; i++)
            if (dayKey(slots[i].start) === key)
                out.push(i);
        return out;
    }

    function maxRun(i) {
        // how many free hours in a row starting at slot i
        let n = 0;
        for (let j = i; j < slots.length && n < maxHours; j++) {
            if (!slots[j].free)
                break;
            if (j > i && slots[j].start !== slots[j - 1].end)
                break;
            n++;
        }
        return n;
    }

    function selectSlot(i) {
        errorText = "";
        if (selectedIndex >= 0 && i > selectedIndex && i - selectedIndex < maxRun(selectedIndex)) {
            selectedHours = i - selectedIndex + 1;     // second click extends the range
            return;
        }
        if (selectedIndex === i && selectedHours === 1) {
            selectedIndex = -1;                        // click again to unselect
            return;
        }
        selectedIndex = i;
        selectedHours = 1;
    }

    function inSelection(i) {
        return selectedIndex >= 0 && i >= selectedIndex && i < selectedIndex + selectedHours;
    }

    function totalPrice() {
        let sum = 0;
        for (let j = selectedIndex; j >= 0 && j < selectedIndex + selectedHours && j < slots.length; j++)
            sum += slots[j].price;
        return sum;
    }

    function selectionText() {
        if (selectedIndex < 0 || selectedIndex >= slots.length)
            return "";
        let first = slots[selectedIndex];
        let last = slots[Math.min(slots.length - 1, selectedIndex + selectedHours - 1)];
        let start = Math.max(first.start, nowTs);
        return dayLabel(dayKey(first.start)) + ", " + fmtTime(start) + "–" + fmtTime(last.end)
            + " (" + selectedHours + " " + plural(selectedHours, "час", "часа", "часов") + ")";
    }

    Timer {
        interval: 15000
        running: view.visible
        repeat: true
        onTriggered: view.nowTs = Date.now() / 1000 + view.skew
    }
    Timer {
        interval: 60000
        running: view.visible && view.page === "home"
        repeat: true
        onTriggered: view.refreshMe()
    }

    // ---------- screen ----------
    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.implicitHeight + 80
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { }

        ColumnLayout {
            id: content
            width: Math.min(flick.width - 48, 920)
            x: (flick.width - width) / 2
            y: 32
            spacing: 16

            RowLayout {
                Layout.fillWidth: true
                spacing: 14
                Label {
                    text: "INSID"
                    font.pixelSize: 44
                    font.bold: true
                    color: Material.accent
                }
                Label {
                    text: "игра на PS5 со своего компьютера"
                    opacity: 0.7
                    Layout.alignment: Qt.AlignBottom
                    Layout.bottomMargin: 8
                }
                Item { Layout.fillWidth: true }
                Label {
                    visible: view.page !== "login"
                    text: Chiaki.settings.insidEmail
                    opacity: 0.7
                    elide: Text.ElideMiddle
                    Layout.maximumWidth: 260
                }
                Button {
                    visible: view.page !== "login"
                    text: "Выйти"
                    flat: true
                    onClicked: view.logout()
                }
            }

            Label {
                visible: text !== ""
                text: view.errorText
                color: "#ff7b72"
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Label {
                visible: text !== ""
                text: view.infoText
                color: "#5fd38d"
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            // ----- login / registration -----
            ColumnLayout {
                visible: view.page === "login"
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Math.min(460, content.width)
                Layout.topMargin: 30
                spacing: 12

                Label {
                    text: view.registerMode ? "Регистрация" : "Вход"
                    font.pixelSize: 30
                    font.bold: true
                }
                TextField {
                    id: emailField
                    Layout.fillWidth: true
                    placeholderText: "Почта"
                    inputMethodHints: Qt.ImhEmailCharactersOnly | Qt.ImhNoAutoUppercase
                    text: Chiaki.settings.insidEmail
                    onAccepted: passwordField.forceActiveFocus()
                }
                TextField {
                    id: passwordField
                    Layout.fillWidth: true
                    placeholderText: "Пароль"
                    echoMode: TextInput.Password
                    onAccepted: view.registerMode ? password2Field.forceActiveFocus() : view.doAuth()
                }
                TextField {
                    id: password2Field
                    visible: view.registerMode
                    Layout.fillWidth: true
                    placeholderText: "Пароль ещё раз"
                    echoMode: TextInput.Password
                    onAccepted: view.doAuth()
                }
                Button {
                    Layout.fillWidth: true
                    text: view.busy ? "Подождите…" : (view.registerMode ? "Зарегистрироваться" : "Войти")
                    highlighted: true
                    enabled: !view.busy
                    onClicked: view.doAuth()
                }
                Button {
                    Layout.fillWidth: true
                    flat: true
                    text: view.registerMode ? "Уже есть аккаунт? Войти" : "Нет аккаунта? Зарегистрироваться"
                    onClicked: {
                        view.registerMode = !view.registerMode;
                        view.errorText = "";
                    }
                }
            }

            // ----- my games -----
            ColumnLayout {
                visible: view.page === "home"
                Layout.fillWidth: true
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: "Мои игры"
                        font.pixelSize: 30
                        font.bold: true
                    }
                    Item { Layout.fillWidth: true }
                    Button {
                        text: "Забронировать время"
                        highlighted: true
                        onClicked: view.openSchedule()
                    }
                }

                Label {
                    visible: view.bookings.length === 0
                    text: view.busy ? "Загружаю…" : "Брони пока нет. Нажмите «Забронировать время», выберите день и часы."
                    opacity: 0.7
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Repeater {
                    model: view.bookings
                    delegate: Frame {
                        required property var modelData
                        Layout.fillWidth: true
                        RowLayout {
                            width: parent.width
                            spacing: 16
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                Label {
                                    text: view.bookingTitle(modelData)
                                    font.bold: true
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }
                                Label {
                                    text: view.bookingStatus(modelData)
                                    color: view.nowTs >= modelData.start ? "#5fd38d" : Material.foreground
                                    opacity: view.nowTs >= modelData.start ? 1.0 : 0.7
                                }
                            }
                            Label {
                                text: modelData.price + "\u00a0₽"
                                opacity: 0.7
                            }
                        }
                    }
                }
            }

            // ----- schedule -----
            ColumnLayout {
                visible: view.page === "schedule"
                Layout.fillWidth: true
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    Button {
                        text: "← Назад"
                        flat: true
                        onClicked: {
                            view.page = "home";
                            view.errorText = "";
                            view.refreshMe();
                        }
                    }
                    Label {
                        text: "Выберите время"
                        font.pixelSize: 30
                        font.bold: true
                    }
                }

                Label {
                    text: "Нажмите на час начала. Нужно больше часа — нажмите ещё и на последний час."
                          + (view.pricePerHour ? " Цена часа: " + view.pricePerHour + "\u00a0₽." : "")
                    opacity: 0.7
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: view.dayList()
                        delegate: Button {
                            required property string modelData
                            text: view.dayLabel(modelData)
                            font.capitalization: Font.MixedCase
                            highlighted: modelData === view.selectedDay
                            onClicked: {
                                view.selectedDay = modelData;
                                view.selectedIndex = -1;
                            }
                        }
                    }
                }

                GridLayout {
                    id: hoursGrid
                    Layout.fillWidth: true
                    columns: Math.max(3, Math.floor(width / 140))
                    rowSpacing: 4
                    columnSpacing: 8
                    Repeater {
                        model: view.dayIndexes(view.selectedDay)
                        delegate: Button {
                            required property int modelData
                            readonly property var slot: view.slots[modelData]
                            readonly property bool partial: slot.start < view.nowTs
                            Layout.fillWidth: true
                            Layout.preferredWidth: (hoursGrid.width - (hoursGrid.columns - 1) * hoursGrid.columnSpacing) / hoursGrid.columns
                            Layout.preferredHeight: 76
                            enabled: slot.free && !view.busy
                            highlighted: view.inSelection(modelData)
                            font.capitalization: Font.MixedCase
                            text: (partial ? "сейчас" : view.fmtTime(slot.start)) + "\n" + (slot.free ? slot.price + "\u00a0₽" : "занято")
                            onClicked: view.selectSlot(modelData)
                        }
                    }
                }

                Label {
                    visible: view.slots.length > 0 && view.dayIndexes(view.selectedDay).length === 0
                    text: "На этот день свободного времени нет."
                    opacity: 0.7
                }

                Frame {
                    visible: view.selectedIndex >= 0
                    Layout.fillWidth: true
                    RowLayout {
                        width: parent.width
                        spacing: 16
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            Label {
                                text: view.selectionText()
                                font.bold: true
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }
                            Label {
                                text: "Время идёт с начала брони, даже если вы зайдёте позже."
                                opacity: 0.7
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }
                        }
                        Label {
                            text: view.totalPrice() + "\u00a0₽"
                            font.pixelSize: 28
                            font.bold: true
                        }
                        Button {
                            text: "Забронировать"
                            highlighted: true
                            enabled: !view.busy
                            onClicked: view.book()
                        }
                    }
                }
            }

            Label {
                visible: view.consoleKeys !== "" && view.page !== "schedule"
                Layout.topMargin: 30
                text: "<a href=\"copy\">Для администратора: скопировать ключи приставки</a>"
                textFormat: Text.StyledText
                linkColor: Material.accent
                opacity: 0.6
                font.pixelSize: 15
                onLinkActivated: {
                    Chiaki.copyText(view.consoleKeys);
                    view.errorText = "";
                    view.infoText = "Ключи приставки скопированы. Откройте админку, раздел «Приставки», вставьте их в поле «Ключи подключения» и нажмите «Сохранить».";
                }
            }
        }
    }
}
