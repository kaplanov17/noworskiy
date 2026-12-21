// INSID: how the keys switch for vehicles, with the keys drawn as keycaps:
// F gets in / out and switches the controls by itself; G is the triangle's other jobs; 1 fixes a mix-up.
import QtQuick

Flow {
    id: line
    property real fontSize: 15
    property real s: 1
    property bool compact: false     // the short form for the strip in the corner
    property color textColor: "white"
    spacing: Math.round(6 * s)

    component Words: Text {
        height: Math.round(28 * line.s)
        verticalAlignment: Text.AlignVCenter
        color: line.textColor
        font.pixelSize: line.fontSize
        font.weight: Font.DemiBold
    }
    component Key: InsidKeycap {
        s: line.s
        fontSize: line.fontSize * 1.1
        y: Math.round(1 * line.s)
        color: Qt.rgba(1, 1, 1, 0.22)
        border.color: Qt.rgba(1, 1, 1, 0.75)
    }

    Words { text: line.compact ? "Сесть / выйти —" : "Сесть в транспорт и выйти —" }
    Key { label: "F" }
    Words { visible: !line.compact; text: ", управление переключится само." }
    Words { text: line.compact ? "  Багажник, аптечка —" : "Багажник, аптечка —" }
    Key { label: "G" }
    Words { visible: !line.compact; text: ". Если управление перепуталось —" }
    Key { visible: !line.compact; label: "1" }
}
