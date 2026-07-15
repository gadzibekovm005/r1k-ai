import QtQuick
import QtQuick.Controls

Rectangle {
    id: root
    property string symbol: "•"
    property string description: ""
    property bool selected: false
    signal clicked()

    width: 46
    height: 46
    radius: 14
    color: selected ? "#16ffffff" : (hover.hovered ? "#0dffffff" : "transparent")
    border.width: selected ? 1 : 0
    border.color: "#18ffffff"
    scale: hover.hovered ? 1.035 : 1.0
    activeFocusOnTab: true

    Text {
        anchors.centerIn: parent
        text: root.symbol
        color: root.selected || hover.hovered ? "#f4f4f4" : "#73757b"
        font.family: "Segoe UI Symbol"
        font.pixelSize: 19
        font.weight: Font.DemiBold
        Behavior on color { ColorAnimation { duration: 220 } }
    }

    Rectangle {
        visible: root.selected
        width: 2
        height: 18
        radius: 1
        anchors.right: parent.right
        anchors.rightMargin: -13
        anchors.verticalCenter: parent.verticalCenter
        color: "white"
        opacity: 0.7
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.clicked() }
    Keys.onSpacePressed: root.clicked()
    Keys.onReturnPressed: root.clicked()

    ToolTip.visible: hover.hovered
    ToolTip.text: description
    ToolTip.delay: 500

    Behavior on color { ColorAnimation { duration: 220 } }
    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
}

