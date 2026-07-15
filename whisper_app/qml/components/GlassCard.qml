import QtQuick

Rectangle {
    id: root
    property bool interactive: true
    property real hoverScale: 1.006
    property color idleBorder: "#1c1c1e"
    property color hoverBorder: "#454549"

    radius: 22
    color: hover.hovered && interactive ? "#101011" : "#0b0b0c"
    border.width: 1
    border.color: hover.hovered && interactive ? hoverBorder : idleBorder
    scale: hover.hovered && interactive ? hoverScale : 1.0

    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: hover.hovered ? "#151516" : "#101011" }
        GradientStop { position: 0.55; color: "#0a0a0b" }
        GradientStop { position: 1.0; color: "#050506" }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: parent.radius - 1
        color: "transparent"
        border.width: 1
        border.color: hover.hovered ? "#16ffffff" : "#0bffffff"
    }

    HoverHandler { id: hover; enabled: root.interactive }

    Behavior on color { ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on border.color { ColorAnimation { duration: 300; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
}

