// INSID: full-screen splash — "the game is starting" / "the game is closing" / start errors.
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material

Item {
    id: splash
    property string title: ""
    property string subtitle: ""
    property bool busy: true
    property string tips: ""           // small lines under the text, e.g. advice while the game starts
    property string highlight: ""      // one line that must not be missed, in a bright box above the tips
    property bool vehicleHint: false   // the bright box shows "press the digit 1" with a drawn keycap
    Rectangle { anchors.fill: parent; color: "#1a0f2e" }
    Image {
        anchors.fill: parent
        source: "insid/insid-dusk.svg"
        sourceSize.width: 1920
        sourceSize.height: 1080
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0.07, 0.03, 0.16, 0.35) }
            GradientStop { position: 0.5; color: Qt.rgba(0.07, 0.03, 0.16, 0.55) }
            GradientStop { position: 1.0; color: Qt.rgba(0.07, 0.03, 0.16, 0.25) }
        }
    }
    Column {
        anchors.centerIn: parent
        spacing: 0
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: "insid/insid-logo-round.svg"
            width: 132
            height: 132
            sourceSize.width: 264
            sourceSize.height: 264
            smooth: true
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 18
            text: "INSID"
            color: "white"
            font.pixelSize: 26
            font.letterSpacing: 9
            font.weight: Font.Bold
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 6
            text: "GTA VI"
            color: "white"
            style: Text.Raised
            styleColor: Qt.rgba(0.55, 0.12, 0.45, 0.6)
            font.pixelSize: 64
            font.weight: Font.Black
            font.letterSpacing: 2
        }
        Item { width: 1; height: 34 }
        BusyIndicator {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 64
            height: 64
            running: splash.busy && splash.visible
            visible: splash.busy
            Material.accent: "#ffb15c"
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 22
            text: splash.title
            color: "white"
            font.pixelSize: 30
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 10
            width: Math.min(splash.width - 80, 760)
            text: splash.subtitle
            visible: text !== ""
            color: Qt.rgba(1, 1, 1, 0.9)
            font.pixelSize: 20
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }
        Item { width: 1; height: 30; visible: splash.tips !== "" || splash.highlight !== "" || splash.vehicleHint }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: splash.highlight !== "" || splash.vehicleHint
            width: splash.vehicleHint ? Math.min(splash.width - 80, 470) : Math.min(splash.width - 80, hlText.implicitWidth + 44)
            height: (splash.vehicleHint ? splashLine.height : hlText.implicitHeight) + 26
            radius: 16
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#ff5c8a" }
                GradientStop { position: 1; color: "#ffa24a" }
            }
            InsidVehicleKeyLine {
                id: splashLine
                visible: splash.vehicleHint
                stuckOnly: true
                x: 22
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 44
                fontSize: 19
                s: 1.1
                textColor: "white"
            }
            Text {
                id: hlText
                visible: !splash.vehicleHint
                anchors.centerIn: parent
                width: Math.min(implicitWidth, splash.width - 124)
                text: splash.highlight
                textFormat: Text.StyledText
                color: "white"
                font.pixelSize: 21
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
            }
        }
        Item { width: 1; height: 14; visible: splash.tips !== "" && (splash.highlight !== "" || splash.vehicleHint) }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: splash.tips !== ""
            width: Math.min(splash.width - 80, tipsText.implicitWidth + 44)
            height: tipsText.implicitHeight + 28
            y: 0
            radius: 16
            color: Qt.rgba(0.05, 0.03, 0.11, 0.55)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.14)
            Text {
                id: tipsText
                anchors.centerIn: parent
                width: Math.min(implicitWidth, splash.width - 124)
                text: splash.tips
                color: Qt.rgba(1, 1, 1, 0.92)
                font.pixelSize: 17
                lineHeight: 1.3
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
