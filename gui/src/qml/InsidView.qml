// INSID: account, "my games" and the booking schedule.
// Talks to the INSID server (Chiaki.settings.insidServer + /api/v1).
// Look: warm sunset, palms, glass cards. All artwork is our own (insid/*.svg).

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import org.streetpea.chiaking

Item {
    id: view
    focus: true

    // ---------- state ----------
    property string page: Chiaki.settings.insidToken ? "home" : "login"
    property bool busy: false
    property bool registerMode: false
    property bool agreeOffer: false
    property bool agreeData: false
    property bool codeStep: false         // registration / new password: waiting for the code from the email
    property bool resetMode: false        // "Забыли пароль?": set a new password with a code from the email
    property string codeEmail: ""
    property int resendLeft: 0            // seconds until "send the code again" works

    property var bookings: []
    property var slots: []
    property int pricePerHour: 0
    property int maxHours: 12
    property real skew: 0                          // server clock minus this computer's clock, seconds
    property real nowTs: Date.now() / 1000

    property string selectedDay: ""
    property int selectedIndex: -1
    property int selectedHours: 1

    property string toastText: ""
    property bool toastError: false
    property bool timeOverVisible: false
    property bool keysSynced: false
    property bool paymentsOn: false
    property int waitingBookingId: 0
    property var cancelTarget: null
    property var discountList: []         // [{hours, percent}] from the server
    property var info: ({})               // price, discounts, support contacts for the home screen
    property bool controlsVisible: false
    property bool pinging: false
    // on the Mac some keys are different (Option, Command, fn), the hints follow
    readonly property bool mac: Qt.platform.os === "osx" || Qt.platform.os === "macos"
    property var pingResult: null         // {ms, text}
    readonly property var keysShort: [
        { k: "W A S D", a: "ходьба" }, { k: "Мышь", a: "камера" },
        { k: "ЛКМ", a: "стрельба" }, { k: "ПКМ", a: "прицел" },
        { k: "Shift", a: "бег" }, { k: "Пробел", a: "прыжок" },
        { k: "F", a: "сесть в машину, взять, открыть" }, { k: "T", a: "телефон" }
    ]
    readonly property var keysFoot: [
        { k: "W A S D", a: "ходьба" }, { k: "Мышь", a: "камера" }, { k: "ЛКМ", a: "стрельба" },
        { k: "ПКМ", a: "прицел" }, { k: "Shift", a: "бег, ещё раз — спринт" }, { k: "Пробел", a: "прыжок, залезть" },
        { k: "C", a: "присесть, скрытность" }, { k: "E", a: "удар" }, { k: "R", a: "перезарядка" },
        { k: "F", a: "сесть в машину, взять, открыть" }, { k: "Q", a: "укрытие" }, { k: mac ? "Tab" : "Caps Lock", a: "выбор оружия" },
        { k: "X", a: "посмотреть назад" }, { k: "M", a: "карта и меню" }, { k: "V", a: "вернуть транспорт на трассу" },
        { k: "T", a: "телефон" }, { k: "← →", a: "держать: радио / напарник" }, { k: "Z", a: "суперспособность (L3 + R3)" }, { k: "Esc", a: "пауза и карта" },
        { k: "Esc (держать 1,5 с)", a: "меню: выйти из игры" }, { k: mac ? "Ctrl + Option" : "Ctrl + Alt", a: "освободить курсор" }
    ]
    readonly property var keysCar: [
        { k: "W", a: "газ" }, { k: "S", a: "тормоз, задний ход" },
        { k: "A D", a: "руль" }, { k: "Пробел", a: "ручник" }, { k: "ЛКМ", a: "стрельба из машины" },
        { k: "ПКМ", a: "прицел" }, { k: "F", a: "выйти из машины" }, { k: "Shift", a: "гудок, нитро" }, { k: "E", a: "хилка" }, { k: "F", a: "если клавиатура не работает" },
        { k: mac ? "fn + F9 / F10" : "F9 / F10", a: "чувствительность мыши" }, { k: mac ? "⌘ + Tab" : "Alt + Tab", a: "свернуть, игра не прервётся" },
        { k: mac ? "Ctrl + ⌘ + F" : "F11 / Alt + Enter", a: "полный экран / окно" }
    ]
    property string newBuild: ""          // a newer app build is published (its commit)
    property string newBuildUrl: ""
    property bool newBuildLater: false
    // the app updates itself on Windows ("Обновить"), elsewhere the new version is downloaded in the browser
    readonly property bool canSelfUpdate: Chiaki.insidCanSelfUpdate()
    property bool updating: false
    property real updateProgress: 0
    property string newVersion: ""        // the version number of the newer build, e.g. "0.11"
    property bool autoUpdateFailed: false // the automatic update failed once: then the strip with the button is shown
    function startUpdate() {
        if (updating || !canSelfUpdate || newBuild === "")
            return;
        updating = true;
        updateProgress = 0;
        Chiaki.insidSelfUpdate(newBuildUrl);
    }
    // a newer version installs itself as soon as it is known, but only on the start / sign-in page (never in a game)
    function maybeAutoUpdate() {
        // a test build for the owner is never replaced by itself
        if (Chiaki.insidVersion.indexOf("test") >= 0)
            return;
        if (newBuild !== "" && canSelfUpdate && !autoUpdateFailed && visible && (page === "home" || page === "login"))
            startUpdate();
    }
    onPageChanged: maybeAutoUpdate()
    onVisibleChanged: maybeAutoUpdate()
    Connections {
        target: Chiaki
        function onInsidUpdateProgress(fraction) { view.updateProgress = fraction; }
        function onInsidUpdateFailed(message) {
            view.updating = false;
            view.autoUpdateFailed = true;
            view.toast(message, true);
        }
    }
    property string paymentUrl: ""
    property string waitingSummary: ""
    property real waitingSince: 0

    readonly property bool wide: width >= 980
    // an empty family made the Mac pick a fallback font with very wide spaces (text looked stretched):
    // always name a real font — on the Mac "Helvetica Neue", which every Mac has
    function firstFont(names) {
        let all = Qt.fontFamilies();
        for (let n of names)
            if (all.indexOf(n) >= 0)
                return n;
        return Qt.application.font.family;
    }
    readonly property string headFont: firstFont(["Bahnschrift", "Segoe UI", "Helvetica Neue", "Arial"])
    readonly property string bodyFont: firstFont(["Segoe UI", "Helvetica Neue", "Arial"])

    Component.onCompleted: {
        emailField.input.text = Chiaki.settings.insidEmail;
        // a new player (no e-mail remembered on this computer) starts on "create an account"; "sign in" is the link below
        if (!Chiaki.settings.insidEmail && page === "login")
            registerMode = true;
        // back from a game: show "time is over" if the booking ran out
        if (Chiaki.insidEndReason === "time")
            timeOverVisible = true;
        Chiaki.insidEndReason = "";
        Chiaki.insidEndsAt = 0;
        if (page === "home")
            refreshMe();
        checkUpdate();
        loadInfo();
    }

    // No e-mail sending yet: a password is reset by support, so send the player there.
    // the same rule as on the server (the server also turns down the most common passwords)
    function weakPassword(pw) {
        if (pw.length < 8)
            return "Пароль должен быть не короче 8 символов.";
        if (!/[A-Za-zА-Яа-яЁё]/.test(pw) || !/[0-9]/.test(pw))
            return "В пароле нужны и буквы, и цифры.";
        return "";
    }

    function forgotPassword() {
        resetMode = true;
        registerMode = false;
        codeStep = false;
        toastText = "";
        emailField.input.forceActiveFocus();
    }

    // the server has no mailbox set up: send the player to support as before
    function forgotViaSupport() {
        let sup = info.support || {};
        if (sup.telegram_url)
            Qt.openUrlExternally(sup.telegram_url);
        else if (sup.email)
            Qt.openUrlExternally("mailto:" + sup.email + "?subject=" + encodeURIComponent("INSID: сброс пароля"));
        else
            Qt.openUrlExternally(Chiaki.settings.insidServer + "/contacts");
        toast("Напиши нам почту от аккаунта — поможем сбросить пароль.", false);
    }

    function doReset() {
        let email = emailField.input.text.trim();
        if (!email) {
            toast("Введи почту от аккаунта.", true);
            return;
        }
        let body = {email: email};
        if (codeStep) {
            let code = codeField.input.text.replace(/\D/g, "");
            if (code.length !== 6) {
                toast("Введи 6 цифр из письма.", true);
                return;
            }
            if (weakPassword(passwordField.input.text)) {
                toast(weakPassword(passwordField.input.text), true);
                return;
            }
            if (passwordField.input.text !== password2Field.input.text) {
                toast("Пароли не совпадают.", true);
                return;
            }
            body.code = code;
            body.password = passwordField.input.text;
        }
        api("POST", "/password-reset", body, function(data) {
            if (data.need_code) {
                passwordField.input.text = "";
                password2Field.input.text = "";
                showCodeStep(data);
                return;
            }
            Chiaki.settings.insidToken = data.token;
            Chiaki.settings.insidEmail = data.user.email;
            passwordField.input.text = "";
            password2Field.input.text = "";
            codeField.input.text = "";
            codeStep = false;
            resetMode = false;
            page = "home";
            refreshMe();
            toast("Пароль изменён. На других устройствах войди заново с новым паролем.", false);
        }, function(msg, status) {
            if (status === 503)
                forgotViaSupport();
            else
                toast(msg, true);
        });
    }

    function loadInfo() {
        api("GET", "/info", null, function(d) {
            info = d;
            if (d.discounts)
                discountList = d.discounts;
        }, function() { }, true);
    }

    function pingVerdict(ms) {
        if (ms <= 50)
            return "Отлично — играть будет комфортно.";
        if (ms <= 90)
            return "Хорошо — задержка почти не заметна.";
        if (ms <= 140)
            return "Нормально — в стрельбе может немного ощущаться.";
        return "Задержка большая — картинка может отставать от ваших действий. Советуем подключить компьютер к роутеру кабелем и выключить YouTube, торренты и загрузки.";
    }

    // Six tiny requests to the server in Astana (next to the consoles); the first one also opens
    // the connection, so the best of the other five is the delay of the line itself.
    function checkConnection() {
        if (pinging)
            return;
        pinging = true;
        pingResult = null;
        let times = [];
        let n = 0;
        let one = function() {
            let xhr = new XMLHttpRequest();
            let t0 = Date.now();
            xhr.open("GET", Chiaki.settings.insidServer + "/api/v1/ping?n=" + n + "&t=" + t0);
            xhr.onreadystatechange = function() {
                if (xhr.readyState !== XMLHttpRequest.DONE)
                    return;
                if (xhr.status === 200)
                    times.push(Date.now() - t0);
                n++;
                if (n < 6) {
                    one();
                    return;
                }
                pinging = false;
                if (times.length < 2) {
                    pingResult = { ms: -1, text: "Нет связи с сервером. Проверь интернет." };
                    return;
                }
                times.shift();
                let ms = Math.min.apply(null, times);
                pingResult = { ms: ms, text: pingVerdict(ms) };
            };
            xhr.send();
        };
        one();
    }

    // Is a newer INSID published? Builds made outside GitHub don't know their commit and never ask.
    function checkUpdate() {
        if (!Chiaki.insidBuild)
            return;
        api("GET", "/app-version", null, function(d) {
            // only ever forward: with version numbers on both sides the published one must be higher
            // (right after a release the server may still name the previous build for a few minutes)
            let newer = (d.version && Chiaki.insidVersion) ? parseFloat(d.version) > parseFloat(Chiaki.insidVersion)
                                                          : (!Chiaki.insidVersion && d.build && d.build !== Chiaki.insidBuild);
            if (newer) {
                newBuild = d.build;
                newVersion = d.version || "";
                newBuildUrl = d.download_url || (Chiaki.settings.insidServer + "/download");
                maybeAutoUpdate();
            }
        }, function() { }, true);
    }
    Timer {
        id: resendTimer
        interval: 1000
        repeat: true
        onTriggered: {
            view.resendLeft = Math.max(0, view.resendLeft - 1);
            if (view.resendLeft === 0)
                stop();
        }
    }

    Timer {
        interval: 30 * 60 * 1000
        running: true
        repeat: true
        onTriggered: view.checkUpdate()
    }
    StackView.onActivated: forceActiveFocus(Qt.TabFocusReason)

    // Admin only: copy the console keys of this computer (one-time setup per console).
    Shortcut {
        sequence: "Ctrl+Shift+K"
        onActivated: {
            let keys = Chiaki.insidConsoleKeys();
            if (keys) {
                Chiaki.copyText(keys);
                view.toast("Ключи приставки скопированы. Вставьте их в админке: «Приставки» → «Ключи подключения» → «Сохранить».", false);
            } else {
                view.toast("На этом компьютере нет подключённой приставки.", true);
            }
        }
    }

    // ---------- server ----------
    function api(method, path, body, onOk, onErr, quiet) {
        if (!quiet)
            busy = true;
        let xhr = new XMLHttpRequest();
        xhr.open(method, Chiaki.settings.insidServer + "/api/v1" + path);
        xhr.setRequestHeader("Content-Type", "application/json");
        xhr.setRequestHeader("X-Insid-Device", "INSID " + Qt.platform.os);
        xhr.setRequestHeader("X-Insid-Install", Chiaki.settings.insidInstallId);
        if (Chiaki.settings.insidToken)
            xhr.setRequestHeader("Authorization", "Bearer " + Chiaki.settings.insidToken);
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (!quiet)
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
                msg = "Нет связи с сервером. Проверь интернет и попробуй ещё раз.";
            else if (data && typeof data.detail === "string")
                msg = data.detail;
            else if (data && data.detail)
                msg = "Проверь введённые данные.";
            else
                msg = "Ошибка сервера (" + xhr.status + "). Попробуй позже.";
            if (xhr.status === 401 && path !== "/login" && path !== "/register") {
                forgetLogin();
                msg = "Войди ещё раз.";
            }
            if (onErr)
                onErr(msg, xhr.status);
            else
                toast(msg, true);
        };
        xhr.send(body ? JSON.stringify(body) : "");
    }

    function toast(text, isError) {
        toastText = text;
        toastError = isError;
        toastTimer.restart();
    }

    function doAuth() {
        if (resetMode) {
            doReset();
            return;
        }
        let email = emailField.input.text.trim();
        let password = passwordField.input.text;
        if (!email || !password) {
            toast("Введи почту и пароль.", true);
            return;
        }
        if (registerMode && !codeStep) {
            if (weakPassword(password)) {
                toast(weakPassword(password), true);
                return;
            }
            if (password !== password2Field.input.text) {
                toast("Пароли не совпадают.", true);
                return;
            }
            if (!agreeOffer) {
                toast("Отметь галочку про оферту.", true);
                return;
            }
            if (!agreeData) {
                toast("Отметь галочку про согласие на обработку данных.", true);
                return;
            }
        }
        let body = {email: email, password: password};
        if (registerMode) {
            body.agree_offer = agreeOffer;
            body.agree_data = agreeData;
        }
        if (registerMode && codeStep) {
            let code = codeField.input.text.replace(/\D/g, "");
            if (code.length !== 6) {
                toast("Введи 6 цифр из письма.", true);
                return;
            }
            body.code = code;
        }
        api("POST", registerMode ? "/register" : "/login", body, function(data) {
            if (data.need_code) {
                showCodeStep(data);
                return;
            }
            let fresh = registerMode;
            Chiaki.settings.insidToken = data.token;
            Chiaki.settings.insidEmail = data.user.email;
            passwordField.input.text = "";
            password2Field.input.text = "";
            codeField.input.text = "";
            codeStep = false;
            registerMode = false;
            toastText = "";
            page = "home";
            refreshMe();
            if (fresh)
                openSchedule();       // a new player goes straight to picking a time
        });
    }

    function showCodeStep(data) {
        codeStep = true;
        codeEmail = data.email || emailField.input.text.trim();
        resendLeft = data.resend_in || 60;
        resendTimer.restart();
        codeField.input.text = "";
        codeField.input.forceActiveFocus();
        toast("Код отправлен на " + codeEmail + ". Проверь и папку «Спам».", false);
    }

    function resendCode() {
        if (resendLeft > 0 || busy)
            return;
        if (resetMode) {
            api("POST", "/password-reset", {email: emailField.input.text.trim()},
                function(data) { if (data.need_code) showCodeStep(data); });
            return;
        }
        api("POST", "/register", {email: emailField.input.text.trim(), password: passwordField.input.text,
                                  agree_offer: agreeOffer, agree_data: agreeData},
            function(data) { if (data.need_code) showCodeStep(data); });
    }

    function leaveCodeStep() {
        codeStep = false;
        codeField.input.text = "";
        toastText = "";
        emailField.input.forceActiveFocus();
    }

    function forgetLogin() {
        root.insidAdmin = false;
        Chiaki.settings.insidToken = "";
        bookings = [];
        page = "login";
    }

    function logout() {
        api("POST", "/logout", null, function() {}, function() {});
        forgetLogin();
    }

    function refreshMe() {
        api("GET", "/me", null, function(data) {
            bookings = data.bookings || [];
            if (data.user) {
                Chiaki.settings.insidEmail = data.user.email;
                root.insidAdmin = !!data.user.admin;
                if (data.user.admin)
                    syncConsoleKeys();
            }
        });
    }

    // The owner's app hands the server the keys of the console registered on this computer,
    // so the server can give them to players during their bookings.
    function syncConsoleKeys() {
        if (keysSynced)
            return;
        keysSynced = true;
        let keys = Chiaki.insidConsoleKeys();
        if (!keys)
            return;
        api("POST", "/console-keys", {keys: keys}, function(d) {
            if (d.saved && d.profile)
                toast("Профиль «" + d.profile + "» на приставке «" + d.console + "» добавлен. Его получит следующий новый игрок — со своими сохранениями.", false);
            else if (d.saved)
                toast("Приставка «" + d.console + "» подключена к серверу. Теперь по брони можно играть.", false);
        }, function(msg) { });
    }

    function canCancel(b) {
        return b && b.cancel_until !== undefined && nowTs < b.cancel_until;
    }

    function cancelBooking(b) {
        api("POST", "/bookings/" + b.id + "/cancel", null, function(data) {
            cancelTarget = null;
            toast(data.refunded ? "Бронь отменена. Деньги вернутся на карту — обычно от нескольких минут до пары дней."
                                : "Бронь отменена.", false);
            refreshMe();
        }, function(msg) {
            cancelTarget = null;
            toast(msg, true);
            refreshMe();
        });
    }

    function canPlay(b) {
        return b && nowTs >= b.start - 120 && nowTs < b.end;
    }

    // The console restarts between two games (it goes to sleep and wakes up again, ~35 s). The server
    // ends every game 35 s before its booking ends, so the next player starts right on time; after the
    // player left or was thrown out, «Играть» waits those 35 s too.
    readonly property int consoleRestartSeconds: 35
    function startWait(b) {
        return b ? Math.max(0, Math.ceil(b.start - nowTs)) : 0;
    }
    function exitWait() {
        if (!(Chiaki.insidLastExitAt > 0))
            return 0;
        return Math.max(0, Math.ceil((Chiaki.insidLastExitAt + consoleRestartSeconds * 1000) / 1000 - (nowTs - skew)));
    }
    function playWait(b) {
        return Math.max(startWait(b), exitWait());
    }
    function playWaitNotice(b) {
        if (!canPlay(b) || playWait(b) <= 0)
            return "";
        if (exitWait() >= startWait(b))
            return "Подождите немного — приставка перезагружается";
        return "";
    }
    function playLabel(b) {
        let w = playWait(b);
        if (w <= 0)
            return "Играть";
        return "Играть через " + Math.floor(w / 60) + ":" + pad2(w % 60);
    }

    function play(b) {
        if (playWait(b) > 0) {
            toast(playWaitNotice(b) || "Ещё рано: игра начнётся в назначенное время.", false);
            return;
        }
        api("POST", "/play", {booking_id: b.id}, function(data) {
            Chiaki.insidBookingId = b.id;
            Chiaki.insidWarnSeconds = data.warn_before_end || 600;
            Chiaki.insidEndReason = "";
            // the app starts GTA VI by itself (the admin can turn this off)
            Chiaki.insidAutostart = !(data.stream && data.stream.autostart === false);
            let pr = data.profile || {};
            Chiaki.insidProfileNote = pr.personal ? ""
                : pr.reason === "no_free" ? "Сегодня все личные профили заняты — ты играешь в общем, прогресс не закрепится за тобой."
                : pr.reason === "other_console" ? "Эта игра без сохранений: твой профиль сейчас на другой приставке."
                : "";
            Chiaki.insidEndsAt = (data.ends_at - skew) * 1000;
            if (!Chiaki.insidConnect(data)) {
                Chiaki.insidEndsAt = 0;
                toast("Не удалось подключиться к приставке. Напиши в поддержку.", true);
                // the admin sees it in the booking's row (e.g. the console's keys are incomplete)
                api("POST", "/play-error", {booking_id: b.id, code: "app: no keys or address",
                                            text: "Приложение не смогло начать подключение: от сервера пришли неполные данные приставки.",
                                            attempts: 0}, function() { }, function() { }, true);
            }
        });
    }

    // ---- quality of each game: sampled once a second, sent to the server when the game ends ----
    property var stats: null

    function statsStart() {
        stats = {booking_id: Chiaki.insidBookingId, seconds: 0, loss_sum: 0, loss_max: 0, rate_sum: 0,
                 rate_min: 0, rate_n: 0, bad_seconds: 0, frames_lost: 0};
    }

    function statsSend() {
        let s = stats;
        stats = null;
        if (!s || s.seconds < 10 || !s.booking_id)
            return;
        api("POST", "/session-stats", {
            booking_id: s.booking_id,
            seconds: s.seconds,
            loss_avg: s.loss_sum / s.seconds,
            loss_max: s.loss_max,
            bitrate_avg: s.rate_n ? s.rate_sum / s.rate_n : 0,
            bitrate_min: s.rate_min,
            bad_seconds: s.bad_seconds,
            frames_lost: s.frames_lost
        }, function() {}, function() {}, true);
    }

    Timer {
        interval: 1000
        repeat: true
        running: Chiaki.session !== null && Chiaki.insidBookingId > 0
        onRunningChanged: {
            if (running)
                view.statsStart();
            else
                view.statsSend();
        }
        onTriggered: {
            let s = view.stats;
            let ses = Chiaki.session;
            if (!s || !ses || !ses.connected)
                return;
            let loss = ses.averagePacketLoss || 0;
            let rate = ses.measuredBitrate || 0;
            s.seconds += 1;
            s.loss_sum += loss;
            s.loss_max = Math.max(s.loss_max, loss);
            if (loss > 0.02)
                s.bad_seconds += 1;
            if (rate > 0) {
                s.rate_sum += rate;
                s.rate_n += 1;
                s.rate_min = s.rate_min > 0 ? Math.min(s.rate_min, rate) : rate;
            }
            s.frames_lost = ses.framesLost || 0;
        }
    }

    function openSchedule() {
        toastText = "";
        page = "schedule";
        selectedIndex = -1;
        loadSchedule();
    }

    function loadSchedule() {
        api("GET", "/schedule", null, function(data) {
            slots = data.slots || [];
            discountList = data.discounts || [];
            pricePerHour = data.price_per_hour || 0;
            maxHours = data.max_hours || 12;
            paymentsOn = !!data.payments;
            let days = dayList();
            if (days.indexOf(selectedDay) < 0) {
                selectedDay = days.length ? days[0] : "";
                for (let i = 0; i < slots.length; i++) {
                    if (slots[i].free || slots[i].no_saves) {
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
        let summary = selectionTitle();
        api("POST", "/bookings", {start: s.start, hours: selectedHours, without_saves: slotKind(s) === "nosave"}, function(data) {
            if (data.payment_url) {
                // pay in the browser; the app checks the payment itself
                paymentUrl = data.payment_url;
                waitingSummary = summary;
                waitingSince = Date.now();
                waitingBookingId = data.booking.id;
                Qt.openUrlExternally(paymentUrl);
                return;
            }
            selectedIndex = -1;
            page = "home";
            toast("Готово! Бронь: " + summary + ".", false);
            refreshMe();
        }, function(msg, status) {
            toast(msg, true);
            if (status === 400)
                loadSchedule();
        });
    }

    // ---------- time and text ----------
    function pad2(n) {
        return (n < 10 ? "0" : "") + n;
    }

    // every time is shown in the player's own local time (the zone set on their computer)
    function zoned(ts) {
        return new Date(ts * 1000);
    }

    function dayKey(ts) {
        let d = zoned(ts);
        return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate());
    }

    function keyDate(key) {
        let p = key.split("-");
        return new Date(parseInt(p[0]), parseInt(p[1]) - 1, parseInt(p[2]), 12, 0, 0);
    }

    function relDay(key) {
        if (key === dayKey(nowTs))
            return "Сегодня";
        if (key === dayKey(nowTs + 86400))
            return "Завтра";
        return "";
    }

    function weekdayShort(key) {
        let rel = relDay(key);
        return rel ? rel : keyDate(key).toLocaleDateString(Qt.locale("ru_RU"), "ddd");
    }

    function dateShort(key) {
        return keyDate(key).toLocaleDateString(Qt.locale("ru_RU"), "d MMM");
    }

    function shortDay(key) {
        let rel = relDay(key);
        return rel ? rel : keyDate(key).toLocaleDateString(Qt.locale("ru_RU"), "ddd, d MMM");
    }

    function dayLabel(key) {
        let rel = relDay(key);
        let text = keyDate(key).toLocaleDateString(Qt.locale("ru_RU"), "ddd, d MMM");
        return rel ? rel + ", " + text : text;
    }

    function fmtTime(ts) {
        let d = zoned(ts);
        return pad2(d.getHours()) + ":" + pad2(d.getMinutes());
    }

    function plural(n, one, few, many) {
        let m10 = n % 10, m100 = n % 100;
        if (m10 === 1 && m100 !== 11)
            return one;
        if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14))
            return few;
        return many;
    }

    function hoursText(n) {
        return n + " " + plural(n, "час", "часа", "часов");
    }

    function fmtDuration(sec) {
        sec = Math.max(0, Math.round(sec));
        let h = Math.floor(sec / 3600);
        let m = Math.floor((sec % 3600) / 60);
        if (h > 0)
            return h + " ч " + m + " мин";
        return Math.max(1, m) + " мин";
    }

    function bookingHours(b) {
        return Math.max(1, Math.round((b.end - b.start) / 3600));
    }

    function nextBooking() {
        return bookings.length ? bookings[0] : null;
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

    // own: with the player's saves; nosave: their profile is busy, another console without saves
    function slotKind(s) {
        return s.free ? "own" : (s.no_saves ? "nosave" : "busy");
    }

    function anyNoSaves() {
        for (let i = 0; i < slots.length; i++)
            if (!slots[i].free && slots[i].no_saves)
                return true;
        return false;
    }

    function selectionNoSaves() {
        return selectedIndex >= 0 && selectedIndex < slots.length && slotKind(slots[selectedIndex]) === "nosave";
    }

    function maxRun(i) {
        let n = 0;
        let k = slotKind(slots[i]);
        for (let j = i; j < slots.length && n < maxHours; j++) {
            if (k === "busy" || slotKind(slots[j]) !== k)
                break;
            if (j > i && slots[j].start !== slots[j - 1].end)
                break;
            n++;
        }
        return n;
    }

    // Click an hour after the chosen ones to extend; click the last chosen hour to drop it;
    // click a chosen hour in the middle to end the booking there; click elsewhere to start over.
    function selectSlot(i) {
        let last = selectedIndex + selectedHours - 1;
        if (selectedIndex >= 0 && i === last) {
            selectedHours -= 1;
            if (selectedHours === 0)
                selectedIndex = -1;
        } else if (selectedIndex >= 0 && i >= selectedIndex && i < last) {
            selectedHours = i - selectedIndex + 1;
        } else if (selectedIndex >= 0 && i > last && i - selectedIndex < maxRun(selectedIndex)) {
            selectedHours = i - selectedIndex + 1;
        } else {
            selectedIndex = i;
            selectedHours = 1;
        }
    }

    function inSelection(i) {
        return selectedIndex >= 0 && i >= selectedIndex && i < selectedIndex + selectedHours;
    }

    function fullPrice() {
        let sum = 0;
        for (let j = selectedIndex; j >= 0 && j < selectedIndex + selectedHours && j < slots.length; j++)
            sum += slots[j].price;
        return sum;
    }

    function discountFor(hours) {
        let d = 0;
        for (let i = 0; i < discountList.length; i++)
            if (hours >= discountList[i].hours)
                d = discountList[i].percent;
        return d;
    }

    function totalPrice() {
        return Math.floor(fullPrice() * (100 - discountFor(selectedHours)) / 100 + 0.5);
    }

    function selectionTitle() {
        if (selectedIndex < 0 || selectedIndex >= slots.length)
            return "";
        let first = slots[selectedIndex];
        let last = slots[Math.min(slots.length - 1, selectedIndex + selectedHours - 1)];
        let start = Math.max(first.start, nowTs);
        return dayLabel(dayKey(first.start)) + " · " + fmtTime(start) + "–" + fmtTime(last.end);
    }

    Timer {
        interval: 1000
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

    // The moment a booking starts: a notification in the corner of the screen, if the player is not playing yet.
    property var startNoticed: ({})
    Timer {
        interval: 2000
        running: Chiaki.settings.insidToken !== ""
        repeat: true
        onTriggered: view.checkBookingStart()
    }
    function checkBookingStart() {
        if (Chiaki.session !== null)
            return;
        const t = Date.now() / 1000 + skew;
        for (let i = 0; i < bookings.length; i++) {
            const b = bookings[i];
            if (startNoticed[b.id] || t < b.start || t >= b.end)
                continue;
            startNoticed[b.id] = true;
            if (t - b.start > 90)
                continue;   // started a while ago (the app was opened later): no notification
            Chiaki.insidNotify("Ваша игра в INSID началась",
                               "Время уже идёт — предлагаем нажать «Играть» в приложении INSID.");
        }
    }
    Timer {
        interval: 3000
        repeat: true
        running: view.waitingBookingId > 0
        onTriggered: {
            if (Date.now() - view.waitingSince > 20 * 60 * 1000) {
                view.waitingBookingId = 0;
                view.toast("Оплата не пришла за 20 минут. Если деньги списались — напиши в поддержку.", true);
                return;
            }
            let id = view.waitingBookingId;
            view.api("GET", "/bookings/" + id, null, function(data) {
                if (view.waitingBookingId !== id)
                    return;
                let st = data.booking.status;
                if (st === "paid") {
                    view.waitingBookingId = 0;
                    view.selectedIndex = -1;
                    view.page = "home";
                    view.toast("Оплачено! Бронь: " + view.waitingSummary + ".", false);
                    view.refreshMe();
                } else if (st === "cancelled") {
                    view.waitingBookingId = 0;
                    view.toast("Оплата отменена. Время снова свободно.", true);
                    view.loadSchedule();
                } else if (st === "conflict" || st === "refunded") {
                    view.waitingBookingId = 0;
                    view.toast("Оплата прошла, но это время уже успели занять. Деньги возвращаются на карту — выбери другое время.", true);
                    view.loadSchedule();
                }
            }, function() { }, true);
        }
    }
    Timer {
        id: toastTimer
        interval: 6500
        onTriggered: view.toastText = ""
    }

    // ---------- building blocks ----------
    component PrimaryButton: AbstractButton {
        id: pb
        property bool big: false
        implicitHeight: big ? 58 : 48
        implicitWidth: Math.max(big ? 240 : 150, pbLabel.implicitWidth + 52)
        hoverEnabled: true
        opacity: enabled ? 1.0 : 0.5
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        contentItem: Text {
            id: pbLabel
            text: pb.text
            color: "white"
            font.family: Qt.fontFamilies().indexOf("Bahnschrift") >= 0 ? "Bahnschrift" : ""
            font.pixelSize: pb.big ? 20 : 17
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: height / 2
            scale: pb.pressed ? 0.97 : 1.0
            Behavior on scale { NumberAnimation { duration: 90 } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: pb.hovered ? "#ff5c98" : "#ff3d7f" }
                GradientStop { position: 1.0; color: pb.hovered ? "#ffab66" : "#ff8a3d" }
            }
        }
    }

    component GhostButton: AbstractButton {
        id: gb
        implicitHeight: 42
        implicitWidth: gbLabel.implicitWidth + 40
        hoverEnabled: true
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        contentItem: Text {
            id: gbLabel
            text: gb.text
            color: gb.hovered ? "white" : "#dccff2"
            font.pixelSize: 16
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: height / 2
            color: gb.hovered ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.16)
        }
    }

    component KeyCap: Rectangle {
        id: kc
        property string text: ""
        property real minWidth: 46
        implicitHeight: 30
        implicitWidth: Math.max(minWidth, kcText.implicitWidth + 18)
        width: implicitWidth
        height: implicitHeight
        radius: 8
        color: Qt.rgba(1, 1, 1, 0.09)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.20)
        Text {
            id: kcText
            anchors.centerIn: parent
            text: kc.text
            color: "white"
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
    }
    component InfoTitle: Column {
        property string text: ""
        property string note: ""
        spacing: 2
        Text {
            text: parent.text
            color: "white"
            font.family: Qt.fontFamilies().indexOf("Bahnschrift") >= 0 ? "Bahnschrift" : ""
            font.pixelSize: 22
            font.weight: Font.DemiBold
        }
        Text {
            text: parent.note
            color: "#a996c9"
            font.pixelSize: 14
        }
    }
    component Glass: Rectangle {
        radius: 24
        // dense enough that text stays readable over the pictures behind the cards
        color: Qt.rgba(0.085, 0.045, 0.155, 0.86)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.12)
    }

    component Field: Rectangle {
        id: fld
        property alias input: fieldInput
        property alias echoMode: fieldInput.echoMode
        property alias inputMethodHints: fieldInput.inputMethodHints
        property Item nextItem: null
        property string placeholder: ""
        property bool revealable: false      // password field with a "Показать" switch
        signal accepted()
        implicitHeight: 56
        radius: 18
        color: fieldInput.activeFocus ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.06)
        border.width: 1
        border.color: fieldInput.activeFocus ? "#ff5c98" : Qt.rgba(1, 1, 1, 0.12)
        Behavior on color { ColorAnimation { duration: 120 } }
        TextInput {
            id: fieldInput
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: fld.revealable ? 104 : 20
            verticalAlignment: TextInput.AlignVCenter
            color: "white"
            selectionColor: "#ff3d7f"
            selectedTextColor: "white"
            font.pixelSize: 18
            clip: true
            selectByMouse: true
            KeyNavigation.tab: fld.nextItem
            onAccepted: fld.accepted()
        }
        Text {
            anchors.left: parent.left
            anchors.leftMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            text: fld.placeholder
            color: "#8f7cb3"
            font.pixelSize: 18
            visible: fieldInput.text.length === 0
        }
        Text {
            visible: fld.revealable
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            text: fieldInput.echoMode === TextInput.Password ? "Показать" : "Скрыть"
            color: revealHover.hovered ? "white" : "#bfaedf"
            font.pixelSize: 15
            HoverHandler { id: revealHover; cursorShape: Qt.PointingHandCursor }
            TapHandler {
                onTapped: fieldInput.echoMode = fieldInput.echoMode === TextInput.Password ? TextInput.Normal : TextInput.Password
            }
        }
    }

    component Chip: Rectangle {
        id: chip
        property string text: ""
        property color textColor: "#dccff2"
        implicitHeight: 32
        implicitWidth: chipText.implicitWidth + 28
        radius: height / 2
        color: Qt.rgba(1, 1, 1, 0.08)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.12)
        Text {
            id: chipText
            anchors.centerIn: parent
            text: chip.text
            color: chip.textColor
            font.pixelSize: 14
            font.weight: Font.Medium
        }
    }

    component Hero: Item {
        id: hero
        property real darken: 0.0
        property bool showSun: false
        clip: true
        Image {
            id: heroImage
            anchors.fill: parent
            source: "insid/insid-sunset.svg"
            sourceSize.width: 1920
            sourceSize.height: 1200
            fillMode: Image.PreserveAspectCrop
            verticalAlignment: hero.showSun ? Image.AlignVCenter : Image.AlignBottom
            smooth: true
            // slow drift, like a camera breathing
            SequentialAnimation on scale {
                loops: Animation.Infinite
                running: hero.visible
                NumberAnimation { from: 1.0; to: 1.07; duration: 22000; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1.07; to: 1.0; duration: 22000; easing.type: Easing.InOutSine }
            }
        }
        Rectangle {
            anchors.fill: parent
            color: "#0d0619"
            opacity: hero.darken
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0.05, 0.02, 0.10, 0.45) }
                GradientStop { position: 0.35; color: Qt.rgba(0.05, 0.02, 0.10, 0.0) }
                GradientStop { position: 0.70; color: Qt.rgba(0.05, 0.02, 0.10, 0.25) }
                GradientStop { position: 1.0; color: "#0d0619" }
            }
        }
    }

    component TopBar: RowLayout {
        id: bar
        property bool showAccount: false
        spacing: 14
        Image {
            source: "insid/insid-logo.svg"
            sourceSize.width: 88
            sourceSize.height: 88
            Layout.preferredWidth: 44
            Layout.preferredHeight: 44
        }
        Text {
            text: "INSID"
            color: "white"
            font.family: Qt.fontFamilies().indexOf("Bahnschrift") >= 0 ? "Bahnschrift" : ""
            font.pixelSize: 28
            font.weight: Font.Bold
            font.letterSpacing: 3
        }
        Item { Layout.fillWidth: true }
        Chip {
            visible: bar.showAccount
            text: Chiaki.settings.insidEmail
            Layout.maximumWidth: 320
        }
        GhostButton {
            visible: bar.showAccount
            text: "Выйти"
            onClicked: bar.logoutRequested()
        }
        signal logoutRequested()
    }

    // ---------- background ----------
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#0d0619" }
            GradientStop { position: 0.6; color: "#0f0720" }
            GradientStop { position: 1.0; color: "#1a0b30" }
        }
    }
    Image {
        visible: view.page === "login"
        anchors.fill: parent
        source: "insid/insid-glow.svg"
        sourceSize.width: 1600
        sourceSize.height: 1000
        fillMode: Image.Stretch
        opacity: 0.9
    }

    // ---------- login / registration ----------
    Item {
        id: loginPage
        anchors.fill: parent
        visible: view.page === "login"

        Hero {
            id: loginHero
            anchors.left: parent.left
            anchors.top: parent.top
            width: view.wide ? parent.width * 0.58 : parent.width
            height: view.wide ? parent.height : Math.min(260, parent.height * 0.36)

            Rectangle {
                visible: view.wide
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * 0.35
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Qt.rgba(0.05, 0.02, 0.10, 0.0) }
                    GradientStop { position: 1.0; color: "#0d0619" }
                }
            }

            TopBar {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 32
            }

            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: view.wide ? 48 : 28
                spacing: 14
                Text {
                    text: "GTA VI без приставки"
                    color: "white"
                    font.family: view.headFont
                    font.pixelSize: view.wide ? 50 : 34
                    font.weight: Font.Bold
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                    Layout.maximumWidth: 640
                }
                Text {
                    visible: view.wide
                    text: "И без покупки игры. Бронируй час, жми «Играть» — и ты в Вайс-Сити. Прямо со своего компьютера, с клавиатурой и мышью."
                    color: "#e6dcf7"
                    font.family: view.bodyFont
                    font.pixelSize: 19
                    wrapMode: Text.WordWrap
                    lineHeight: 1.15
                    Layout.fillWidth: true
                    Layout.maximumWidth: 560
                }
                Flow {
                    visible: view.wide
                    spacing: 10
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    Chip { text: "Оплата по часам" }
                    Chip { text: "Клавиатура и мышь" }
                    Chip { text: "Игра уже куплена" }
                }
            }
        }

        Glass {
            id: loginCard
            width: Math.min(440, parent.width - 48)
            height: loginColumn.implicitHeight + 72
            x: view.wide ? loginHero.width + (parent.width - loginHero.width - width) / 2 : (parent.width - width) / 2
            y: view.wide ? (parent.height - height) / 2 : loginHero.height + 12
            color: Qt.rgba(0.10, 0.05, 0.18, 0.72)

            ColumnLayout {
                id: loginColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 36
                spacing: 14

                Text {
                    text: view.codeStep ? "Проверь почту" : (view.resetMode ? "Новый пароль" : (view.registerMode ? "Создай аккаунт" : "С возвращением"))
                    color: "white"
                    font.family: view.headFont
                    font.pixelSize: 32
                    font.weight: Font.Bold
                }
                Text {
                    text: view.codeStep
                          ? (view.resetMode ? "Мы отправили код из 6 цифр на " + view.codeEmail + ". Введи его и придумай новый пароль: от 8 символов, с буквами и цифрами."
                                            : "Мы отправили код из 6 цифр на " + view.codeEmail + ". Введи его ниже — и можно выбирать время.")
                          : (view.resetMode ? "Введи почту от аккаунта — пришлём код, чтобы задать новый пароль."
                             : (view.registerMode ? "Пароль — от 8 символов, с буквами и цифрами. Потом придёт код на почту — и можно выбирать время." : "Войди, чтобы бронировать время и играть."))
                    color: "#bfaedf"
                    font.family: view.bodyFont
                    font.pixelSize: 16
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                    Layout.bottomMargin: 8
                }
                Field {
                    id: emailField
                    visible: !view.codeStep
                    Layout.fillWidth: true
                    placeholder: "Почта"
                    inputMethodHints: Qt.ImhEmailCharactersOnly | Qt.ImhNoAutoUppercase
                    nextItem: passwordField.input
                    onAccepted: passwordField.input.forceActiveFocus()
                }
                Field {
                    id: codeField
                    visible: view.codeStep
                    Layout.fillWidth: true
                    placeholder: "Код из письма"
                    inputMethodHints: Qt.ImhDigitsOnly
                    input.maximumLength: 7
                    input.font.letterSpacing: 6
                    nextItem: view.resetMode ? passwordField.input : codeField.input
                    onAccepted: view.resetMode ? passwordField.input.forceActiveFocus() : view.doAuth()
                }
                Field {
                    id: passwordField
                    visible: view.resetMode ? view.codeStep : !view.codeStep
                    Layout.fillWidth: true
                    placeholder: view.resetMode ? "Новый пароль" : "Пароль"
                    echoMode: TextInput.Password
                    revealable: true
                    nextItem: (view.registerMode || view.resetMode) ? password2Field.input : emailField.input
                    onAccepted: (view.registerMode || view.resetMode) ? password2Field.input.forceActiveFocus() : view.doAuth()
                }
                Field {
                    id: password2Field
                    visible: view.resetMode ? view.codeStep : (view.registerMode && !view.codeStep)
                    Layout.fillWidth: true
                    placeholder: "Пароль ещё раз"
                    echoMode: TextInput.Password
                    revealable: true
                    nextItem: emailField.input
                    onAccepted: view.doAuth()
                }
                Repeater {
                    model: (view.registerMode && !view.codeStep && !view.resetMode) ? [
                        { key: "offer", text: "Я принимаю условия <a href='offer'>публичной оферты</a>" },
                        { key: "data", text: "Даю <a href='consent'>согласие на обработку персональных данных</a> и ознакомлен с <a href='privacy'>политикой конфиденциальности</a>" }
                    ] : []
                    delegate: RowLayout {
                        required property var modelData
                        readonly property bool on: modelData.key === "offer" ? view.agreeOffer : view.agreeData
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        spacing: 10
                        Rectangle {
                            Layout.alignment: Qt.AlignTop
                            Layout.topMargin: 1
                            width: 20; height: 20; radius: 5
                            color: parent.on ? "#ff5c8a" : "transparent"
                            border.color: parent.on ? "#ff5c8a" : "#8f7cb3"
                            border.width: 2
                            Text { anchors.centerIn: parent; text: "✓"; color: "white"; font.pixelSize: 14; font.bold: true; visible: parent.parent.on }
                            TapHandler {
                                cursorShape: Qt.PointingHandCursor
                                onTapped: {
                                    if (modelData.key === "offer") view.agreeOffer = !view.agreeOffer;
                                    else view.agreeData = !view.agreeData;
                                }
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.text
                            textFormat: Text.StyledText
                            wrapMode: Text.WordWrap
                            color: "#dccff2"
                            linkColor: "white"
                            font.pixelSize: 14
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            TapHandler {
                                onTapped: (point) => {
                                    let link = parent.linkAt(point.position.x, point.position.y);
                                    if (link) {
                                        Qt.openUrlExternally((Chiaki.settings.insidServer || "https://insid.kz") + "/" + link);
                                        return;
                                    }
                                    if (modelData.key === "offer") view.agreeOffer = !view.agreeOffer;
                                    else view.agreeData = !view.agreeData;
                                }
                            }
                        }
                    }
                }
                PrimaryButton {
                    big: true
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    text: view.busy ? "Секунду…"
                          : (view.resetMode ? (view.codeStep ? "Сменить пароль" : "Получить код")
                             : (view.codeStep ? "Подтвердить" : (view.registerMode ? "Получить код" : "Войти")))
                    enabled: !view.busy
                    onClicked: view.doAuth()
                }
                Text {
                    visible: view.codeStep
                    Layout.alignment: Qt.AlignHCenter
                    text: view.resendLeft > 0 ? "Отправить код ещё раз через " + view.resendLeft + " с" : "Отправить код ещё раз"
                    color: view.resendLeft > 0 ? "#8f7cb3" : (resendHover.hovered ? "white" : "#dccff2")
                    font.pixelSize: 15
                    font.underline: view.resendLeft === 0
                    HoverHandler { id: resendHover; cursorShape: view.resendLeft > 0 ? Qt.ArrowCursor : Qt.PointingHandCursor }
                    TapHandler { onTapped: view.resendCode() }
                }
                Text {
                    visible: !view.registerMode && !view.resetMode
                    Layout.alignment: Qt.AlignHCenter
                    text: "Забыли пароль?"
                    color: forgotHover.hovered ? "white" : "#bfaedf"
                    font.pixelSize: 15
                    font.underline: true
                    HoverHandler { id: forgotHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: view.forgotPassword() }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 4
                    text: view.codeStep ? "Ошибся в почте? <b>Изменить</b>"
                          : (view.resetMode ? "Вспомнил пароль? <b>Войти</b>"
                             : (view.registerMode ? "Уже есть аккаунт? <b>Войти</b>" : "Нет аккаунта? <b>Создать</b>"))
                    textFormat: Text.StyledText
                    color: "#dccff2"
                    font.pixelSize: 16
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        onTapped: {
                            if (view.codeStep) {
                                view.leaveCodeStep();
                                return;
                            }
                            if (view.resetMode) {
                                view.resetMode = false;
                                view.toastText = "";
                                return;
                            }
                            view.registerMode = !view.registerMode;
                            view.toastText = "";
                        }
                    }
                }
            }
        }
    }

    // ---------- home: next game + my games ----------
    Flickable {
        id: homePage
        anchors.fill: parent
        visible: view.page === "home"
        contentWidth: width
        contentHeight: Math.max(homeColumn.height + 60, height)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { }

        // the lower part of the page: a soft evening sky with palms. It belongs to the page,
        // so it moves together with the text when the page is scrolled.
        Item {
            width: homePage.width
            height: homePage.contentHeight
            Image {
                id: duskImage
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Math.max(homePage.height * 0.85, 560, parent.height - 420)
                source: "insid/insid-dusk.svg"
                sourceSize.width: 1920
                sourceSize.height: 1080
                fillMode: Image.PreserveAspectCrop
                verticalAlignment: Image.AlignBottom
                smooth: true
            }
            Rectangle {
                anchors.fill: duskImage
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#0d0619" }
                    GradientStop { position: 0.1; color: "#0d0619" }
                    GradientStop { position: 0.38; color: Qt.rgba(0.05, 0.024, 0.098, 0.5) }
                    GradientStop { position: 0.7; color: Qt.rgba(0.05, 0.024, 0.098, 0.12) }
                    GradientStop { position: 1.0; color: Qt.rgba(0.05, 0.024, 0.098, 0.0) }
                }
            }
        }

        Column {
            id: homeColumn
            width: homePage.width

            Hero {
                width: parent.width
                height: Math.max(340, Math.min(470, homePage.height * 0.62))

                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.rgba(0.05, 0.02, 0.10, 0.80) }
                        GradientStop { position: 0.6; color: Qt.rgba(0.05, 0.02, 0.10, 0.0) }
                    }
                }

                TopBar {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 32
                    showAccount: true
                    onLogoutRequested: view.logout()
                }

                ColumnLayout {
                    id: heroText
                    readonly property var next: view.nextBooking()
                    readonly property bool live: next !== null && view.nowTs >= next.start
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: view.wide ? 56 : 32
                    anchors.bottomMargin: 34
                    width: Math.min(parent.width - 64, 700)
                    spacing: 10

                    Chip {
                        text: heroText.live ? "● ИДЁТ СЕЙЧАС" : (heroText.next ? "СЛЕДУЮЩАЯ ИГРА" : "ИГРАЙ В GTA VI")
                        textColor: heroText.live ? "#41e6ff" : "#ffd08a"
                        color: heroText.live ? Qt.rgba(0.25, 0.9, 1.0, 0.14) : Qt.rgba(1, 0.6, 0.3, 0.14)
                        border.color: heroText.live ? Qt.rgba(0.25, 0.9, 1.0, 0.35) : Qt.rgba(1, 0.7, 0.4, 0.35)
                    }
                    Text {
                        text: heroText.live ? "Твоя игра уже идёт"
                              : (heroText.next ? view.shortDay(view.dayKey(heroText.next.start)) + ", " + view.fmtTime(heroText.next.start)
                                               : "Вайс-Сити ждёт.")
                        color: "white"
                        font.family: view.headFont
                        font.pixelSize: view.wide ? 52 : 38
                        font.weight: Font.Bold
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    Text {
                        text: heroText.live ? "Осталось " + view.fmtDuration(heroText.next.end - view.nowTs) + " · до " + view.fmtTime(heroText.next.end)
                              : (heroText.next ? "Через " + view.fmtDuration(heroText.next.start - view.nowTs) + " · " + view.hoursText(view.bookingHours(heroText.next))
                                               : "Выбери день и час — и играй в GTA VI со своего компьютера. Без приставки и покупки игры.")
                        color: "#e6dcf7"
                        font.family: view.bodyFont
                        font.pixelSize: 19
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    RowLayout {
                        Layout.topMargin: 10
                        spacing: 14
                        PrimaryButton {
                            big: true
                            visible: view.canPlay(heroText.next)
                            text: view.busy ? "Подключаю…" : view.playLabel(heroText.next)
                            enabled: !view.busy && view.playWait(heroText.next) <= 0
                            onClicked: view.play(heroText.next)
                        }
                        PrimaryButton {
                            big: true
                            visible: !view.canPlay(heroText.next)
                            text: "Забронировать время"
                            onClicked: view.openSchedule()
                        }
                        GhostButton {
                            visible: view.canPlay(heroText.next)
                            implicitHeight: 58
                            text: "Забронировать ещё"
                            onClicked: view.openSchedule()
                        }
                    }
                }
            }

            Column {
                id: homeList
                width: Math.min(1100, parent.width - (view.wide ? 112 : 48))
                x: (parent.width - width) / 2
                spacing: 14
                topPadding: 10

                Text {
                    text: "Мои брони"
                    color: "white"
                    font.family: view.headFont
                    font.pixelSize: 30
                    font.weight: Font.Bold
                }

                Glass {
                    visible: view.bookings.length === 0
                    width: homeList.width
                    height: 96
                    Text {
                        anchors.fill: parent
                        anchors.margins: 28
                        verticalAlignment: Text.AlignVCenter
                        text: view.busy ? "Загружаю…" : "Пока пусто. Забронируй первый час — это пара кликов."
                        color: "#bfaedf"
                        font.pixelSize: 18
                        wrapMode: Text.WordWrap
                    }
                }

                Repeater {
                    model: view.bookings
                    delegate: Glass {
                        id: card
                        required property var modelData
                        readonly property bool live: view.nowTs >= modelData.start
                        width: homeList.width
                        height: 104
                        border.color: live ? Qt.rgba(0.25, 0.9, 1.0, 0.45) : Qt.rgba(1, 1, 1, 0.10)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 20
                            anchors.rightMargin: 26
                            spacing: 20

                            Rectangle {
                                Layout.preferredWidth: 68
                                Layout.preferredHeight: 68
                                radius: 20
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: "#ff3d7f" }
                                    GradientStop { position: 1.0; color: "#ff8a3d" }
                                }
                                Column {
                                    anchors.centerIn: parent
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: view.keyDate(view.dayKey(card.modelData.start)).getDate()
                                        color: "white"
                                        font.family: view.headFont
                                        font.pixelSize: 28
                                        font.weight: Font.Bold
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: view.keyDate(view.dayKey(card.modelData.start)).toLocaleDateString(Qt.locale("ru_RU"), "MMM")
                                        color: "white"
                                        font.pixelSize: 13
                                        opacity: 0.9
                                    }
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Text {
                                    text: view.weekdayShort(view.dayKey(card.modelData.start)) + " · "
                                          + view.fmtTime(card.modelData.start) + "–" + view.fmtTime(card.modelData.end)
                                    color: "white"
                                    font.family: view.headFont
                                    font.pixelSize: 22
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Chip {
                                    text: card.live ? "● идёт сейчас · осталось " + view.fmtDuration(card.modelData.end - view.nowTs)
                                                    : "через " + view.fmtDuration(card.modelData.start - view.nowTs) + " · " + view.hoursText(view.bookingHours(card.modelData))
                                                      + (card.modelData.saves === false ? " · без сохранений" : "")
                                    textColor: card.live ? "#41e6ff" : "#dccff2"
                                    color: card.live ? Qt.rgba(0.25, 0.9, 1.0, 0.12) : Qt.rgba(1, 1, 1, 0.07)
                                }
                            }
                            AbstractButton {
                                id: cancelLink
                                visible: view.canCancel(card.modelData)
                                enabled: !view.busy
                                hoverEnabled: true
                                HoverHandler { cursorShape: Qt.PointingHandCursor }
                                onClicked: view.cancelTarget = card.modelData
                                contentItem: Text {
                                    text: "Отменить"
                                    color: cancelLink.hovered ? "white" : "#bfaedf"
                                    font.pixelSize: 15
                                    font.underline: true
                                }
                                background: Item {}
                            }
                            Text {
                                text: card.modelData.price + " ₽"
                                color: "white"
                                font.family: view.headFont
                                font.pixelSize: 22
                                font.weight: Font.DemiBold
                            }
                            PrimaryButton {
                                visible: view.canPlay(card.modelData)
                                text: view.playLabel(card.modelData)
                                enabled: !view.busy && view.playWait(card.modelData) <= 0
                                onClicked: view.play(card.modelData)
                            }
                        }
                    }
                }

                Text {
                    text: "Перед игрой"
                    topPadding: 26
                    color: "white"
                    font.family: view.headFont
                    font.pixelSize: 30
                    font.weight: Font.Bold
                }

                Grid {
                    id: infoGrid
                    width: homeList.width
                    columns: homeList.width >= 860 ? 2 : 1
                    columnSpacing: 14
                    rowSpacing: 14
                    readonly property real cardWidth: (width - (columns - 1) * columnSpacing) / columns
                    readonly property real cardHeight: 268

                    // controls
                    Glass {
                        width: infoGrid.cardWidth
                        height: infoGrid.cardHeight
                        Column {
                            anchors.fill: parent
                            anchors.margins: 26
                            spacing: 14
                            InfoTitle { text: "Управление"; note: "как в GTA V на ПК" }
                            Grid {
                                columns: 2
                                columnSpacing: 22
                                rowSpacing: 10
                                Repeater {
                                    model: view.keysShort
                                    delegate: Row {
                                        required property var modelData
                                        spacing: 10
                                        KeyCap { text: modelData.k }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.a
                                            color: "#d6c9ee"
                                            font.pixelSize: 15
                                        }
                                    }
                                }
                            }
                        }
                        GhostButton {
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 20
                            text: "Вся раскладка"
                            onClicked: view.controlsVisible = true
                        }
                    }

                    // price and discounts
                    Glass {
                        width: infoGrid.cardWidth
                        height: infoGrid.cardHeight
                        Column {
                            anchors.fill: parent
                            anchors.margins: 26
                            spacing: 14
                            InfoTitle { text: "Цены и скидки" }
                            Row {
                                spacing: 10
                                Text {
                                    text: (view.info.price_per_hour || view.pricePerHour || 150) + " ₽"
                                    color: "white"
                                    font.family: view.headFont
                                    font.pixelSize: 40
                                    font.weight: Font.Bold
                                }
                                Text {
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 7
                                    text: "за час"
                                    color: "#bfaedf"
                                    font.pixelSize: 17
                                }
                            }
                            Flow {
                                width: parent.width
                                spacing: 8
                                Repeater {
                                    model: view.discountList
                                    delegate: Chip {
                                        required property var modelData
                                        text: "от " + modelData.hours + " ч · −" + modelData.percent + "%"
                                        textColor: "#ffd08a"
                                        color: Qt.rgba(1, 0.6, 0.3, 0.12)
                                        border.color: Qt.rgba(1, 0.7, 0.4, 0.30)
                                    }
                                }
                            }
                            Text {
                                width: parent.width
                                text: view.discountList.length ? "Чем больше часов подряд, тем дешевле — скидка на всю бронь."
                                                               : "Платишь только за часы, которые бронируешь."
                                color: "#bfaedf"
                                font.pixelSize: 15
                                wrapMode: Text.WordWrap
                            }
                        }
                        GhostButton {
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 20
                            text: "Выбрать время"
                            onClicked: view.openSchedule()
                        }
                    }

                    // connection check
                    Glass {
                        width: infoGrid.cardWidth
                        height: infoGrid.cardHeight
                        Column {
                            anchors.fill: parent
                            anchors.margins: 26
                            spacing: 12
                            InfoTitle { text: "Проверка связи"; note: "задержка до нашего сервера" }
                            Text {
                                visible: view.pingResult !== null && view.pingResult.ms >= 0
                                text: view.pingResult && view.pingResult.ms >= 0 ? view.pingResult.ms + " мс" : ""
                                color: view.pingResult && view.pingResult.ms > 140 ? "#ffa24c" : "#41e6ff"
                                font.family: view.headFont
                                font.pixelSize: 40
                                font.weight: Font.Bold
                            }
                            Text {
                                width: parent.width
                                text: view.pinging ? "Меряю задержку до сервера…"
                                      : (view.pingResult ? view.pingResult.text
                                                         : "Узнай задержку до наших серверов — от неё зависит, насколько отзывчиво управление.")
                                color: "#d6c9ee"
                                font.pixelSize: 15
                                wrapMode: Text.WordWrap
                            }
                        }
                        PrimaryButton {
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            anchors.margins: 26
                            text: view.pinging ? "Проверяю…" : (view.pingResult ? "Проверить ещё раз" : "Проверить связь")
                            enabled: !view.pinging
                            onClicked: view.checkConnection()
                        }
                    }

                    // support
                    Glass {
                        width: infoGrid.cardWidth
                        height: infoGrid.cardHeight
                        Column {
                            anchors.fill: parent
                            anchors.margins: 26
                            spacing: 12
                            InfoTitle { text: "Поддержка" }
                            Text {
                                width: parent.width
                                text: "Не запускается, тормозит картинка или вопрос по оплате — напиши нам в Telegram, разберёмся."
                                color: "#d6c9ee"
                                font.pixelSize: 15
                                wrapMode: Text.WordWrap
                            }
                        }
                        Row {
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            anchors.margins: 26
                            spacing: 10
                            PrimaryButton {
                                visible: !!(view.info.support && view.info.support.telegram_url)
                                text: "Написать в Telegram"
                                onClicked: Qt.openUrlExternally(view.info.support.telegram_url)
                            }
                            GhostButton {
                                implicitHeight: 48
                                visible: !(view.info.support && view.info.support.telegram_url)
                                text: "Сайт insid.kz"
                                onClicked: Qt.openUrlExternally(view.info.site || "https://insid.kz")
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------- schedule ----------
    Item {
        id: schedulePage
        anchors.fill: parent
        visible: view.page === "schedule"

        Flickable {
            id: scheduleFlick
            anchors.fill: parent
            contentWidth: width
            contentHeight: scheduleColumn.height + 150
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { }

            Column {
                id: scheduleColumn
                width: scheduleFlick.width

                Hero {
                    width: parent.width
                    height: 216
                    darken: 0.35
                    showSun: true

                    TopBar {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 32
                        showAccount: true
                        onLogoutRequested: view.logout()
                    }
                    ColumnLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: view.wide ? 56 : 32
                        anchors.rightMargin: 32
                        anchors.bottomMargin: 18
                        spacing: 6
                        RowLayout {
                            spacing: 16
                            GhostButton {
                                text: "← Назад"
                                onClicked: {
                                    view.page = "home";
                                    view.refreshMe();
                                }
                            }
                            Text {
                                text: "Выбери время"
                                color: "white"
                                font.family: view.headFont
                                font.pixelSize: 40
                                font.weight: Font.Bold
                            }
                        }
                        Text {
                            text: "Нажми на час начала, потом — на последний час."
                                  + (view.pricePerHour ? "  Час — " + view.pricePerHour + " ₽." : "")
                            color: "#e6dcf7"
                            font.pixelSize: 17
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                    }
                }

                Column {
                    id: scheduleBody
                    width: Math.min(1100, parent.width - (view.wide ? 112 : 48))
                    x: (parent.width - width) / 2
                    spacing: 18
                    topPadding: 8

                    Flow {
                        width: scheduleBody.width
                        spacing: 10
                        Repeater {
                            model: view.dayList()
                            delegate: AbstractButton {
                                id: dayChip
                                required property string modelData
                                readonly property bool chosen: modelData === view.selectedDay
                                implicitWidth: Math.max(104, dayDate.implicitWidth + 36)
                                implicitHeight: 66
                                hoverEnabled: true
                                HoverHandler { cursorShape: Qt.PointingHandCursor }
                                onClicked: {
                                    view.selectedDay = modelData;
                                    view.selectedIndex = -1;
                                }
                                background: Item {
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 20
                                        color: dayChip.hovered ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)
                                        border.width: 1
                                        border.color: Qt.rgba(1, 1, 1, 0.12)
                                    }
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 20
                                        opacity: dayChip.chosen ? 1 : 0
                                        Behavior on opacity { NumberAnimation { duration: 150 } }
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: "#ff3d7f" }
                                            GradientStop { position: 1.0; color: "#ff8a3d" }
                                        }
                                    }
                                }
                                contentItem: Column {
                                    spacing: 2
                                    topPadding: 10
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: view.weekdayShort(dayChip.modelData)
                                        color: dayChip.chosen ? "white" : "#bfaedf"
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                    }
                                    Text {
                                        id: dayDate
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: view.dateShort(dayChip.modelData)
                                        color: "white"
                                        font.family: view.headFont
                                        font.pixelSize: 19
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }
                        }
                    }

                    Grid {
                        id: hoursGrid
                        width: scheduleBody.width
                        columns: Math.max(3, Math.min(8, Math.floor(width / 140)))
                        rowSpacing: 10
                        columnSpacing: 10
                        readonly property real tileWidth: (width - (columns - 1) * columnSpacing) / columns
                        Repeater {
                            model: view.dayIndexes(view.selectedDay)
                            delegate: AbstractButton {
                                id: tile
                                required property int modelData
                                readonly property var slot: view.slots[modelData]
                                readonly property bool partial: slot.start < view.nowTs
                                readonly property bool chosen: view.inSelection(modelData)
                                readonly property string kind: view.slotKind(slot)
                                readonly property bool open: kind !== "busy"
                                width: hoursGrid.tileWidth
                                height: 72
                                enabled: open && !view.busy
                                hoverEnabled: true
                                HoverHandler { cursorShape: tile.open ? Qt.PointingHandCursor : Qt.ArrowCursor }
                                onClicked: view.selectSlot(modelData)
                                background: Item {
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 20
                                        color: !tile.open ? Qt.rgba(1, 1, 1, 0.025)
                                                          : (tile.hovered ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(1, 1, 1, 0.065))
                                        border.width: 1
                                        border.color: tile.kind === "nosave" ? Qt.rgba(1, 0.64, 0.3, 0.55)
                                                                             : Qt.rgba(1, 1, 1, tile.open ? 0.12 : 0.05)
                                    }
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 20
                                        opacity: tile.chosen ? 1 : 0
                                        Behavior on opacity { NumberAnimation { duration: 140 } }
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: "#ff3d7f" }
                                            GradientStop { position: 1.0; color: "#ff8a3d" }
                                        }
                                    }
                                }
                                contentItem: Column {
                                    spacing: 2
                                    topPadding: 11
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: tile.partial ? "сейчас" : view.fmtTime(tile.slot.start)
                                        color: tile.open ? "white" : "#6d5a8e"
                                        font.family: view.headFont
                                        font.pixelSize: 22
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        // a chosen hour shows its price with the discount for the whole booking (2 h: 150 -> 142)
                                        text: tile.kind === "own"
                                              ? (tile.chosen ? Math.floor(tile.slot.price * (100 - view.discountFor(view.selectedHours)) / 100)
                                                             : tile.slot.price) + " ₽"
                                              : (tile.kind === "nosave" ? "без сохр." : "занято")
                                        color: tile.chosen ? "white" : (tile.kind === "own" ? "#bfaedf" : (tile.kind === "nosave" ? "#ffa24c" : "#5f4e7e"))
                                        font.pixelSize: 14
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        visible: view.slots.length > 0 && view.dayIndexes(view.selectedDay).length === 0
                        text: "На этот день свободного времени нет."
                        color: "#bfaedf"
                        font.pixelSize: 17
                    }

                    Row {
                        spacing: 22
                        Repeater {
                            model: view.anyNoSaves()
                                   ? [ { label: "свободно", kind: 0 }, { label: "выбрано", kind: 1 },
                                       { label: "без сохранений", kind: 3 }, { label: "занято", kind: 2 } ]
                                   : [ { label: "свободно", kind: 0 }, { label: "выбрано", kind: 1 }, { label: "занято", kind: 2 } ]
                            delegate: Row {
                                required property var modelData
                                spacing: 8
                                Rectangle {
                                    width: 18
                                    height: 18
                                    radius: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: modelData.kind === 1 ? "#ff5c6a" : Qt.rgba(1, 1, 1, modelData.kind === 0 || modelData.kind === 3 ? 0.12 : 0.04)
                                    border.width: 1
                                    border.color: modelData.kind === 3 ? Qt.rgba(1, 0.64, 0.3, 0.7) : Qt.rgba(1, 1, 1, 0.14)
                                }
                                Text {
                                    text: modelData.label
                                    color: "#bfaedf"
                                    font.pixelSize: 14
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                        }
                    }
                }
            }
        }

        // selection summary, docked at the bottom
        Glass {
            id: summaryBar
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(1100, parent.width - 48)
            height: 108
            y: view.selectedIndex >= 0 ? parent.height - height - 24 : parent.height + 10
            Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            color: Qt.rgba(0.11, 0.05, 0.20, 0.92)
            border.color: Qt.rgba(1, 0.45, 0.6, 0.35)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 28
                anchors.rightMargin: 20
                spacing: 20
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Text {
                        text: view.selectionTitle()
                        color: "white"
                        font.family: view.headFont
                        font.pixelSize: 21
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: view.selectionNoSaves()
                              ? view.hoursText(view.selectedHours) + " · без сохранений: твой профиль в эти часы занят"
                              : view.hoursText(view.selectedHours)
                                + (view.discountFor(view.selectedHours) ? " · скидка " + view.discountFor(view.selectedHours) + "%" : "")
                                + " · время идёт с начала брони"
                        color: view.selectionNoSaves() ? "#ffa24c" : "#bfaedf"
                        font.pixelSize: 15
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        visible: !!(view.info && view.info.saves_keep_days)
                        text: "Если не играть больше " + (view.info ? view.info.saves_keep_days : "") + " суток, ваши сохранения могут пропасть"
                        color: "#a996c9"
                        font.pixelSize: 13
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
                Text {
                    visible: view.discountFor(view.selectedHours) > 0
                    text: view.fullPrice() + " ₽"
                    color: "#a996c9"
                    font.pixelSize: 18
                    font.strikeout: true
                }
                Text {
                    text: view.totalPrice() + " ₽"
                    color: "white"
                    font.family: view.headFont
                    font.pixelSize: 30
                    font.weight: Font.Bold
                }
                PrimaryButton {
                    text: view.busy ? "Секунду…" : (view.paymentsOn ? "Оплатить" : "Забронировать")
                    enabled: !view.busy
                    onClicked: view.book()
                }
            }
        }
    }

    // ---------- waiting for the payment ----------
    Rectangle {
        anchors.fill: parent
        z: 91
        visible: view.waitingBookingId > 0
        color: Qt.rgba(0.03, 0.01, 0.07, 0.80)
        MouseArea { anchors.fill: parent }

        Glass {
            anchors.centerIn: parent
            width: Math.min(560, parent.width - 48)
            height: payColumn.implicitHeight + 72
            color: Qt.rgba(0.11, 0.05, 0.20, 0.96)
            border.color: Qt.rgba(1, 0.45, 0.6, 0.45)
            ColumnLayout {
                id: payColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 36
                spacing: 14
                BusyIndicator {
                    running: view.waitingBookingId > 0
                    Layout.preferredWidth: 56
                    Layout.preferredHeight: 56
                }
                Text {
                    text: "Ждём оплату"
                    color: "white"
                    font.family: view.headFont
                    font.pixelSize: 34
                    font.weight: Font.Bold
                }
                Text {
                    text: view.waitingSummary
                    color: "white"
                    font.family: view.headFont
                    font.pixelSize: 19
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                Text {
                    text: "Мы открыли страницу оплаты в браузере. Оплати там — бронь появится здесь сама. Время держим за тобой 15 минут."
                    color: "#d6c9ee"
                    font.pixelSize: 17
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                RowLayout {
                    Layout.topMargin: 8
                    spacing: 12
                    PrimaryButton {
                        text: "Открыть оплату ещё раз"
                        onClicked: Qt.openUrlExternally(view.paymentUrl)
                    }
                    GhostButton {
                        implicitHeight: 48
                        text: "Отмена"
                        onClicked: {
                            view.waitingBookingId = 0;
                            view.loadSchedule();
                        }
                    }
                }
            }
        }
    }

    // ---------- full key layout ----------
    Rectangle {
        anchors.fill: parent
        z: 92
        visible: view.controlsVisible
        color: Qt.rgba(0.03, 0.01, 0.07, 0.84)
        MouseArea { anchors.fill: parent; onClicked: view.controlsVisible = false }

        Glass {
            anchors.centerIn: parent
            width: Math.min(980, parent.width - 48)
            height: Math.min(parent.height - 32, layoutColumn.implicitHeight + 56)
            color: Qt.rgba(0.11, 0.05, 0.20, 0.97)
            border.color: Qt.rgba(1, 0.45, 0.6, 0.45)
            clip: true
            MouseArea { anchors.fill: parent }
            Column {
                id: layoutColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 32
                spacing: 14
                Text {
                    text: "Раскладка"
                    color: "white"
                    font.family: view.headFont
                    font.pixelSize: 32
                    font.weight: Font.Bold
                }
                Row {
                    spacing: 36
                    Repeater {
                        model: [ { title: "Пешком", keys: view.keysFoot }, { title: "За рулём", keys: view.keysCar } ]
                        delegate: Column {
                            required property var modelData
                            spacing: 6
                            width: (layoutColumn.width - 36) / 2
                            Text {
                                text: modelData.title
                                color: "#ffd08a"
                                font.family: view.headFont
                                font.pixelSize: 20
                                font.weight: Font.DemiBold
                                bottomPadding: 4
                            }
                            Repeater {
                                model: modelData.keys
                                delegate: Row {
                                    required property var modelData
                                    spacing: 12
                                    KeyCap { text: modelData.k; minWidth: 92 }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.a
                                        color: "#e6dcf7"
                                        font.pixelSize: 15
                                    }
                                }
                            }
                        }
                    }
                }
            }
            GhostButton {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 26
                implicitHeight: 44
                text: "Закрыть"
                onClicked: view.controlsVisible = false
            }
        }
    }

    // ---------- cancel a booking ----------
    Rectangle {
        anchors.fill: parent
        z: 92
        visible: view.cancelTarget !== null
        color: Qt.rgba(0.03, 0.01, 0.07, 0.80)
        MouseArea { anchors.fill: parent; onClicked: view.cancelTarget = null }

        Glass {
            anchors.centerIn: parent
            width: Math.min(540, parent.width - 48)
            height: cancelColumn.implicitHeight + 72
            color: Qt.rgba(0.11, 0.05, 0.20, 0.96)
            border.color: Qt.rgba(1, 0.45, 0.6, 0.45)
            MouseArea { anchors.fill: parent }
            ColumnLayout {
                id: cancelColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 36
                spacing: 14
                Text {
                    text: "Отменить бронь?"
                    color: "white"
                    font.family: view.headFont
                    font.pixelSize: 32
                    font.weight: Font.Bold
                }
                Text {
                    text: view.cancelTarget ? view.weekdayShort(view.dayKey(view.cancelTarget.start)) + " · "
                                              + view.fmtTime(view.cancelTarget.start) + "–" + view.fmtTime(view.cancelTarget.end) : ""
                    color: "white"
                    font.family: view.headFont
                    font.pixelSize: 19
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                }
                Text {
                    text: view.cancelTarget && view.cancelTarget.price > 0
                          ? view.cancelTarget.price + " ₽ вернутся на карту, с которой ты платил. Время станет свободным для других."
                          : "Время станет свободным для других."
                    color: "#d6c9ee"
                    font.pixelSize: 17
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                RowLayout {
                    Layout.topMargin: 8
                    spacing: 12
                    PrimaryButton {
                        text: view.busy ? "Секунду…" : "Отменить бронь"
                        enabled: !view.busy
                        onClicked: view.cancelBooking(view.cancelTarget)
                    }
                    GhostButton {
                        implicitHeight: 48
                        text: "Не отменять"
                        onClicked: view.cancelTarget = null
                    }
                }
            }
        }
    }

    // ---------- time is over ----------
    Rectangle {
        anchors.fill: parent
        z: 90
        visible: view.timeOverVisible
        color: Qt.rgba(0.03, 0.01, 0.07, 0.78)
        MouseArea { anchors.fill: parent }

        Glass {
            anchors.centerIn: parent
            width: Math.min(520, parent.width - 48)
            height: timeOverColumn.implicitHeight + 72
            color: Qt.rgba(0.11, 0.05, 0.20, 0.96)
            border.color: Qt.rgba(1, 0.45, 0.6, 0.45)
            ColumnLayout {
                id: timeOverColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 36
                spacing: 14
                Image {
                    source: "insid/insid-logo.svg"
                    sourceSize.width: 128
                    sourceSize.height: 128
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 64
                }
                Text {
                    text: "Время закончилось"
                    color: "white"
                    font.family: view.headFont
                    font.pixelSize: 34
                    font.weight: Font.Bold
                }
                Text {
                    text: "Спасибо за игру! Хочешь ещё — забронируй следующий час, это пара кликов."
                    color: "#d6c9ee"
                    font.pixelSize: 17
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                RowLayout {
                    Layout.topMargin: 8
                    spacing: 12
                    PrimaryButton {
                        text: "Забронировать ещё"
                        onClicked: {
                            view.timeOverVisible = false;
                            view.openSchedule();
                        }
                    }
                    GhostButton {
                        implicitHeight: 48
                        text: "Закрыть"
                        onClicked: view.timeOverVisible = false
                    }
                }
            }
        }
    }

    // ---------- a newer version is out ----------
    // A slim strip under the top bar, over the sky of the picture, so it never covers a booking or "Играть".
    Glass {
        z: 95
        visible: view.newBuild !== "" && !view.newBuildLater && (view.page === "home" || view.page === "login")
                 && !view.updating && (!view.canSelfUpdate || view.autoUpdateFailed)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 96
        width: Math.min(updateRow.implicitWidth + 40, parent.width - 48)
        height: 66
        color: Qt.rgba(0.11, 0.05, 0.20, 0.92)
        border.color: Qt.rgba(1, 0.64, 0.3, 0.55)
        RowLayout {
            id: updateRow
            anchors.fill: parent
            anchors.leftMargin: 22
            anchors.rightMargin: 10
            spacing: 14
            Text {
                text: "Вышла новая версия INSID"
                color: "white"
                font.family: view.headFont
                font.pixelSize: 18
                font.weight: Font.DemiBold
            }
            Text {
                text: view.updating ? (view.updateProgress >= 1 ? "устанавливаю, INSID сейчас откроется заново"
                                                                : "скачиваю… " + Math.round(view.updateProgress * 100) + "%")
                                    : "аккаунт и брони сохранятся"
                color: "#d6c9ee"
                font.pixelSize: 15
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.maximumWidth: implicitWidth
            }
            PrimaryButton {
                text: view.canSelfUpdate ? "Обновить" : "Скачать"
                enabled: !view.updating
                onClicked: {
                    if (view.canSelfUpdate) {
                        view.startUpdate();
                    } else {
                        Qt.openUrlExternally(view.newBuildUrl);
                    }
                }
            }
            GhostButton {
                implicitHeight: 48
                visible: !view.updating
                text: "Позже"
                onClicked: view.newBuildLater = true
            }
        }
    }

    // ---------- the automatic update: a full-screen card while it downloads and installs ----------
    Rectangle {
        z: 200
        anchors.fill: parent
        visible: view.updating
        color: Qt.rgba(0.06, 0.03, 0.12, 0.94)
        MouseArea { anchors.fill: parent; hoverEnabled: true }   // nothing behind can be clicked meanwhile
        ColumnLayout {
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 460)
            spacing: 14
            Image {
                Layout.alignment: Qt.AlignHCenter
                source: "insid/insid-logo3.svg"
                sourceSize.width: 84
                sourceSize.height: 84
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: view.newVersion ? "Обновляем INSID до версии " + view.newVersion : "Обновляем INSID"
                color: "white"
                font.family: view.headFont
                font.pixelSize: 24
                font.weight: Font.DemiBold
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: view.updateProgress >= 1 ? "Устанавливаем — INSID сейчас откроется заново."
                                               : "Это займёт минуту. Аккаунт и брони сохранятся."
                color: "#d6c9ee"
                font.pixelSize: 16
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 6
                height: 8
                radius: 4
                color: Qt.rgba(1, 1, 1, 0.12)
                Rectangle {
                    width: parent.width * Math.max(0.03, Math.min(1, view.updateProgress))
                    height: parent.height
                    radius: 4
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "#ff5c8a" }
                        GradientStop { position: 1; color: "#ffa24a" }
                    }
                    Behavior on width { NumberAnimation { duration: 200 } }
                }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Math.round(Math.min(1, view.updateProgress) * 100) + "%"
                color: "#bfaedf"
                font.pixelSize: 14
            }
        }
    }

    // ---------- which version is installed (bottom right, small) ----------
    Text {
        z: 90
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 10
        text: "Версия " + (Chiaki.insidVersion || (Chiaki.insidBuild ? Chiaki.insidBuild.substring(0, 7) : "без номера"))
        color: "white"
        opacity: 0.75
        font.pixelSize: 12
    }

    // ---------- "wait a minute": the console is restarting between two games ----------
    Rectangle {
        id: waitBanner
        z: 99
        readonly property var booking: view.nextBooking()
        readonly property string notice: view.playWaitNotice(booking)
        readonly property bool shown: notice !== "" && view.toastText === ""
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(waitLabel.implicitWidth + 56, parent.width - 48)
        height: waitLabel.implicitHeight + 28
        y: shown ? 22 : -height - 20
        opacity: shown ? 1 : 0
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        radius: Math.min(height / 2, 26)
        color: "#2a1f45"
        border.width: 1
        border.color: "#bfaedf"
        Text {
            id: waitLabel
            anchors.centerIn: parent
            width: Math.min(implicitWidth, view.width - 104)
            text: waitBanner.notice + (waitBanner.notice ? " (" + view.playLabel(waitBanner.booking).replace("Играть через ", "") + ")" : "")
            color: "white"
            font.pixelSize: 16
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }
    }

    // ---------- toast ----------
    Rectangle {
        id: toastBox
        z: 100
        readonly property bool shown: view.toastText !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(toastLabel.implicitWidth + 56, parent.width - 48)
        height: toastLabel.implicitHeight + 28
        y: shown ? 22 : -height - 20
        opacity: shown ? 1 : 0
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        radius: Math.min(height / 2, 26)
        color: view.toastError ? "#3b0f26" : "#0f2d2a"
        border.width: 1
        border.color: view.toastError ? "#ff5c8a" : "#3df0b0"
        Text {
            id: toastLabel
            anchors.centerIn: parent
            width: Math.min(implicitWidth, view.width - 104)
            text: view.toastText
            color: "white"
            font.pixelSize: 16
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }
        TapHandler { onTapped: view.toastText = "" }
    }
}
