// INSID: "Управление: транспорт" while the vehicle keys are on (W = gas, S = brake…).
import QtQuick

Rectangle {
    id: badge
    property real s: 1
    height: Math.round(32 * s)
    width: row.width + Math.round(22 * s)
    radius: height / 2
    color: Qt.rgba(1, 0.45, 0.2, 0.85)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.35)
    Row {
        id: row
        anchors.centerIn: parent
        spacing: Math.round(8 * badge.s)
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Управление: транспорт"
            color: "white"
            font.pixelSize: Math.round(14 * badge.s)
            font.weight: Font.DemiBold
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "перепуталось — 1"
            color: Qt.rgba(1, 1, 1, 0.8)
            font.pixelSize: Math.round(12 * badge.s)
        }
    }
}
