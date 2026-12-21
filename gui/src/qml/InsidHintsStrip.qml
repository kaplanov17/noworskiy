// INSID: the hint strip (bottom-left corner): which key presses the controller button the game asks for.
import QtQuick

Rectangle {
    id: strip
    property real s: 1
    property string holdKey: "Tab"
    readonly property var items: [
        ["<font color='#7fb0ff'>✕</font>", "Пробел"], ["<font color='#ff86d6'>□</font>", "E"],
        ["<font color='#ff6f6f'>○</font>", "C"], ["<font color='#52d69a'>△</font>", "F"],
        ["L1", "Caps"], ["R1", "Q"], ["L2", "ПКМ"], ["R2", "ЛКМ"]]
    radius: 10 * s
    color: Qt.rgba(0.05, 0.03, 0.1, 0.55)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.14)
    width: Math.round(row.width + 24 * s)
    height: Math.round(38 * s)
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 14 * strip.s
        // the vehicle keys: F gets in / out and switches the controls, G is the triangle for everything else
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            height: Math.round(30 * strip.s)
            width: stripRow.width + Math.round(16 * strip.s)
            radius: Math.round(8 * strip.s)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#ff5c8a" }
                GradientStop { position: 1; color: "#ffa24a" }
            }
            Row {
                id: stripRow
                anchors.centerIn: parent
                spacing: Math.round(6 * strip.s)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Сесть / выйти —"
                    color: "white"
                    font.pixelSize: 13 * strip.s
                    font.weight: Font.DemiBold
                }
                InsidKeycap {
                    anchors.verticalCenter: parent.verticalCenter
                    label: "F"
                    s: strip.s * 0.85
                    fontSize: 15 * strip.s
                    color: Qt.rgba(1, 1, 1, 0.25)
                    border.color: Qt.rgba(1, 1, 1, 0.8)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "·  Багажник, аптечка —"
                    color: "white"
                    font.pixelSize: 13 * strip.s
                    font.weight: Font.DemiBold
                }
                InsidKeycap {
                    anchors.verticalCenter: parent.verticalCenter
                    label: "G"
                    s: strip.s * 0.85
                    fontSize: 15 * strip.s
                    color: Qt.rgba(1, 1, 1, 0.25)
                    border.color: Qt.rgba(1, 1, 1, 0.8)
                }
            }
        }
        Repeater {
            model: strip.items
            Row {
                required property var modelData
                spacing: 5 * strip.s
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData[0]
                    textFormat: Text.StyledText
                    color: "white"
                    font.pixelSize: 17 * strip.s
                    font.weight: Font.Bold
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    height: 22 * strip.s
                    width: Math.max(22 * strip.s, key.implicitWidth + 12 * strip.s)
                    radius: 5 * strip.s
                    color: Qt.rgba(1, 1, 1, 0.16)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.5)
                    Text {
                        id: key
                        anchors.centerIn: parent
                        text: modelData[1]
                        color: "white"
                        font.pixelSize: 13 * strip.s
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "держи " + strip.holdKey + " — все кнопки · F2 — скрыть"
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 12 * strip.s
        }
    }
}
