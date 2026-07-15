pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components"

Item {
    id: page
    objectName: "livePage"

    readonly property color textPrimary: "#f5f5f6"
    readonly property color textSecondary: "#a0a0a6"
    readonly property color textMuted: "#696970"
    readonly property color line: "#29292d"
    property real wavePhase: 0
    readonly property bool listening: controller.liveState === "LISTENING"
    readonly property bool thinking: controller.liveState === "THINKING"

    NumberAnimation on wavePhase {
        from: 0
        to: Math.PI * 2
        duration: page.listening ? 940 : (page.thinking ? 1480 : 2600)
        loops: Animation.Infinite
        running: controller.liveRunning && !controller.reducedMotion
    }

    RowLayout {
        anchors.fill: parent
        spacing: 18

        GlassCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 650
            interactive: false
            idleBorder: controller.liveRunning ? "#4a4a50" : "#242427"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 26
                spacing: 14

                ColumnLayout {
                    spacing: 3
                    Text {
                        text: "1  Активируйте живой ввод"
                        color: page.textPrimary
                        font.family: "Segoe UI"
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: "R1k AI будет слушать только пока вы удерживаете горячую клавишу"
                        color: page.textMuted
                        font.family: "Segoe UI"
                        font.pixelSize: 11
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 230

                    Rectangle {
                        id: liveOrb
                        objectName: "liveOrb"
                        anchors.centerIn: parent
                        width: 188
                        height: 188
                        radius: 94
                        color: "#080809"
                        border.width: page.listening ? 2 : 1
                        border.color: page.listening ? "#789bc0" : (controller.liveRunning ? "#68686e" : "#2b2b2f")
                        scale: page.listening ? 1.018 + (Math.sin(page.wavePhase) + 1) * 0.006 : 1.0

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 9
                            radius: width / 2
                            color: "transparent"
                            border.width: 1
                            border.color: controller.liveRunning ? "#22ffffff" : "#0dffffff"
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: page.listening ? 118 + Math.sin(page.wavePhase) * 7 : (page.thinking ? 126 : 92)
                            height: width
                            radius: width / 2
                            color: Qt.hsla(210 / 360, 0.72, 0.32, page.listening ? 0.12 : 0.045)
                            border.width: 1
                            border.color: Qt.hsla(210 / 360, 0.85, 0.74, page.listening ? 0.24 : 0.08)
                            opacity: controller.liveRunning ? 1.0 : 0.0
                            Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.InOutSine } }
                            Behavior on opacity { NumberAnimation { duration: 260 } }
                        }

                        Repeater {
                            model: 3
                            delegate: Rectangle {
                                required property int index
                                readonly property real motion: ((page.wavePhase / (Math.PI * 2) + index / 3) % 1)
                                anchors.centerIn: parent
                                width: 70 + motion * 94
                                height: width
                                radius: width / 2
                                color: "transparent"
                                border.width: 1
                                border.color: Qt.hsla(210 / 360, 0.82, 0.76, (1 - motion) * 0.30)
                                opacity: page.listening ? 1.0 : 0.0
                            }
                        }

                        Repeater {
                            model: 3
                            delegate: Item {
                                id: orbitDot
                                required property int index
                                anchors.centerIn: parent
                                width: 142
                                height: 142
                                rotation: page.wavePhase * 180 / Math.PI - index * 17
                                opacity: page.thinking ? 0.82 - index * 0.20 : 0.0

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 0
                                    width: 5 - orbitDot.index
                                    height: width
                                    radius: width / 2
                                    color: Qt.hsla(210 / 360, 0.95, 0.78, 0.95)
                                }
                            }
                        }

                        Row {
                            id: voiceBars
                            objectName: "voiceBars"
                            anchors.centerIn: parent
                            height: 78
                            spacing: 3

                            Repeater {
                                model: 11
                                delegate: Item {
                                    id: bar
                                    required property int index
                                    readonly property real centerWeight: 1 - Math.abs(index - 5) / 5
                                    readonly property real pulse: Math.abs(Math.sin(page.wavePhase * (page.listening ? 1.85 : 1.15) + index * 0.68))
                                    readonly property real barHeight: page.listening
                                        ? 10 + pulse * (18 + centerWeight * 34)
                                        : (page.thinking
                                            ? 9 + pulse * (13 + centerWeight * 20)
                                            : (controller.liveRunning
                                                ? 7 + pulse * (6 + centerWeight * 6)
                                                : 7 + index % 3 * 2))
                                    width: 6
                                    height: voiceBars.height

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 8
                                        height: bar.barHeight + 8
                                        radius: 4
                                        color: Qt.hsla(210 / 360, 0.95, 0.62, page.listening ? 0.14 : 0.07)
                                        opacity: controller.liveRunning ? 1.0 : 0.0
                                    }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 4
                                        height: bar.barHeight
                                        radius: 2
                                        color: page.listening
                                            ? Qt.hsla(210 / 360, 0.28, 0.86, 1.0)
                                            : (page.thinking ? "#d9e8f5" : (controller.liveRunning ? "#b7b7bc" : "#55555b"))
                                        opacity: 0.58 + bar.centerWeight * 0.36
                                        Behavior on height { NumberAnimation { duration: 105; easing.type: Easing.InOutSine } }
                                        Behavior on color { ColorAnimation { duration: 220 } }
                                    }
                                }
                            }
                        }
                        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                        Behavior on border.color { ColorAnimation { duration: 240 } }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: controller.liveStateText
                        color: page.textPrimary
                        font.family: "Segoe UI Variable Display"
                        font.pixelSize: 27
                        font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: controller.liveHint
                        color: page.textSecondary
                        font.family: "Segoe UI"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }

                LuminousButton {
                    id: startLiveButton
                    objectName: "startLiveButton"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 52
                    visible: !controller.liveRunning
                    enabled: !controller.busy && !controller.hotkeyCapturing
                    text: controller.hotkeyCapturing ? "Завершите запись клавиш" : "Активировать Live"
                    animationsEnabled: !controller.reducedMotion
                    onClicked: controller.startLive(liveModelCombo.currentText, liveLanguageCombo.currentText, liveDeviceCombo.currentText)
                }

                LuminousButton {
                    id: stopLiveButton
                    objectName: "stopLiveButton"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 52
                    visible: controller.liveRunning
                    enabled: !controller.liveStopping
                    text: "Остановить Live"
                    busyText: "Останавливаем…"
                    busy: controller.liveStopping
                    animationsEnabled: !controller.reducedMotion
                    highlightHueDeg: 355
                    textSaturation: 0.58
                    iconText: "■"
                    decorativeSparkles: false
                    onClicked: controller.stopLive()
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "Распознанный текст автоматически печатается в активном окне"
                    color: page.textMuted
                    font.family: "Segoe UI"
                    font.pixelSize: 10
                    wrapMode: Text.WordWrap
                }
            }
        }

        ColumnLayout {
            Layout.fillHeight: true
            Layout.preferredWidth: 350
            Layout.maximumWidth: 390
            spacing: 18

            GlassCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                interactive: false

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 10

                    Text {
                        text: "2  Настройте распознавание"
                        color: page.textPrimary
                        font.family: "Segoe UI"
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                    }

                    Text { text: "Модель"; color: page.textSecondary; font.family: "Segoe UI"; font.pixelSize: 11 }
                    DarkCombo {
                        id: liveModelCombo
                        objectName: "liveModelCombo"
                        Layout.fillWidth: true
                        enabled: !controller.liveRunning
                        model: ["tiny", "base", "small", "medium", "large"]
                        currentIndex: 2
                    }

                    Text { text: "Язык речи"; color: page.textSecondary; font.family: "Segoe UI"; font.pixelSize: 11 }
                    DarkCombo {
                        id: liveLanguageCombo
                        objectName: "liveLanguageCombo"
                        Layout.fillWidth: true
                        enabled: !controller.liveRunning
                        model: ["Russian", "English", "Auto"]
                        currentIndex: 0
                    }

                    Text { text: "Устройство"; color: page.textSecondary; font.family: "Segoe UI"; font.pixelSize: 11 }
                    DarkCombo {
                        id: liveDeviceCombo
                        objectName: "liveDeviceCombo"
                        Layout.fillWidth: true
                        enabled: !controller.liveRunning
                        model: ["Auto", "GPU", "CPU"]
                        currentIndex: 0
                    }

                    Item { Layout.fillHeight: true }

                    Text {
                        Layout.fillWidth: true
                        text: "Для Live рекомендуем small: модель быстро реагирует и сохраняет хорошую точность."
                        color: page.textMuted
                        font.family: "Segoe UI"
                        font.pixelSize: 10
                        wrapMode: Text.WordWrap
                        lineHeight: 1.25
                    }
                }
            }

            GlassCard {
                Layout.fillWidth: true
                Layout.preferredHeight: 198
                interactive: false
                idleBorder: controller.hotkeyCapturing ? "#6a6a70" : "#29292d"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 10

                    Text {
                        text: "3  Горячая клавиша"
                        color: page.textPrimary
                        font.family: "Segoe UI"
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        radius: 12
                        color: "#080809"
                        border.width: 1
                        border.color: controller.hotkeyCapturing ? "#77777d" : "#2d2d31"

                        Text {
                            anchors.centerIn: parent
                            text: controller.hotkeyText
                            color: controller.hotkeyCapturing ? "#ffffff" : page.textSecondary
                            font.family: "Cascadia Code"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }

                    AbstractButton {
                        id: hotkeyButton
                        objectName: "hotkeyCaptureButton"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        enabled: !controller.liveRunning && !controller.busy
                        hoverEnabled: true
                        activeFocusOnTab: true
                        text: controller.hotkeyCapturing ? "Отменить запись" : "Записать новое сочетание"
                        onClicked: controller.hotkeyCapturing ? controller.cancelHotkeyCapture() : controller.beginHotkeyCapture()
                        contentItem: Text {
                            text: hotkeyButton.text
                            color: hotkeyButton.enabled
                                ? (hotkeyButton.hovered ? "#ffffff" : page.textPrimary)
                                : page.textMuted
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            font.family: "Segoe UI"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        }
                        background: Rectangle {
                            radius: 11
                            color: hotkeyButton.enabled
                                ? (hotkeyButton.hovered ? "#1b1b1d" : "#101011")
                                : "#0c0c0d"
                            border.width: 1
                            border.color: hotkeyButton.activeFocus
                                ? "#72727a"
                                : (hotkeyButton.hovered ? "#56565c" : "#303034")
                            Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            Behavior on border.color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        }
                        opacity: enabled ? 1.0 : 0.62
                        Behavior on opacity { NumberAnimation { duration: 180 } }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: controller.hotkeyCapturing
                            ? "Нажмите одновременно до трёх клавиш и отпустите"
                            : "Удерживайте сочетание, говорите, затем отпустите"
                        color: page.textMuted
                        font.family: "Segoe UI"
                        font.pixelSize: 10
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
