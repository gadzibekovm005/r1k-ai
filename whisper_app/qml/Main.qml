pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import "components"

ApplicationWindow {
    id: window
    width: 1180
    height: 760
    minimumWidth: 980
    minimumHeight: 720
    visible: true
    color: "#000000"
    title: "R1k AI — локальная расшифровка"

    readonly property color textPrimary: "#f5f5f6"
    readonly property color textSecondary: "#a0a0a6"
    readonly property color textMuted: "#696970"
    readonly property color line: "#29292d"
    property int activeMode: 0

    onClosing: controller.prepareClose()

    WaveBackground {
        anchors.fill: parent
        running: !controller.reducedMotion
        opacity: 0.46
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#f5000000" }
            GradientStop { position: 0.64; color: "#dc000000" }
            GradientStop { position: 1.0; color: "#f0000000" }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 32
        spacing: 20

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            spacing: 12

            Rectangle {
                Layout.preferredWidth: 38
                Layout.preferredHeight: 38
                radius: 12
                color: "#0c0c0d"
                border.width: 1
                border.color: "#444449"
                Text {
                    anchors.centerIn: parent
                    text: "W"
                    color: window.textPrimary
                    font.family: "Segoe UI"
                    font.pixelSize: 15
                    font.weight: Font.Bold
                }
            }

            Column {
                spacing: 1
                Text {
                    text: "WHISPER"
                    color: window.textPrimary
                    font.family: "Segoe UI"
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    font.letterSpacing: 1.2
                }
                Text {
                    text: "Локальная расшифровка"
                    color: window.textMuted
                    font.family: "Segoe UI"
                    font.pixelSize: 11
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredWidth: statusText.implicitWidth + 30
                Layout.preferredHeight: 34
                radius: 11
                color: "#09090a"
                border.width: 1
                border.color: controller.busy ? "#4c4c52" : window.line
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 7
                        height: 7
                        radius: 4
                        color: controller.busy ? "#ffffff" : "#77777d"
                        SequentialAnimation on opacity {
                            running: controller.busy && !controller.reducedMotion
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.25; duration: 700 }
                            NumberAnimation { to: 1.0; duration: 700 }
                        }
                    }
                    Text {
                        id: statusText
                        anchors.verticalCenter: parent.verticalCenter
                        text: controller.statusText
                        color: window.textSecondary
                        font.family: "Segoe UI"
                        font.pixelSize: 11
                    }
                }
            }

            AbstractButton {
                id: logButton
                hoverEnabled: true
                objectName: "logButton"
                Layout.preferredHeight: 34
                text: "Журнал"
                onClicked: logPopup.open()
                contentItem: Text {
                    text: logButton.text
                    color: logButton.hovered ? window.textPrimary : window.textSecondary
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.family: "Segoe UI"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
                background: Rectangle {
                    radius: 11
                    color: logButton.hovered ? "#151516" : "#09090a"
                    border.width: 1
                    border.color: logButton.hovered ? "#4c4c51" : window.line
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 38
            spacing: 8

            AbstractButton {
                id: filesModeButton
                objectName: "filesModeButton"
                hoverEnabled: true
                Layout.preferredWidth: 126
                Layout.preferredHeight: 36
                enabled: !controller.workloadActive
                text: "Файлы"
                onClicked: window.activeMode = 0
                contentItem: Text {
                    text: filesModeButton.text
                    color: window.activeMode === 0
                        ? window.textPrimary
                        : (filesModeButton.hovered ? window.textSecondary : window.textMuted)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.family: "Segoe UI"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
                background: Rectangle {
                    radius: 11
                    color: window.activeMode === 0
                        ? (filesModeButton.hovered ? "#202022" : "#181819")
                        : (filesModeButton.hovered ? "#111112" : "#09090a")
                    border.width: 1
                    border.color: window.activeMode === 0
                        ? (filesModeButton.hovered ? "#6b6b72" : "#515157")
                        : (filesModeButton.hovered ? "#3a3a3f" : window.line)
                    Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on border.color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
                }
            }

            AbstractButton {
                id: liveModeButton
                objectName: "liveModeButton"
                hoverEnabled: true
                Layout.preferredWidth: 126
                Layout.preferredHeight: 36
                enabled: !controller.workloadActive
                text: "Живой ввод"
                onClicked: window.activeMode = 1
                contentItem: Text {
                    text: liveModeButton.text
                    color: window.activeMode === 1
                        ? window.textPrimary
                        : (liveModeButton.hovered ? window.textSecondary : window.textMuted)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.family: "Segoe UI"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
                background: Rectangle {
                    radius: 11
                    color: window.activeMode === 1
                        ? (liveModeButton.hovered ? "#202022" : "#181819")
                        : (liveModeButton.hovered ? "#111112" : "#09090a")
                    border.width: 1
                    border.color: window.activeMode === 1
                        ? (liveModeButton.hovered ? "#6b6b72" : "#515157")
                        : (liveModeButton.hovered ? "#3a3a3f" : window.line)
                    Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on border.color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
                }
            }

            Item { Layout.fillWidth: true }

            Text {
                text: controller.workloadActive ? "Сначала завершите текущую операцию" : "Выберите режим работы"
                color: window.textMuted
                font.family: "Segoe UI"
                font.pixelSize: 10
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            Text {
                text: window.activeMode === 0 ? "Превратите запись в текст" : "Говорите — текст появится там, где вы работаете"
                color: window.textPrimary
                font.family: "Segoe UI Variable Display"
                font.pixelSize: 34
                font.weight: Font.DemiBold
            }
            Text {
                text: window.activeMode === 0 ? "Добавьте аудио или видео, проверьте настройки и запустите расшифровку. Файлы остаются на компьютере." : "Удерживайте горячую клавишу, говорите и отпустите — R1k AI напечатает распознанный текст в активном окне."
                color: window.textSecondary
                font.family: "Segoe UI"
                font.pixelSize: 14
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: window.activeMode === 0
            spacing: 18

            GlassCard {
                id: filesCard
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 650
                interactive: false
                property bool dragActive: fileDropArea.containsDrag

                DropArea {
                    id: fileDropArea
                    anchors.fill: parent
                    enabled: !controller.busy
                    onDropped: function(drop) {
                        if (drop.hasUrls) {
                            controller.addDroppedFiles(drop.urls)
                            drop.acceptProposedAction()
                        }
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 15

                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            spacing: 3
                            Text {
                                text: "1  Добавьте файлы"
                                color: window.textPrimary
                                font.family: "Segoe UI"
                                font.pixelSize: 17
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: controller.hasFiles ? controller.fileCountText : "MP3, WAV, M4A, FLAC, MP4, MKV и другие"
                                color: window.textMuted
                                font.family: "Segoe UI"
                                font.pixelSize: 11
                            }
                        }
                        Item { Layout.fillWidth: true }
                        AbstractButton {
                            id: chooseButton
                            hoverEnabled: true
                            objectName: "chooseFilesButton"
                            enabled: !controller.busy
                            Layout.preferredWidth: 152
                            Layout.preferredHeight: 40
                            text: controller.hasFiles ? "+ Добавить ещё" : "+ Выбрать файлы"
                            onClicked: controller.chooseFiles()
                            contentItem: Text {
                                text: chooseButton.text
                                color: chooseButton.enabled ? window.textPrimary : window.textMuted
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                font.family: "Segoe UI"
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            background: Rectangle {
                                radius: 12
                                color: chooseButton.hovered ? "#202022" : "#141415"
                                border.width: 1
                                border.color: chooseButton.hovered ? "#68686e" : "#38383c"
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 16
                        color: "#070708"
                        border.width: 1
                        border.color: filesCard.dragActive ? "#808086" : "#222225"

                        Column {
                            anchors.centerIn: parent
                            spacing: 9
                            visible: !controller.hasFiles
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Перетащите файлы сюда"
                                color: window.textSecondary
                                font.family: "Segoe UI"
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "или нажмите «Выбрать файлы» выше"
                                color: window.textMuted
                                font.family: "Segoe UI"
                                font.pixelSize: 12
                            }
                        }

                        ListView {
                            id: filesList
                            anchors.fill: parent
                            anchors.margins: 10
                            visible: controller.hasFiles
                            clip: true
                            spacing: 6
                            model: controller.fileItems
                            delegate: Rectangle {
                                id: fileRow
                                required property var modelData
                                required property int index
                                width: filesList.width
                                height: 52
                                radius: 11
                                color: "#0d0d0e"
                                border.width: 1
                                border.color: "#202023"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 10
                                    spacing: 12
                                    Rectangle {
                                        Layout.preferredWidth: 32
                                        Layout.preferredHeight: 32
                                        radius: 9
                                        color: "#171719"
                                        Text {
                                            anchors.centerIn: parent
                                            text: fileRow.modelData.type
                                            color: window.textSecondary
                                            font.family: "Cascadia Code"
                                            font.pixelSize: 8
                                            font.weight: Font.Bold
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text {
                                            Layout.fillWidth: true
                                            text: fileRow.modelData.name
                                            color: window.textPrimary
                                            elide: Text.ElideMiddle
                                            font.family: "Segoe UI"
                                            font.pixelSize: 12
                                        }
                                        Text {
                                            text: fileRow.modelData.state === "processing" ? "Расшифровывается" : (fileRow.modelData.state === "done" ? "Готово" : (fileRow.modelData.state === "error" ? "Ошибка" : "Готов к запуску"))
                                            color: fileRow.modelData.state === "error" ? "#ff8f8f" : window.textMuted
                                            font.family: "Segoe UI"
                                            font.pixelSize: 10
                                        }
                                    }
                                    AbstractButton {
                                        id: removeButton
                                        hoverEnabled: true
                                        objectName: "removeFileButton_" + fileRow.index
                                        visible: !controller.busy
                                        Layout.preferredWidth: 32
                                        Layout.preferredHeight: 32
                                        text: "×"
                                        onClicked: controller.removeFile(fileRow.index)
                                        contentItem: Text {
                                            text: removeButton.text
                                            color: removeButton.hovered ? "#ffffff" : "#77777d"
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                            font.pixelSize: 17
                                        }
                                        background: Rectangle {
                                            radius: 9
                                            color: removeButton.hovered ? "#29292d" : "transparent"
                                        }
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: controller.hasFiles && !controller.busy
                        Text {
                            text: "Текст сохранится рядом с исходным файлом"
                            color: window.textMuted
                            font.family: "Segoe UI"
                            font.pixelSize: 10
                        }
                        Item { Layout.fillWidth: true }
                        AbstractButton {
                            id: clearButton
                            hoverEnabled: true
                            objectName: "clearFilesButton"
                            text: "Очистить очередь"
                            onClicked: controller.clearFiles()
                            contentItem: Text {
                                text: clearButton.text
                                color: clearButton.hovered ? window.textPrimary : window.textMuted
                                font.family: "Segoe UI"
                                font.pixelSize: 10
                            }
                            background: Item { }
                        }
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
                            color: window.textPrimary
                            font.family: "Segoe UI"
                            font.pixelSize: 17
                            font.weight: Font.DemiBold
                        }

                        Text { text: "Модель"; color: window.textSecondary; font.family: "Segoe UI"; font.pixelSize: 11 }
                        DarkCombo { id: modelCombo; objectName: "modelCombo"; enabled: !controller.busy; model: ["tiny", "base", "small", "medium", "large"]; currentIndex: 2; Layout.fillWidth: true }

                        Text { text: "Язык записи"; color: window.textSecondary; font.family: "Segoe UI"; font.pixelSize: 11 }
                        DarkCombo { id: languageCombo; objectName: "languageCombo"; enabled: !controller.busy; model: ["Russian", "English", "Auto"]; currentIndex: 0; Layout.fillWidth: true }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 5
                                Text { text: "Режим"; color: window.textSecondary; font.family: "Segoe UI"; font.pixelSize: 11 }
                                DarkCombo { id: taskCombo; objectName: "taskCombo"; enabled: !controller.busy; model: ["transcribe", "translate"]; currentIndex: 0; Layout.fillWidth: true }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 5
                                Text { text: "Устройство"; color: window.textSecondary; font.family: "Segoe UI"; font.pixelSize: 11 }
                                DarkCombo { id: deviceCombo; objectName: "deviceCombo"; enabled: !controller.busy; model: ["Auto", "GPU", "CPU"]; currentIndex: 0; Layout.fillWidth: true }
                            }
                        }

                        Item { Layout.fillHeight: true }
                        Text {
                            Layout.fillWidth: true
                            text: "small — быстрее. medium — точнее."
                            color: window.textMuted
                            font.family: "Segoe UI"
                            font.pixelSize: 10
                        }
                    }
                }

                GlassCard {
                    Layout.fillWidth: true
                    Layout.preferredHeight: controller.busy ? 195 : (controller.progress >= 1.0 ? 205 : 148)
                    interactive: false
                    idleBorder: controller.hasFiles ? "#3a3a3f" : "#242427"

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 19
                        spacing: 10

                        Text {
                            text: "3  Запустите"
                            color: window.textPrimary
                            font.family: "Segoe UI"
                            font.pixelSize: 17
                            font.weight: Font.DemiBold
                        }

                        LuminousButton {
                            id: startButton
                            objectName: "startBatchButton"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 50
                            text: controller.hasFiles ? "Начать расшифровку" : "Сначала добавьте файлы"
                            busyText: "Расшифровываем…"
                            busy: controller.busy
                            enabled: controller.hasFiles && !controller.busy
                            animationsEnabled: !controller.reducedMotion
                            onClicked: controller.startBatch(modelCombo.currentText, languageCombo.currentText, taskCombo.currentText, deviceCombo.currentText)
                        }

                        LuminousButton {
                            id: stopButton
                            objectName: "stopBatchButton"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 42
                            visible: controller.busy
                            enabled: !controller.stopping
                            text: "Остановить"
                            busyText: "Останавливаем…"
                            busy: controller.stopping
                            animationsEnabled: !controller.reducedMotion
                            highlightHueDeg: 355
                            textSaturation: 0.58
                            iconText: "■"
                            decorativeSparkles: false
                            onClicked: controller.stopBatch()
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 4
                            visible: controller.busy || controller.progress > 0
                            radius: 2
                            color: "#222225"
                            Rectangle {
                                width: parent.width * controller.progress
                                height: parent.height
                                radius: 2
                                color: "#efeff1"
                                Behavior on width { NumberAnimation { duration: 240 } }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: controller.busy || controller.progress > 0
                            Text {
                                Layout.fillWidth: true
                                text: controller.currentFile || controller.statusText
                                elide: Text.ElideMiddle
                                color: window.textMuted
                                font.family: "Segoe UI"
                                font.pixelSize: 10
                            }
                            Text {
                                text: Math.round(controller.progress * 100) + "%"
                                color: window.textSecondary
                                font.family: "Cascadia Code"
                                font.pixelSize: 10
                            }
                        }

                        AbstractButton {
                            id: resultsButton
                            hoverEnabled: true
                            objectName: "openResultsButton"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            visible: !controller.busy && controller.progress >= 1.0
                            text: "Открыть папку с результатом"
                            onClicked: controller.openResults()
                            contentItem: Text {
                                text: resultsButton.text
                                color: resultsButton.hovered ? window.textPrimary : window.textSecondary
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                font.family: "Segoe UI"
                                font.pixelSize: 10
                            }
                            background: Rectangle {
                                radius: 10
                                color: resultsButton.hovered ? "#171719" : "#0c0c0d"
                                border.width: 1
                                border.color: window.line
                            }
                        }
                    }
                }
            }
        }
        LivePage {
            objectName: "livePage"
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: window.activeMode === 1
        }

    }

    Popup {
        id: logPopup
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(window.width - 100, 760)
        height: Math.min(window.height - 100, 480)
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        padding: 22
        onOpened: Qt.callLater(function() { logScroll.scrollToEnd() })

        background: Rectangle {
            radius: 20
            color: "#f50a0a0b"
            border.width: 1
            border.color: "#3b3b40"
        }

        contentItem: ColumnLayout {
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Журнал обработки"
                    color: window.textPrimary
                    font.family: "Segoe UI"
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                }
                AbstractButton {
                    id: closeLogButton
                    hoverEnabled: true
                    text: "Закрыть"
                    onClicked: logPopup.close()
                    contentItem: Text { text: closeLogButton.text; color: window.textSecondary; font.family: "Segoe UI"; font.pixelSize: 11 }
                    background: Item { }
                }
            }
            ScrollView {
                id: logScroll
                objectName: "logScroll"
                property bool updatePending: false
                property bool pendingFollowTail: true
                property real savedContentY: 0
                property int updateGeneration: 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded
                background: Rectangle {
                    radius: 12
                    color: "#070708"
                    border.width: 1
                    border.color: "#232326"
                }

                function maximumContentY() {
                    const flickable = contentItem
                    return flickable ? Math.max(0, flickable.contentHeight - flickable.height) : 0
                }

                function scrollToEnd() {
                    const flickable = contentItem
                    if (flickable)
                        flickable.contentY = maximumContentY()
                }

                function updateLog(value) {
                    const flickable = contentItem
                    if (!flickable) {
                        logTextArea.text = value
                        return
                    }

                    if (!updatePending) {
                        const oldMaximum = maximumContentY()
                        savedContentY = Math.max(0, flickable.contentY)
                        pendingFollowTail = oldMaximum - savedContentY <= 48
                    }

                    updatePending = true
                    const generation = ++updateGeneration
                    logTextArea.text = value
                    Qt.callLater(function() {
                        if (generation !== updateGeneration)
                            return
                        const newMaximum = maximumContentY()
                        flickable.contentY = pendingFollowTail
                            ? newMaximum
                            : Math.min(savedContentY, newMaximum)
                        updatePending = false
                    })
                }

                Connections {
                    target: controller
                    function onLogChanged() { logScroll.updateLog(controller.logText) }
                }

                TextArea {
                    id: logTextArea
                    objectName: "logTextArea"
                    width: logScroll.availableWidth
                    readOnly: true
                    selectByMouse: true
                    text: ""
                    color: "#b4b4b8"
                    selectionColor: "#4a4a4e"
                    selectedTextColor: "white"
                    wrapMode: TextEdit.Wrap
                    font.family: "Cascadia Code"
                    font.pixelSize: 10
                    padding: 12
                    background: Item { }
                    Component.onCompleted: text = controller.logText
                }
            }
        }
    }
}
