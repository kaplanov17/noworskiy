// INSID: which key does what in GTA VI (the same list in the side panel and in the Esc menu).
import QtQuick

Column {
    id: list
    property real fontSize: 15
    property var only: null            // e.g. [0] or [1, 2]: show just these sections
    spacing: 5

    readonly property bool mac: Qt.platform.os === "osx" || Qt.platform.os === "macos"
    readonly property var sections: [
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
        { title: "За рулём (включить / выключить — клавиша 1)", rows: [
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
            [list.mac ? "Ctrl + ⌘ + F" : "F11", "Во весь экран"]
        ] }
    ]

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
