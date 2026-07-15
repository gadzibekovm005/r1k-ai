pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls

ComboBox {
    id: control
    implicitWidth: 138
    implicitHeight: 42
    leftPadding: 13
    rightPadding: 34
    font.family: "Segoe UI"
    font.pixelSize: 12

    contentItem: Text {
        leftPadding: 0
        rightPadding: 0
        text: control.displayText
        font: control.font
        color: control.enabled ? "#e9e9eb" : "#58585d"
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    indicator: Text {
        x: control.width - width - 12
        anchors.verticalCenter: parent.verticalCenter
        text: "⌄"
        color: control.pressed ? "white" : "#85858a"
        font.pixelSize: 15
    }

    background: Rectangle {
        radius: 11
        color: control.down ? "#151516" : "#0b0b0c"
        border.width: 1
        border.color: control.activeFocus ? "#66666b" : (control.hovered ? "#3e3e42" : "#232326")
        Behavior on border.color { ColorAnimation { duration: 220 } }
    }

    delegate: ItemDelegate {
        id: delegateItem
        required property var modelData
        required property int index
        width: control.width
        height: 38
        text: String(modelData)
        highlighted: control.highlightedIndex === index
        contentItem: Text {
            text: delegateItem.text
            color: "#eeeeef"
            font: control.font
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle { color: delegateItem.highlighted ? "#1b1b1d" : "#0b0b0c" }
    }

    popup: Popup {
        y: control.height + 6
        width: control.width
        implicitHeight: Math.min(contentItem.implicitHeight + 10, 260)
        padding: 5
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
            currentIndex: control.highlightedIndex
            ScrollIndicator.vertical: ScrollIndicator { }
        }
        background: Rectangle {
            radius: 12
            color: "#080809"
            border.width: 1
            border.color: "#303034"
        }
    }
}

