// INSID: one keyboard key drawn as a small keycap.
import QtQuick

Rectangle {
    id: cap
    property string label
    property real s: 1
    property real fontSize: 14
    height: Math.round(26 * s)
    width: Math.max(height, Math.round(capText.implicitWidth + 16 * s))
    radius: Math.round(6 * s)
    color: Qt.rgba(1, 1, 1, 0.10)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.32)
    // a thin lower edge, like a real key
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 1
        height: Math.max(1, Math.round(2 * cap.s))
        radius: cap.radius
        color: Qt.rgba(0, 0, 0, 0.28)
    }
    Text {
        id: capText
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -Math.round(1 * cap.s)
        text: cap.label
        color: "white"
        font.pixelSize: Math.round(cap.fontSize * 0.88)
        font.weight: Font.DemiBold
    }
}
