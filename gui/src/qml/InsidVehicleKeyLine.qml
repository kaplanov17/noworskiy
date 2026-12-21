// INSID: "Сели в транспорт — нажмите цифру [1] …" with the 1 drawn as a real keycap,
// so nobody reads it as "one time" or misses that it is the digit key above Q.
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
    component One: InsidKeycap {
        label: "1"
        s: line.s
        fontSize: line.fontSize * 1.15
        y: Math.round(1 * line.s)
        color: Qt.rgba(1, 1, 1, 0.22)
        border.color: Qt.rgba(1, 1, 1, 0.75)
    }

    Words { text: line.compact ? "Транспорт — цифра" : "Сели в транспорт — нажмите цифру" }
    One {}
    Words { visible: !line.compact; text: "(над буквой Q)." }
    Words { visible: !line.compact; text: "Вышли — снова" }
    One { visible: !line.compact }
}
