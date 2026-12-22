// INSID: a small quiet notice while the vehicle keys are on (W = gas, S = brake…),
// so a wrong switch is noticed at once and fixed with one key.
import QtQuick

Rectangle {
    id: badge
    property real s: 1
    height: Math.round(28 * s)
    width: row.width + Math.round(20 * s)
    radius: Math.round(8 * s)
    color: Qt.rgba(0.04, 0.02, 0.08, 0.45)
    border.width: 1
    border.color: Qt.rgba(1, 0.69, 0.36, 0.45)
    Row {
        id: row
        anchors.centerIn: parent
        spacing: Math.round(8 * badge.s)
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Управление для транспорта"
            color: "#ffc58f"
            font.pixelSize: Math.round(12 * badge.s)
            font.weight: Font.DemiBold
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "·  персонаж идёт пешком, а клавиши не слушаются — нажмите"
            color: Qt.rgba(1, 1, 1, 0.6)
            font.pixelSize: Math.round(11 * badge.s)
        }
        InsidKeycap {
            anchors.verticalCenter: parent.verticalCenter
            label: "1"
            s: badge.s * 0.75
            fontSize: 12 * badge.s
        }
    }
}
