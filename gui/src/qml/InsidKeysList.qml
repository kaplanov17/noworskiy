// INSID: which key does what in GTA VI (the same list in the side panel and in the Esc menu).
import QtQuick

Column {
    id: list
    property real fontSize: 15
    property var only: null            // e.g. [0] or [1, 2, 3]: show just these sections
    property bool showBanner: true     // the line about the key 1 for vehicles at the top
    spacing: 5

    // colored PlayStation symbols, the way the game shows them in its hints
    readonly property string cross: "<font color='#7fb0ff'>✕</font>"
    readonly property string circle: "<font color='#ff6f6f'>○</font>"
    readonly property string square: "<font color='#ff86d6'>□</font>"
    readonly property string triangle: "<font color='#52d69a'>△</font>"

    readonly property bool mac: Qt.platform.os === "osx" || Qt.platform.os === "macos"
    readonly property var sections: [
        { title: "Игра просит кнопку джойстика — жми:", rows: [
            [list.cross + " Крестик", "Пробел (в меню — Enter)"],
            [list.circle + " Круг", "C (в меню — Backspace)"],
            [list.square + " Квадрат", "E или R"],
            [list.triangle + " Треугольник", "F"],
            ["L1", list.mac ? "Caps Lock или Tab (в транспорте — правая кнопка мыши)" : "Caps Lock (в транспорте — правая кнопка мыши)"],
            ["R1", "Q (в транспорте — левая кнопка мыши)"],
            ["L2", "Правая кнопка мыши (в транспорте — S)"],
            ["R2", "Левая кнопка мыши (в транспорте — W)"],
            ["L3 — нажать левый стик", "Shift (в транспорте — E)"],
            ["R3 — нажать правый стик", "X или средняя кнопка мыши"],
            ["Левый стик", "W A S D"],
            ["Правый стик", "Мышь"],
            ["Крестовина ↑ ↓ ← →", "Стрелки"],
            ["Options", "Esc"],
            ["Сенсорная панель", "V или M"]
        ] },
        { title: "Пешком", rows: [
            ["W A S D", "Ходьба"],
            ["Мышь", "Камера"],
            ["Левая кнопка мыши", "Стрелять"],
            ["Правая кнопка мыши", "Прицелиться"],
            ["Shift", "Бег (ещё раз — спринт)"],
            ["Пробел", "Прыжок, «OK» в меню"],
            ["E", "Удар"],
            ["R", "Перезарядка"],
            ["F", "Сесть в машину / выйти"],
            ["Q", "Укрытие"],
            [list.mac ? "Caps Lock или Tab" : "Caps Lock", "Колесо оружия"],
            ["C", "Присесть"],
            ["X или средняя кнопка мыши", "Оглянуться"],
            ["V", "Вид камеры"],
            ["M", "Меню взаимодействия"],
            ["Стрелки", "Телефон и стрелки геймпада"],
            ["Enter / Backspace", "OK / назад в меню"],
            ["Esc", "Пауза"]
        ] },
        { title: "В транспорте (включить / выключить — клавиша 1)", rows: [
            ["W / S", "Газ / тормоз и назад"],
            ["A / D", "Руль"],
            ["Пробел", "Ручной тормоз"],
            ["Левая / правая кнопка мыши", "Стрелять / достать оружие"],
            ["E", "Гудок"]
        ] },
        { title: "INSID", rows: [
            ["Esc — держать 3 с", "Меню: выйти из игры"],
            [list.mac ? "Ctrl + Option" : "Ctrl + Alt", "Освободить курсор"],
            ["F1", "Эта подсказка"],
            [list.mac ? "` (слева от 1) — держать" : "Tab — держать", "Кнопки джойстика поверх игры"],
            ["F2", "Строка подсказок в углу: скрыть / показать"],
            [list.mac ? "Ctrl + ⌘ + F" : "F11", "Во весь экран"]
        ] }
    ]

    Rectangle {
        visible: list.showBanner
        width: list.width
        height: bannerText.implicitHeight + 16
        radius: 8
        color: Qt.rgba(1, 0.69, 0.36, 0.16)
        border.width: 1
        border.color: Qt.rgba(1, 0.69, 0.36, 0.45)
        Text {
            id: bannerText
            anchors.fill: parent
            anchors.margins: 8
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            text: "Машины, самолёты, катера и вертолёты заводятся на клавишу <b>1</b>. Вышел из транспорта — снова <b>1</b>."
            color: "white"
            font.pixelSize: list.fontSize
        }
    }
    Item { width: 1; height: list.showBanner ? 4 : 0 }

    Repeater {
        model: list.only ? list.sections.filter((x, i) => list.only.indexOf(i) >= 0) : list.sections
        delegate: Column {
            width: list.width
            spacing: 4
            Text {
                topPadding: index > 0 ? 10 : 0
                text: modelData.title
                color: "#ffb15c"
                font.pixelSize: list.fontSize
                font.weight: Font.DemiBold
                width: parent.width
                wrapMode: Text.WordWrap
            }
            Repeater {
                model: modelData.rows
                delegate: Row {
                    width: list.width
                    spacing: 10
                    Text {
                        width: Math.round(list.width * 0.44)
                        text: modelData[0]
                        color: "white"
                        font.pixelSize: list.fontSize
                        font.weight: Font.DemiBold
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        width: list.width - Math.round(list.width * 0.44) - 10
                        text: modelData[1]
                        color: Qt.rgba(1, 1, 1, 0.82)
                        font.pixelSize: list.fontSize
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
