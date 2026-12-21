// INSID: one card of the key list: a title, a short hint, then rows "action — keycaps".
import QtQuick

Rectangle {
    id: card
    property var section
    property real s: 1
    property real fontSize: 15
    readonly property bool padSection: section && section.rows.length > 0 && section.rows[0].pad !== undefined
    readonly property real pad: Math.round(16 * s)

    height: col.implicitHeight + pad * 2
    radius: Math.round(14 * s)
    color: Qt.rgba(1, 1, 1, 0.05)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.09)

    Column {
        id: col
        x: card.pad
        y: card.pad
        width: card.width - card.pad * 2
        spacing: 0

        Text {
            width: parent.width
            text: card.section ? card.section.title : ""
            color: "#ffb15c"
            font.pixelSize: Math.round(card.fontSize * 1.15)
            font.weight: Font.Bold
            wrapMode: Text.WordWrap
        }
        Text {
            visible: card.section && card.section.sub !== ""
            width: parent.width
            topPadding: Math.round(3 * card.s)
            text: card.section ? card.section.sub : ""
            color: Qt.rgba(1, 1, 1, 0.55)
            font.pixelSize: Math.round(card.fontSize * 0.87)
            wrapMode: Text.WordWrap
        }
        Item { width: 1; height: Math.round(10 * card.s) }

        Repeater {
            model: card.section ? card.section.rows : []
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                width: col.width
                height: Math.max(Math.round(38 * card.s), Math.max(left.implicitHeight, keys.height) + Math.round(12 * card.s))

                // thin line between rows
                Rectangle {
                    visible: row.index > 0
                    width: parent.width
                    height: 1
                    color: Qt.rgba(1, 1, 1, 0.07)
                }

                // left: the action (or the controller button) and the quiet note under it
                Column {
                    id: left
                    anchors.left: parent.left
                    anchors.right: keys.left
                    anchors.rightMargin: Math.round(12 * card.s)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.round(2 * card.s)
                    Row {
                        spacing: Math.round(8 * card.s)
                        width: parent.width
                        Rectangle {
                            visible: row.modelData.pad !== undefined
                            anchors.verticalCenter: parent.verticalCenter
                            height: Math.round(24 * card.s)
                            width: Math.max(height, padText.implicitWidth + Math.round(12 * card.s))
                            radius: height / 2
                            color: Qt.rgba(0, 0, 0, 0.35)
                            border.width: 1
                            border.color: row.modelData.color ? row.modelData.color : Qt.rgba(1, 1, 1, 0.35)
                            Text {
                                id: padText
                                anchors.centerIn: parent
                                text: row.modelData.pad !== undefined ? row.modelData.pad : ""
                                color: row.modelData.color ? row.modelData.color : "white"
                                font.pixelSize: Math.round(card.fontSize * 0.85)
                                font.weight: Font.Bold
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: text !== ""
                            width: parent.width - (row.modelData.pad !== undefined ? Math.round(40 * card.s) : 0)
                            // a controller button with no name of its own: its note goes right next to it
                            readonly property bool noteInline: row.modelData.act === "" && row.modelData.note !== ""
                            text: noteInline ? row.modelData.note : row.modelData.act
                            color: noteInline ? Qt.rgba(1, 1, 1, 0.55)
                                   : (row.modelData.pad !== undefined ? Qt.rgba(1, 1, 1, 0.75) : "white")
                            font.pixelSize: card.fontSize
                            font.weight: row.modelData.pad !== undefined ? Font.Normal : Font.Medium
                            wrapMode: Text.WordWrap
                        }
                    }
                    Text {
                        visible: row.modelData.note !== "" && row.modelData.act !== ""
                        width: parent.width
                        text: row.modelData.note
                        color: Qt.rgba(1, 1, 1, 0.5)
                        font.pixelSize: Math.round(card.fontSize * 0.82)
                        wrapMode: Text.WordWrap
                    }
                }

                // right: the keycaps, right-aligned so they line up in one column
                Row {
                    id: keys
                    anchors.right: parent.right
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
            }
        }
    }
}
