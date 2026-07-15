pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: root

    property string text: "Действие"
    property string busyText: "Обрабатываем…"
    property bool busy: false
    property bool animationsEnabled: true
    property real highlightHueDeg: 210
    property string iconText: "✦"
    property bool decorativeSparkles: true
    property real textSaturation: 0.0
    property real letterPhase: 0
    property real iconPhase: 0
    property real orbitPhase: 0
    readonly property real normalizedHue: (((highlightHueDeg % 360) + 360) % 360) / 360
    readonly property color highlightColor: Qt.hsla(normalizedHue, 1.0, 0.70, 1.0)
    readonly property string displayText: busy ? busyText : text
    signal clicked()

    implicitWidth: 210
    implicitHeight: 52
    activeFocusOnTab: true
    transformOrigin: Item.Center
    opacity: enabled || busy ? 1.0 : 0.88
    scale: press.pressed ? 0.988 : (hover.hovered && enabled ? 1.004 : 1.0)

    NumberAnimation on letterPhase {
        from: 0
        to: Math.PI * 2
        duration: root.busy ? 1250 : 2100
        loops: Animation.Infinite
        running: root.animationsEnabled && root.visible
    }

    NumberAnimation on iconPhase {
        from: 0
        to: Math.PI * 2
        duration: root.busy ? 1050 : 1950
        loops: Animation.Infinite
        running: root.animationsEnabled && root.visible
    }

    NumberAnimation on orbitPhase {
        from: 0
        to: 1
        duration: root.busy ? 4600 : 6800
        loops: Animation.Infinite
        running: root.animationsEnabled && root.visible
    }

    transform: Translate {
        y: press.pressed ? 1.0 : (hover.hovered && root.enabled ? -0.5 : 0.0)
        Behavior on y {
            NumberAnimation {
                duration: press.pressed ? 110 : 300
                easing.type: Easing.OutCubic
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -6
        radius: 30
        color: "transparent"
        border.width: 5
        border.color: Qt.hsla(root.normalizedHue, 1.0, 0.70, 0.07)
        opacity: hover.hovered || root.activeFocus || root.busy ? 1.0 : 0.28
        scale: hover.hovered ? 1.008 : 0.988

        Behavior on opacity { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 460; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: 27
        color: "#08000000"
        border.width: 1
        border.color: hover.hovered
            ? Qt.hsla(root.normalizedHue, 1.0, 0.82, 0.28)
            : Qt.hsla(root.normalizedHue, 0.35, 0.82, 0.10)
        opacity: root.enabled || root.busy ? 1.0 : 0

        Behavior on border.color { ColorAnimation { duration: 390; easing.type: Easing.InOutCubic } }
        Behavior on opacity { NumberAnimation { duration: 280 } }
    }

    Rectangle {
        id: shell
        anchors.fill: parent
        radius: 24
        color: press.pressed
            ? Qt.hsla(root.normalizedHue, 0.48, 0.17, 0.96)
            : "#09090b"
        border.width: 1
        border.color: press.pressed
            ? Qt.hsla(root.normalizedHue, 1.0, 0.82, 0.72)
            : (hover.hovered
                ? Qt.hsla(root.normalizedHue, 1.0, 0.82, 0.38)
                : "#2f3035")

        Behavior on color { ColorAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on border.color { ColorAnimation { duration: 360; easing.type: Easing.InOutCubic } }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: 23
            color: "transparent"
            border.width: 1
            border.color: "#18ffffff"
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 7
            anchors.rightMargin: 7
            anchors.topMargin: 2
            height: 17
            radius: 17
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#22ffffff" }
                GradientStop { position: 0.42; color: "#0dffffff" }
                GradientStop { position: 1.0; color: "transparent" }
            }
            opacity: hover.hovered ? 0.95 : 0.62
            Behavior on opacity { NumberAnimation { duration: 380 } }
        }

        Rectangle {
            id: bottomHighlight
            anchors.fill: parent
            anchors.margins: 1
            radius: 23
            opacity: press.pressed ? 0.95 : (hover.hovered ? 0.72 : (root.activeFocus || root.busy ? 0.42 : 0.0))
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.60; color: "transparent" }
                GradientStop { position: 0.82; color: Qt.hsla(root.normalizedHue, 1.0, 0.70, 0.10) }
                GradientStop { position: 1.0; color: Qt.hsla(root.normalizedHue, 1.0, 0.70, 0.72) }
            }

            Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.InOutCubic } }
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            anchors.bottomMargin: 2
            height: 1
            color: Qt.hsla(root.normalizedHue, 1.0, 0.78, hover.hovered || press.pressed ? 0.78 : 0.18)
            Behavior on color { ColorAnimation { duration: 380 } }
        }
    }

    Canvas {
        id: orbitGlow
        anchors.fill: parent
        anchors.margins: -8
        antialiasing: true
        opacity: root.enabled || root.busy ? 0.88 : 0.58
        property real phase: root.orbitPhase

        onPhaseChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        function pointAt(progress) {
            const inset = 8
            const left = inset
            const top = inset
            const pathWidth = width - inset * 2
            const pathHeight = height - inset * 2
            const radius = pathHeight / 2
            const straight = Math.max(0, pathWidth - radius * 2)
            const arc = Math.PI * radius
            const perimeter = straight * 2 + arc * 2
            let distance = ((progress % 1) + 1) % 1 * perimeter

            if (distance < straight)
                return Qt.point(left + radius + distance, top)
            distance -= straight
            if (distance < arc) {
                const angle = -Math.PI / 2 + distance / radius
                return Qt.point(left + pathWidth - radius + Math.cos(angle) * radius,
                                top + radius + Math.sin(angle) * radius)
            }
            distance -= arc
            if (distance < straight)
                return Qt.point(left + pathWidth - radius - distance, top + pathHeight)
            distance -= straight
            const angle = Math.PI / 2 + distance / radius
            return Qt.point(left + radius + Math.cos(angle) * radius,
                            top + radius + Math.sin(angle) * radius)
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.lineCap = "round"
            const samples = 34
            const trailLength = 0.105

            for (let i = samples - 1; i >= 0; --i) {
                const tail = i / samples
                const first = pointAt(phase - tail * trailLength)
                const second = pointAt(phase - (tail + 1 / samples) * trailLength)
                const strength = 1 - tail
                ctx.beginPath()
                ctx.moveTo(second.x, second.y)
                ctx.lineTo(first.x, first.y)
                ctx.lineWidth = 0.7 + strength * 1.35
                ctx.strokeStyle = Qt.hsla(root.normalizedHue, 1.0, 0.76,
                                          0.035 + strength * 0.50)
                ctx.shadowBlur = 2 + strength * 7
                ctx.shadowColor = Qt.hsla(root.normalizedHue, 1.0, 0.70,
                                          0.12 + strength * 0.55)
                ctx.stroke()
            }

            const head = pointAt(phase)
            ctx.beginPath()
            ctx.arc(head.x, head.y, 1.8, 0, Math.PI * 2)
            ctx.fillStyle = Qt.hsla(root.normalizedHue, 1.0, 0.88, 0.92)
            ctx.shadowBlur = 10
            ctx.shadowColor = Qt.hsla(root.normalizedHue, 1.0, 0.72, 0.78)
            ctx.fill()
        }

        Behavior on opacity {
            NumberAnimation { duration: 420; easing.type: Easing.InOutCubic }
        }
    }
    Row {
        anchors.centerIn: parent
        spacing: 9

        Item {
            id: sparkleIcon
            objectName: "sparkleIcon"
            width: 24
            height: 24
            anchors.verticalCenter: parent.verticalCenter
            opacity: !root.enabled && !root.busy
                ? 0.12 + (Math.sin(root.iconPhase) + 1.0) * 0.07
                : (hover.hovered || press.pressed
                    ? 0.72
                    : (root.busy
                        ? 0.20 + (Math.sin(root.iconPhase) + 1.0) * 0.13
                        : 0.18 + (Math.sin(root.iconPhase) + 1.0) * 0.13))
            scale: root.busy
                ? 1.0 + (Math.sin(root.iconPhase) + 1.0) * 0.035
                : (!root.enabled
                    ? 0.985 + (Math.sin(root.iconPhase) + 1.0) * 0.018
                    : 1.0)

            Text {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: root.decorativeSparkles ? -2 : 0
                anchors.verticalCenterOffset: 1
                text: root.iconText
                color: root.textSaturation > 0
                    ? Qt.hsla(root.normalizedHue, Math.min(1.0, root.textSaturation + 0.28),
                              hover.hovered || press.pressed ? 0.82 : 0.66, 1.0)
                    : (hover.hovered || press.pressed ? "#eef4fa" : "#aeb4bc")
                font.family: "Segoe UI Symbol"
                font.pixelSize: root.decorativeSparkles ? 17 : 12
            }

            Text {
                x: 16
                y: 0
                text: "✦"
                visible: root.decorativeSparkles
                color: root.highlightColor
                font.family: "Segoe UI Symbol"
                font.pixelSize: 7
                opacity: 0.42
            }

            Text {
                x: 17
                y: 16
                text: "✦"
                visible: root.decorativeSparkles
                color: "#f4f4f5"
                font.family: "Segoe UI Symbol"
                font.pixelSize: 5
                opacity: 0.26
            }

        }

        Row {
            id: letters
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Repeater {
                model: root.displayText.length

                delegate: Text {
                    required property int index
                    objectName: "animatedLetter_" + index
                    readonly property real pulse: (Math.sin(root.letterPhase - index * 0.72) + 1.0) / 2.0
                    readonly property real shimmer: Math.pow(pulse, 1.35)
                    text: root.displayText.charAt(index)
                    color: !root.enabled && !root.busy
                        ? Qt.hsla(root.normalizedHue, Math.max(0.10, root.textSaturation),
                                  0.58 + shimmer * 0.24, 1.0)
                        : (hover.hovered || press.pressed || root.busy
                            ? Qt.hsla(root.normalizedHue, root.textSaturation,
                                      0.72 + shimmer * 0.28, 1.0)
                            : Qt.hsla(root.normalizedHue, root.textSaturation,
                                      0.62 + shimmer * 0.34, 1.0))
                    opacity: !root.enabled && !root.busy
                        ? 0.76 + shimmer * 0.24
                        : 0.74 + shimmer * 0.26
                    scale: root.enabled || root.busy
                        ? 1.0 + shimmer * (root.activeFocus || root.busy ? 0.045 : 0.020)
                        : 1.0
                    transformOrigin: Item.Center
                    font.family: "Segoe UI"
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 24
        color: "transparent"
        border.width: root.activeFocus ? 1 : 0
        border.color: Qt.hsla(root.normalizedHue, 1.0, 0.88, 0.78)
        opacity: root.activeFocus ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 260 } }
    }

    HoverHandler { id: hover; enabled: root.enabled }
    TapHandler { id: press; enabled: root.enabled; onTapped: root.clicked() }
    Keys.onSpacePressed: if (root.enabled) root.clicked()
    Keys.onReturnPressed: if (root.enabled) root.clicked()

    Behavior on scale {
        NumberAnimation {
            duration: press.pressed ? 105 : 330
            easing.type: Easing.OutCubic
        }
    }
    Behavior on opacity {
        NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
    }
}
