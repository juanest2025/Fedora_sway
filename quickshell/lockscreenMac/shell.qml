import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.UPower

ShellRoot {
    id: root

    // ── Personalización ──────────────────────────────
    readonly property string wallpaper: "file:///home/juanes/wallpaper/Anime-Fireworks.png"
    readonly property string userName: "Juanes"
    readonly property string avatar: "file://" + Quickshell.env("HOME") + "/.face"
    readonly property string uiFont: "Inter"
    // ─────────────────────────────────────────────────

    property date currentTime: new Date()
    property string password: ""          // compartida entre todos los monitores
    property string pendingPassword: ""
    property string statusMessage: ""
    property bool revealed: false         // muestra el campo de contraseña
    signal authFailed()

    readonly property bool entering: revealed || password.length > 0
                                     || pam.active || statusMessage.length > 0

    function reveal() {
        revealed = true
        idleTimer.restart()
    }

    function submit() {
        if (pam.active)
            return
        if (password.length === 0) {
            reveal()
            return
        }
        statusMessage = ""
        pendingPassword = password
        if (!pam.start()) {
            pendingPassword = ""
            statusMessage = "No se pudo iniciar la autenticación"
        }
    }

    function fail(message) {
        pendingPassword = ""
        password = ""
        statusMessage = message
        reveal()
        authFailed()
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.currentTime = new Date()
    }

    // Oculta el campo tras un rato sin actividad
    Timer {
        id: idleTimer
        interval: 12000
        onTriggered: {
            if (pam.active)
                return
            root.password = ""
            root.statusMessage = ""
            root.revealed = false
        }
    }

    // Da tiempo a liberar el bloqueo antes de cerrar
    Timer {
        id: quitTimer
        interval: 250
        onTriggered: Qt.quit()
    }

    PamContext {
        id: pam
        config: "login"

        onPamMessage: {
            if (responseRequired) {
                respond(root.pendingPassword)
                root.pendingPassword = ""
            }
        }

        onCompleted: result => {
            if (result === PamResult.Success) {
                root.password = ""
                sessionLock.locked = false
                quitTimer.start()
            } else if (result === PamResult.Failed) {
                root.fail("Contraseña incorrecta")
            } else if (result === PamResult.MaxTries) {
                root.fail("Demasiados intentos. Espera un momento.")
            } else {
                root.fail("No se pudo verificar la contraseña")
            }
        }

        onError: error => root.fail("Error de autenticación")
    }

    WlSessionLock {
        id: sessionLock
        locked: true

        surface: Component {
            WlSessionLockSurface {
                color: "black"

                Item {
                    id: face
                    anchors.fill: parent

                    // Fondo: nítido en reposo, desenfocado al escribir
                    Image {
                        anchors.fill: parent
                        source: root.wallpaper
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true

                        layer.enabled: true
                        layer.effect: MultiEffect {
                            autoPaddingEnabled: false
                            blurEnabled: true
                            blurMax: 48
                            blur: face.blurAmount
                            brightness: -0.12 * face.blurAmount
                        }
                    }

                    property real blurAmount: root.entering ? 1 : 0
                    Behavior on blurAmount { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }

                    // Sombreado suave para que el texto se lea
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "#55000000" }
                            GradientStop { position: 0.45; color: "#10000000" }
                            GradientStop { position: 1.0; color: "#77000000" }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            root.reveal()
                            field.forceActiveFocus()
                        }
                    }

                    // ── Batería (arriba a la derecha) ──
                    Row {
                        anchors { top: parent.top; right: parent.right; margins: 18 }
                        spacing: 8
                        visible: UPower.displayDevice.isLaptopBattery

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Math.round(UPower.displayDevice.percentage * 100) + " %"
                            color: "white"
                            font.family: root.uiFont
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }

                        Item {
                            width: 28
                            height: 13
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                width: 25
                                height: 13
                                radius: 4
                                color: "transparent"
                                border.color: "#99ffffff"

                                Rectangle {
                                    x: 2
                                    y: 2
                                    width: 21 * UPower.displayDevice.percentage
                                    height: 9
                                    radius: 2
                                    color: UPower.displayDevice.percentage <= 0.2 ? "#ff453a" : "white"
                                }
                            }

                            Rectangle {
                                x: 26
                                y: 4
                                width: 2
                                height: 5
                                radius: 1
                                color: "#99ffffff"
                            }
                        }
                    }

                    // ── Fecha y reloj ──
                    Column {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: face.height * 0.08
                        spacing: -4

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: {
                                const d = root.currentTime.toLocaleDateString(Qt.locale("es_CO"), "dddd, d 'de' MMMM")
                                return d.charAt(0).toUpperCase() + d.slice(1)
                            }
                            color: "#e6ffffff"
                            font.family: root.uiFont
                            font.pixelSize: Math.max(18, face.height * 0.028)
                            font.weight: Font.DemiBold
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: (root.currentTime.getHours() % 12 || 12) + ":" + Qt.formatDateTime(root.currentTime, "mm") 
                            color: "#d9ffffff"
                            font.family: root.uiFont
                            font.pixelSize: face.height * 0.15
                            font.weight: Font.Bold
                            font.letterSpacing: -2
                        }
                    }

                    // ── Usuario y contraseña (abajo) ──
                    Column {
                        id: login
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: face.height * 0.07
                        spacing: 10

                        Item {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 72
                            height: 72

                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: "#66ffffff"
                                visible: photo.status !== Image.Ready

                                Text {
                                    anchors.centerIn: parent
                                    text: root.userName.charAt(0).toUpperCase()
                                    color: "white"
                                    font.family: root.uiFont
                                    font.pixelSize: 30
                                    font.weight: Font.DemiBold
                                }
                            }

                            Image {
                                id: photo
                                anchors.fill: parent
                                source: root.avatar
                                sourceSize: Qt.size(144, 144)
                                fillMode: Image.PreserveAspectCrop
                                visible: false
                            }

                            Item {
                                id: circle
                                anchors.fill: parent
                                layer.enabled: true
                                visible: false
                                Rectangle { anchors.fill: parent; radius: width / 2 }
                            }

                            MultiEffect {
                                anchors.fill: parent
                                source: photo
                                visible: photo.status === Image.Ready
                                maskEnabled: true
                                maskSource: circle
                                maskThresholdMin: 0.5
                                maskSpreadAtMin: 1.0
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.userName
                            color: "white"
                            font.family: root.uiFont
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                        }

                        // Zona fija: el campo y la pista se alternan
                        Item {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 220
                            height: 34

                            Text {
                                anchors.centerIn: parent
                                text: "Introduce la contraseña"
                                color: "#b3ffffff"
                                font.family: root.uiFont
                                font.pixelSize: 12
                                opacity: root.entering ? 0 : 1
                                Behavior on opacity { NumberAnimation { duration: 200 } }
                            }

                            // Se oculta con opacidad para conservar el foco
                            TextField {
                                id: field
                                width: parent.width
                                height: parent.height
                                opacity: root.entering ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: 200 } }

                                focus: true
                                readOnly: pam.active
                                echoMode: TextInput.Password
                                passwordCharacter: "●"
                                passwordMaskDelay: 0
                                placeholderText: pam.active ? "Verificando…" : "Contraseña"
                                placeholderTextColor: "#99ffffff"
                                color: "white"
                                font.family: root.uiFont
                                font.pixelSize: text.length > 0 ? 10 : 13
                                font.letterSpacing: text.length > 0 ? 2 : 0
                                leftPadding: 14
                                rightPadding: 34
                                verticalAlignment: TextInput.AlignVCenter
                                selectByMouse: false

                                background: Rectangle {
                                    radius: height / 2
                                    color: "#40ffffff"
                                    border.color: "#33ffffff"
                                }

                                onTextEdited: {
                                    root.password = text
                                    root.statusMessage = ""
                                    root.reveal()
                                }
                                onAccepted: root.submit()

                                Keys.onPressed: event => {
                                    root.reveal()
                                    if (event.key === Qt.Key_Escape && !pam.active) {
                                        root.password = ""
                                        root.statusMessage = ""
                                        root.revealed = false
                                        event.accepted = true
                                    }
                                }

                                Component.onCompleted: {
                                    text = root.password
                                    forceActiveFocus()
                                }

                                // Botón de flecha, como en macOS
                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 22
                                    height: 22
                                    radius: 11
                                    color: "#55ffffff"
                                    visible: field.text.length > 0 && !pam.active

                                    Text {
                                        anchors.centerIn: parent
                                        text: "→"
                                        color: "white"
                                        font.pixelSize: 14
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: root.submit()
                                    }
                                }

                                // Sacudida al fallar
                                transform: Translate { id: offset }
                                SequentialAnimation {
                                    id: shake
                                    loops: 3
                                    NumberAnimation { target: offset; property: "x"; to: -12; duration: 45 }
                                    NumberAnimation { target: offset; property: "x"; to: 12; duration: 90 }
                                    NumberAnimation { target: offset; property: "x"; to: 0; duration: 45 }
                                }

                                Connections {
                                    target: root
                                    function onPasswordChanged() {
                                        if (field.text !== root.password)
                                            field.text = root.password
                                    }
                                    function onAuthFailed() {
                                        shake.restart()
                                        field.forceActiveFocus()
                                    }
                                }
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: 16
                            text: root.statusMessage
                            color: "#e6ffffff"
                            font.family: root.uiFont
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }
}
