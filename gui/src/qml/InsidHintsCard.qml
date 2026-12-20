// INSID: the card shown while the hint key is held: every controller button and its key.
import QtQuick

Rectangle {
    id: card
    property string holdKey: "Tab"
    readonly property var rows: [
        ["<font color='#7fb0ff'>✕</font>  Крестик", "Пробел", "в меню — Enter"],
        ["<font color='#ff86d6'>□</font>  Квадрат", "E", "или R"],
        ["<font color='#ff6f6f'>○</font>  Круг", "C", "в меню — Backspace"],
        ["<font color='#52d69a'>△</font>  Треугольник", "F", ""],
        ["L1", Qt.platform.os === "osx" || Qt.platform.os === "macos" ? "Caps / Tab" : "Caps Lock", "в машине — ПКМ"],
        ["R1", "Q", "в машине — ЛКМ"],
        ["L2", "ПКМ", "правая кнопка мыши; в машине — S"], ["R2", "ЛКМ", "левая кнопка мыши; в машине — W"],
        ["L3", "Shift", "в машине — E"], ["R3", "X", "или средняя кнопка мыши"],
        ["Крестовина", "Стрелки", ""], ["Options", "Esc", ""]]
    width: 800
    height: col.implicitHeight + 40
    radius: 16
    color: Qt.rgba(0.05, 0.03, 0.1, 0.82)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.16)
    Column {
        id: col
        x: 26
        y: 20
        width: parent.width - 52
        spacing: 7
        Item {
            width: parent.width
            height: title.implicitHeight
            Text {
                id: title
                text: "Кнопки джойстика"
                color: "white"
                font.pixelSize: 22
                font.weight: Font.DemiBold
            }
            Text {
                anchors.right: parent.right
                anchors.baseline: title.baseline
                text: "отпусти " + card.holdKey + " — скроется"
                color: Qt.rgba(1, 1, 1, 0.5)
                font.pixelSize: 14
            }
        }
        Rectangle {
            width: parent.width
            height: banner.implicitHeight + 14
            radius: 8
            color: Qt.rgba(1, 0.69, 0.36, 0.16)
            border.width: 1
            border.color: Qt.rgba(1, 0.69, 0.36, 0.45)
            Text {
                id: banner
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 20
                wrapMode: Text.WordWrap
                color: "white"
                font.pixelSize: 15
                textFormat: Text.StyledText
                text: "Машины, самолёты, катера, вертолёты — завести и заглушить клавишей <b>1</b>"
            }
        }
        Grid {
            columns: 2
            columnSpacing: 26
            rowSpacing: 8
            Repeater {
                model: card.rows
                Row {
                    required property var modelData
                    width: (col.width - 26) / 2
                    spacing: 8
                    Text {
                        width: 128
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData[0]
                        textFormat: Text.StyledText
                        color: "white"
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        id: kbox
                        anchors.verticalCenter: parent.verticalCenter
                        height: 26
                        width: Math.max(34, k.implicitWidth + 14)
                        radius: 5
                        color: Qt.rgba(1, 1, 1, 0.16)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.5)
                        Text {
                            id: k
                            anchors.centerIn: parent
                            text: modelData[1]
                            color: "white"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 128 - 16 - kbox.width
                        text: modelData[2]
                        color: Qt.rgba(1, 1, 1, 0.55)
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
