// INSID: one line about the vehicle controls, with the key drawn as a keycap:
// they switch by themselves while driving; the 1 key fixes a mix-up.
import QtQuick

Flow {
    id: line
    property real fontSize: 15
    property real s: 1
    property bool compact: false
    property color textColor: "white"
    spacing: Math.round(6 * s)

    component Words: Text {
        height: Math.round(28 * line.s)
        verticalAlignment: Text.AlignVCenter
        color: line.textColor
        font.pixelSize: line.fontSize
        font.weight: Font.DemiBold
    }

    Words { text: "Садитесь — управление переключится само. Выйти — F или G." }
    Words { text: "В самолёте и вертолёте —" }
    InsidKeycap {
        label: "1"
        s: line.s
        fontSize: line.fontSize * 1.1
        y: Math.round(1 * line.s)
        color: Qt.rgba(1, 1, 1, 0.22)
        border.color: Qt.rgba(1, 1, 1, 0.75)
    }
    Words { text: ". Если клавиатура не работает —" }
    InsidKeycap {
        label: "F"
        s: line.s
        fontSize: line.fontSize * 1.1
        y: Math.round(1 * line.s)
        color: Qt.rgba(1, 1, 1, 0.22)
        border.color: Qt.rgba(1, 1, 1, 0.75)
    }
}
