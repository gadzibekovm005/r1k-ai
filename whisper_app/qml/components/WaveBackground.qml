import QtQuick

Item {
    id: root
    property bool running: true
    property real phase: 0
    property real pointerX: 0.72
    property real pointerY: 0.42

    Canvas {
        id: canvas
        anchors.fill: parent
        renderStrategy: Canvas.Immediate

        function drawWave(ctx, base, amplitude, frequency, speed, colors, offset) {
            const gradient = ctx.createLinearGradient(0, 0, width, height)
            for (let index = 0; index < colors.length; index++)
                gradient.addColorStop(index / (colors.length - 1), colors[index])

            ctx.beginPath()
            ctx.moveTo(0, height)
            for (let x = 0; x <= width; x += 10) {
                const distance = Math.abs(x / Math.max(width, 1) - root.pointerX)
                const influence = Math.max(0, 1 - distance * 2.7) * (root.pointerY - 0.5) * 22
                const y = height * base
                    + Math.sin(x * frequency + root.phase * speed + offset) * amplitude
                    + Math.sin(x * frequency * 0.39 - root.phase * speed * 0.68 + offset) * amplitude * 0.44
                    + influence
                ctx.lineTo(x, y)
            }
            ctx.lineTo(width, height)
            ctx.closePath()
            ctx.fillStyle = gradient
            ctx.fill()
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            drawWave(ctx, 0.57, 28, 0.0058, 0.48,
                     ["rgba(7,7,7,.18)", "rgba(58,58,61,.19)", "rgba(9,9,9,.22)"], 0.2)
            drawWave(ctx, 0.70, 43, 0.0078, 0.66,
                     ["rgba(3,3,3,.56)", "rgba(54,54,57,.28)", "rgba(10,10,11,.48)"], 1.5)
            drawWave(ctx, 0.84, 34, 0.0103, 0.88,
                     ["rgba(0,0,0,.91)", "rgba(42,42,44,.34)", "rgba(3,3,3,.82)"], 2.6)
        }

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
    }

    Timer {
        interval: 34
        repeat: true
        running: root.running && root.visible
        onTriggered: {
            root.phase += 0.42
            canvas.requestPaint()
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onPositionChanged: function(mouse) {
            root.pointerX = mouse.x / Math.max(width, 1)
            root.pointerY = mouse.y / Math.max(height, 1)
        }
    }
}
