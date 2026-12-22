// INSID: the card shown while the hint key is held: the same three-column tables as the key list
// (controller button | keyboard key | what it does), on foot and in a vehicle side by side.
import QtQuick

Rectangle {
    id: card
    property string holdKey: "Tab"
    width: 1240
    height: col.implicitHeight + 40
    radius: 18
    color: Qt.rgba(0.05, 0.03, 0.1, 0.88)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.16)

    InsidKeysList { id: data; visible: false; width: 0; only: []; showBanner: false }

    Column {
        id: col
        x: 22
        y: 20
        width: parent.width - 44
        spacing: 12
        Item {
            width: parent.width
            height: title.implicitHeight
            Text {
                id: title
                text: "Управление"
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
            height: cardLine.height + 16
            radius: 10
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(1, 0.36, 0.54, 0.30) }
                GradientStop { position: 1; color: Qt.rgba(1, 0.64, 0.29, 0.30) }
            }
            border.width: 1
            border.color: Qt.rgba(1, 0.69, 0.36, 0.55)
            InsidVehicleKeyLine {
                id: cardLine
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 24
                fontSize: 15
            }
        }
        Row {
            spacing: 16
            InsidKeysSection {
                width: (col.width - 16) / 2
                section: data.sections[0]
                padColors: data.padColors
                fontSize: 14
                s: 0.9
            }
            Column {
                width: (col.width - 16) / 2
                spacing: 12
                InsidKeysSection {
                    width: parent.width
                    section: data.sections[1]
                    padColors: data.padColors
                    fontSize: 14
                    s: 0.9
                }
                InsidKeysSection {
                    width: parent.width
                    section: data.sections[2]
                    padColors: data.padColors
                    fontSize: 14
                    s: 0.9
                }
            }
        }
    }
}
