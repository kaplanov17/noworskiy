// INSID: the bar (bottom-left corner): which key presses the controller button the game asks for.
// Quiet on purpose: it sits over the game all the time. One row, everything centred on one line.
import QtQuick

Rectangle {
    id: strip
    property real s: 1
    property string holdKey: "Tab"
    // △ is shown on G: G is the plain triangle (take, open, search…); F is only for getting in and out
    readonly property var items: [
        ["#7fb0ff", "✕", "Пробел"], ["#ff86d6", "□", "E"], ["#ff6f6f", "○", "C"], ["#52d69a", "△", "G"],
        ["", "L1", "Caps"], ["", "R1", "Q"], ["", "L2", "ПКМ"], ["", "R2", "ЛКМ"]]
    readonly property real rowH: Math.round(22 * s)
    radius: Math.round(9 * s)
    color: Qt.rgba(0.04, 0.02, 0.08, 0.32)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.08)
    width: Math.round(row.width + 20 * s)
    height: Math.round(32 * s)
    opacity: 0.85

    component Cap: Rectangle {
        property string label
        anchors.verticalCenter: parent.verticalCenter
        height: strip.rowH
        width: Math.max(height, capText.implicitWidth + Math.round(10 * strip.s))
        radius: Math.round(5 * strip.s)
        color: Qt.rgba(1, 1, 1, 0.10)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.30)
        Text {
            id: capText
            anchors.centerIn: parent
            text: parent.label
            color: "white"
            font.pixelSize: Math.round(12 * strip.s)
            font.weight: Font.DemiBold
        }
    }
    component Words: Text {
        anchors.verticalCenter: parent.verticalCenter
        color: Qt.rgba(1, 1, 1, 0.8)
        font.pixelSize: Math.round(12 * strip.s)
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Math.round(12 * strip.s)

        // getting in and out of a vehicle: a soft accent, not a bright button
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(5 * strip.s)
            Words { text: "Сесть / выйти"; color: "#ffc58f" }
            Cap { label: "F"; border.color: Qt.rgba(1, 0.77, 0.56, 0.7) }
        }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 1; height: strip.rowH; color: Qt.rgba(1, 1, 1, 0.15) }

        Repeater {
            model: strip.items
            Row {
                required property var modelData
                anchors.verticalCenter: parent.verticalCenter
                spacing: Math.round(4 * strip.s)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData[1]
                    color: modelData[0] !== "" ? modelData[0] : Qt.rgba(1, 1, 1, 0.75)
                    font.pixelSize: Math.round((modelData[0] !== "" ? 15 : 11) * strip.s)
                    font.weight: Font.Bold
                }
                Cap { label: modelData[2] }
            }
        }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 1; height: strip.rowH; color: Qt.rgba(1, 1, 1, 0.15) }
        Words {
            text: "все кнопки — держите " + strip.holdKey + " · F2 скрыть"
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: Math.round(11 * strip.s)
        }
    }
}
