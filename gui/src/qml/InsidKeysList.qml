// INSID: which key does what in GTA VI (the same list in the side panel and in the Esc menu).
// Every section is its own card; keys are drawn as keycaps, the action is plain text next to them,
// and what changes in a vehicle or in menus is a quieter second line instead of a bracket.
import QtQuick

Column {
    id: list
    property real fontSize: 15
    property var only: null            // e.g. [0] or [1, 2, 3]: show just these sections
    property bool showBanner: true     // the line about the key 1 for vehicles at the top
    spacing: 14

    readonly property bool mac: Qt.platform.os === "osx" || Qt.platform.os === "macos"
    readonly property real s: fontSize / 15

    // one table per situation, three columns: controller button | keyboard key | what it does
    readonly property var padColors: ({ "✕": "#7fb0ff", "○": "#ff6f6f", "□": "#ff86d6", "△": "#52d69a" })
    readonly property var sections: [
        { title: "Пешком", rows: [
            { pad: "Левый стик", keys: ["W", "A", "S", "D"], act: "Ходьба" },
            { pad: "Правый стик", keys: ["Мышь"], act: "Камера" },
            { pad: "R2", keys: ["ЛКМ"], act: "Стрелять" },
            { pad: "L2", keys: ["ПКМ"], act: "Прицелиться" },
            { pad: "L3", keys: ["Shift"], act: "Бег, ещё раз — спринт" },
            { pad: "✕", keys: ["Пробел"], act: "Прыжок" },
            { pad: "□", keys: ["E"], act: "Удар, разговор" },
            { pad: "□", keys: ["R"], act: "Перезарядка" },
            { pad: "△", keys: ["F"], act: "Сесть в транспорт (управление переключится), взять, открыть" },
            { pad: "R1", keys: ["Q"], act: "Укрытие" },
            { pad: "L1", keys: list.mac ? ["Caps", "Tab"] : ["Caps Lock"], act: "Колесо оружия" },
            { pad: "○", keys: ["C"], act: "Присесть" },
            { pad: "R3", keys: ["X", "СКМ"], act: "Оглянуться" },
            { pad: "L3+R3", keys: ["Z"], act: "Суперспособность" },
            { pad: "Панель", keys: ["M"], act: "Карта и меню" },
            { pad: "Крестовина ↑", keys: ["T"], act: "Телефон" },
            { pad: "Крестовина", keys: ["Стрелки"], act: "Листать в телефоне и меню" },
            { pad: "Options", keys: ["Esc"], act: "Пауза" }
        ] },
        { title: "В транспорте", sub: "Включается клавишей F, когда садитесь", rows: [
            { pad: "R2", keys: ["W"], act: "Газ" },
            { pad: "L2", keys: ["S"], act: "Тормоз, задний ход" },
            { pad: "Левый стик", keys: ["A", "D"], act: "Руль" },
            { pad: "✕", keys: ["Пробел"], act: "Ручной тормоз, дрифт" },
            { pad: "R1", keys: ["ЛКМ"], act: "Стрелять" },
            { pad: "L1", keys: ["ПКМ"], act: "Достать оружие" },
            { pad: "L3", keys: ["E"], act: "Гудок" },
            { pad: "Крестовина ↑", keys: ["T"], act: "Телефон" },
            { pad: "Панель", keys: ["V"], act: "Вернуть транспорт на трассу" },
            { pad: "△", keys: ["F"], act: "Выйти из транспорта" },
            { pad: "Левый стик", keys: ["↓"], act: "Самолёт: нос вверх, взлёт" },
            { pad: "Левый стик", keys: ["↑"], act: "Самолёт: нос вниз" },
            { pad: "Левый стик", keys: ["←", "→"], act: "Самолёт: крен влево / вправо (или A, D)" },
            { pad: "□", keys: ["R"], act: "Самолёт: поворот носа влево" },
            { pad: "○", keys: ["C"], act: "Самолёт: поворот носа вправо" },
            { pad: "L3", keys: ["E"], act: "Самолёт: шасси" }
        ] },
        { title: "В меню игры", rows: [
            { pad: "✕", keys: ["Enter"], act: "Выбрать, OK" },
            { pad: "○", keys: ["Backspace"], act: "Назад" },
            { pad: "Крестовина", keys: ["Стрелки"], act: "Листать пункты" }
        ] },
        { title: "INSID", rows: [
            { pad: "", keys: ["Esc"], act: "Меню и выход — держать 1,5 с" },
            { pad: "", keys: list.mac ? ["Ctrl", "Option"] : ["Ctrl", "Alt"], act: "Освободить курсор" },
            { pad: "", keys: ["F1"], act: "Эта подсказка" },
            { pad: "", keys: ["F"], act: "Клавиатура не работает — вернуть управление пешком" },
            { pad: "", keys: ["1"], act: "Управление перепуталось — переключить вручную" },
            { pad: "", keys: [list.mac ? "`" : "Tab"], act: "Подсказка поверх игры — держать" },
            { pad: "", keys: ["F2"], act: "Строка подсказок: скрыть / показать" },
            { pad: "", keys: list.mac ? ["Ctrl", "⌘", "F"] : ["F11"], act: "Во весь экран" }
        ] }
    ]

    // ---------- the vehicle line nobody should miss ----------
    Rectangle {
        visible: list.showBanner
        width: list.width
        height: vehicleLine.height + 20 * list.s
        radius: 12 * list.s
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(1, 0.36, 0.54, 0.30) }
            GradientStop { position: 1; color: Qt.rgba(1, 0.64, 0.29, 0.30) }
        }
        border.width: 1
        border.color: Qt.rgba(1, 0.69, 0.36, 0.55)
        InsidVehicleKeyLine {
            id: vehicleLine
            x: 14 * list.s
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 28 * list.s
            fontSize: list.fontSize
            s: list.s
        }
    }

    Repeater {
        model: list.only ? list.sections.filter((x, i) => list.only.indexOf(i) >= 0) : list.sections
        delegate: InsidKeysSection {
            width: list.width
            section: modelData
            s: list.s
            fontSize: list.fontSize
            padColors: list.padColors
        }
    }
}
