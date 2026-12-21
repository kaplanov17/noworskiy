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

    // pad: the controller button the game shows; keys: keycaps; act: what it does; note: a quieter second line
    readonly property var sections: [
        { title: "Кнопки джойстика", sub: "Игра показывает кнопку джойстика — нажми эту клавишу", rows: [
            { pad: "✕", color: "#7fb0ff", act: "Крестик", keys: ["Пробел"], note: "в меню — Enter" },
            { pad: "○", color: "#ff6f6f", act: "Круг", keys: ["C"], note: "в меню — Backspace" },
            { pad: "□", color: "#ff86d6", act: "Квадрат", keys: ["E", "R"], note: "" },
            { pad: "△", color: "#52d69a", act: "Треугольник", keys: ["F"], note: "" },
            { pad: "L1", act: "", keys: list.mac ? ["Caps", "Tab"] : ["Caps Lock"], note: "в транспорте — ПКМ" },
            { pad: "R1", act: "", keys: ["Q"], note: "в транспорте — ЛКМ" },
            { pad: "L2", act: "", keys: ["ПКМ"], note: "в транспорте — S" },
            { pad: "R2", act: "", keys: ["ЛКМ"], note: "в транспорте — W" },
            { pad: "L3", act: "нажать левый стик", keys: ["Shift"], note: "в транспорте — E" },
            { pad: "R3", act: "нажать правый стик", keys: ["X", "СКМ"], note: "" },
            { pad: "↑↓←→", act: "крестовина", keys: ["Стрелки"], note: "" },
            { pad: "Options", act: "", keys: ["Esc"], note: "" },
            { pad: "Панель", act: "сенсорная панель", keys: ["V", "M"], note: "" }
        ] },
        { title: "Пешком", sub: "ЛКМ, ПКМ, СКМ — левая, правая и средняя кнопки мыши", rows: [
            { act: "Ходьба", keys: ["W", "A", "S", "D"], note: "" },
            { act: "Камера", keys: ["Мышь"], note: "" },
            { act: "Стрелять", keys: ["ЛКМ"], note: "" },
            { act: "Прицелиться", keys: ["ПКМ"], note: "" },
            { act: "Бег", keys: ["Shift"], note: "ещё раз — спринт" },
            { act: "Прыжок", keys: ["Пробел"], note: "" },
            { act: "Удар", keys: ["E"], note: "" },
            { act: "Перезарядка", keys: ["R"], note: "" },
            { act: "Сесть в транспорт / выйти", keys: ["F"], note: "" },
            { act: "Укрытие", keys: ["Q"], note: "" },
            { act: "Колесо оружия", keys: list.mac ? ["Caps", "Tab"] : ["Caps Lock"], note: "" },
            { act: "Присесть", keys: ["C"], note: "" },
            { act: "Оглянуться", keys: ["X", "СКМ"], note: "" },
            { act: "Вид камеры", keys: ["V"], note: "" },
            { act: "Меню взаимодействия", keys: ["M"], note: "" },
            { act: "Телефон", keys: ["Стрелки"], note: "" },
            { act: "OK / назад в меню", keys: ["Enter", "Backspace"], note: "" },
            { act: "Пауза", keys: ["Esc"], note: "" }
        ] },
        { title: "В транспорте", sub: "Сел — нажми 1. Вышел — снова 1", rows: [
            { act: "Газ / тормоз и назад", keys: ["W", "S"], note: "" },
            { act: "Руль", keys: ["A", "D"], note: "" },
            { act: "Ручной тормоз, дрифт", keys: ["Пробел"], note: "" },
            { act: "Стрелять / достать оружие", keys: ["ЛКМ", "ПКМ"], note: "" },
            { act: "Гудок", keys: ["E"], note: "" }
        ] },
        { title: "INSID", sub: "", rows: [
            { act: "Меню и выход из игры", keys: ["Esc"], note: "держать 1,5 секунды" },
            { act: "Освободить курсор", keys: list.mac ? ["Ctrl", "Option"] : ["Ctrl", "Alt"], note: "" },
            { act: "Эта подсказка", keys: ["F1"], note: "" },
            { act: "Кнопки джойстика поверх игры", keys: [list.mac ? "`" : "Tab"], note: list.mac ? "держать; клавиша слева от 1" : "держать" },
            { act: "Строка подсказок в углу", keys: ["F2"], note: "скрыть / показать" },
            { act: "Во весь экран", keys: list.mac ? ["Ctrl", "⌘", "F"] : ["F11"], note: "" }
        ] }
    ]

    // ---------- the vehicle line nobody should miss ----------
    Rectangle {
        visible: list.showBanner
        width: list.width
        height: bannerText.implicitHeight + 22 * list.s
        radius: 12 * list.s
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(1, 0.36, 0.54, 0.30) }
            GradientStop { position: 1; color: Qt.rgba(1, 0.64, 0.29, 0.30) }
        }
        border.width: 1
        border.color: Qt.rgba(1, 0.69, 0.36, 0.55)
        Text {
            id: bannerText
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 14 * list.s
            anchors.rightMargin: 14 * list.s
            wrapMode: Text.WordWrap
            textFormat: Text.StyledText
            text: "Транспорт: при посадке нажмите <b>1</b>, при выходе — снова <b>1</b>."
            color: "white"
            font.pixelSize: list.fontSize
            lineHeight: 1.2
        }
    }

    Repeater {
        model: list.only ? list.sections.filter((x, i) => list.only.indexOf(i) >= 0) : list.sections
        delegate: InsidKeysSection {
            width: list.width
            section: modelData
            s: list.s
            fontSize: list.fontSize
        }
    }
}
