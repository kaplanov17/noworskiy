// INSID: one table of the key list. Three columns divided by lines:
// the controller button the game asks for | the keyboard key to press | what it does.
import QtQuick

Rectangle {
    id: card
    property var section
    property real s: 1
    property real fontSize: 15
    property var padColors: ({})
    readonly property real pad: Math.round(14 * s)
    readonly property real cellPad: Math.round(12 * s)
    // column widths: controller, keyboard, action (the rest)
    readonly property real padCol: Math.round(inner.width * 0.27)
    readonly property real keyCol: Math.round(inner.width * 0.33)
    readonly property color lineColor: Qt.rgba(1, 1, 1, 0.12)

    height: col.implicitHeight + pad * 2
    radius: Math.round(14 * s)
    color: Qt.rgba(1, 1, 1, 0.05)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.10)

    Column {
        id: col
        x: card.pad
        y: card.pad
        width: card.width - card.pad * 2
        spacing: 0

        // ---------- title ----------
        Row {
            spacing: Math.round(10 * card.s)
            bottomPadding: Math.round(10 * card.s)
            Text {
                anchors.baseline: parent.children[1].baseline
                text: card.section ? card.section.title : ""
                color: "#ffb15c"
                font.pixelSize: Math.round(card.fontSize * 1.2)
                font.weight: Font.Bold
            }
            Text {
                visible: !!(card.section && card.section.sub)
                text: card.section && card.section.sub ? card.section.sub : ""
                color: Qt.rgba(1, 1, 1, 0.6)
                font.pixelSize: Math.round(card.fontSize * 0.87)
            }
        }

        // ---------- the table ----------
        Rectangle {
            id: inner
            width: parent.width
            height: rows.implicitHeight
            radius: Math.round(10 * card.s)
            color: Qt.rgba(0, 0, 0, 0.18)
            border.width: 1
            border.color: card.lineColor
            clip: true

            // the two vertical lines between the columns, through the whole table
            Rectangle { x: card.padCol; width: 1; height: parent.height; color: card.lineColor }
            Rectangle { x: card.padCol + card.keyCol; width: 1; height: parent.height; color: card.lineColor }

            Column {
                id: rows
                width: parent.width

                // header
                Item {
                    width: parent.width
                    height: Math.round(32 * card.s)
                    Rectangle { anchors.fill: parent; color: Qt.rgba(1, 1, 1, 0.06) }
                    Repeater {
                        model: [["Джойстик", 0, card.padCol], ["Клавиатура", card.padCol, card.keyCol],
                                ["Действие", card.padCol + card.keyCol, inner.width - card.padCol - card.keyCol]]
                        Text {
                            required property var modelData
                            x: modelData[1] + card.cellPad
                            width: modelData[2] - card.cellPad * 2
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData[0]
                            color: Qt.rgba(1, 1, 1, 0.55)
                            font.pixelSize: Math.round(card.fontSize * 0.8)
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.3
                            elide: Text.ElideRight
                        }
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: card.lineColor }
                }

                Repeater {
                    model: card.section ? card.section.rows : []
                    delegate: Item {
                        id: row
                        required property var modelData
                        required property int index
                        width: rows.width
                        height: Math.max(Math.round(40 * card.s), actText.implicitHeight + Math.round(14 * card.s))

                        Rectangle {
                            anchors.fill: parent
                            color: row.index % 2 ? Qt.rgba(1, 1, 1, 0.025) : "transparent"
                        }
                        Rectangle {
                            visible: row.index > 0
                            width: parent.width
                            height: 1
                            color: Qt.rgba(1, 1, 1, 0.06)
                        }

                        // 1. controller button
                        Item {
                            x: card.cellPad
                            width: card.padCol - card.cellPad * 2
                            height: parent.height
                            readonly property string sym: row.modelData.pad
                            readonly property string tint: card.padColors[sym] || ""
                            Rectangle {
                                id: padPill
                                visible: parent.sym !== ""
                                anchors.verticalCenter: parent.verticalCenter
                                height: Math.round(26 * card.s)
                                width: Math.min(parent.width, Math.max(height, padText.implicitWidth + Math.round(16 * card.s)))
                                radius: height / 2
                                color: Qt.rgba(0, 0, 0, 0.35)
                                border.width: parent.tint ? 2 : 1
                                border.color: parent.tint ? parent.tint : Qt.rgba(1, 1, 1, 0.35)
                                Text {
                                    id: padText
                                    anchors.centerIn: parent
                                    text: parent.parent.sym
                                    color: parent.parent.tint ? parent.parent.tint : "white"
                                    font.pixelSize: Math.round(card.fontSize * (parent.parent.tint ? 1.05 : 0.85))
                                    font.weight: Font.Bold
                                }
                            }
                            // the name next to a colored symbol: "Крестик", "Квадрат"…
                            Text {
                                visible: parent.tint !== "" && card.padCol >= Math.round(150 * card.s)
                                x: padPill.width + Math.round(8 * card.s)
                                anchors.verticalCenter: parent.verticalCenter
                                text: ({ "✕": "Крестик", "○": "Круг", "□": "Квадрат", "△": "Треугольник" })[parent.sym] || ""
                                color: Qt.rgba(1, 1, 1, 0.75)
                                font.pixelSize: Math.round(card.fontSize * 0.87)
                            }
                            Text {
                                visible: parent.sym === ""
                                anchors.verticalCenter: parent.verticalCenter
                                text: "—"
                                color: Qt.rgba(1, 1, 1, 0.3)
                                font.pixelSize: card.fontSize
                            }
                        }

                        // 2. keyboard key(s)
                        Row {
                            x: card.padCol + card.cellPad
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Math.round(5 * card.s)
                            Repeater {
                                model: row.modelData.keys
                                delegate: InsidKeycap {
                                    required property var modelData
                                    label: modelData
                                    s: card.s
                                    fontSize: card.fontSize
                                }
                            }
                        }

                        // 3. what it does
                        Text {
                            id: actText
                            x: card.padCol + card.keyCol + card.cellPad
                            width: inner.width - x - card.cellPad
                            anchors.verticalCenter: parent.verticalCenter
                            text: row.modelData.act
                            color: "white"
                            font.pixelSize: card.fontSize
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }
    }
}
