// INSID: one line about the vehicle controls, with the key drawn as a keycap:
// cars and boats switch the keys by themselves; F gets the keys back if they are stuck.
import QtQuick

Flow {
    id: line
    property real fontSize: 15
    property real s: 1
    property bool compact: false
    property bool stuckOnly: false   // the loading screen: just "keyboard not working — press F"
    property color textColor: "white"
    spacing: Math.round(6 * s)

    component Words: Text {
        height: Math.round(28 * line.s)
        verticalAlignment: Text.AlignVCenter
        color: line.textColor
        font.pixelSize: line.fontSize
        font.weight: Font.DemiBold
    }

    Words { visible: !line.stuckOnly; text: "В машину и лодку садитесь как обычно —" }
    Words { visible: !line.stuckOnly; text: "управление переключится само." }
    Words { visible: !line.stuckOnly; text: "Выйти — F." }
    Words { text: "Если клавиатура не работает, нажмите" }
    InsidKeycap {
        label: "F"
        s: line.s
        fontSize: line.fontSize * 1.1
        y: Math.round(1 * line.s)
        color: Qt.rgba(1, 1, 1, 0.22)
        border.color: Qt.rgba(1, 1, 1, 0.75)
    }
}
