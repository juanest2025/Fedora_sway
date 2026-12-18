import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam

ShellRoot {
    id: root

    property date currentTime: new Date()
    property string pendingPassword: ""
    property bool waitingForPam: false
    property string statusMessage: ""
    property var passwordInput: null
    property color accent: "#89b4fa"

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.currentTime = new Date()
    }

    PamContext {
        id: pam
        config: "login"

        onPamMessage: {
            if (responseRequired && root.waitingForPam) {
                respond(root.pendingPassword)
                root.pendingPassword = ""
                root.waitingForPam = false
            }
        }

        onCompleted: result => {
            if (result === PamResult.Success) {
                sessionLock.locked = false
            } else if (result === PamResult.Failed) {
                root.statusMessage = "Contraseña incorrecta"
            } else if (result === PamResult.MaxTries) {
                root.statusMessage = "Se agotaron los intentos. Espera e inténtalo de nuevo."
            } else {
                root.statusMessage = "No se pudo verificar la contraseña."
            }
            if (root.passwordInput) {
                root.passwordInput.text = ""
                root.passwordInput.forceActiveFocus()
            }
        }

        onError: error => {
            root.statusMessage = "Error de autenticación"
            root.waitingForPam = false
            root.pendingPassword = ""
            if (root.passwordInput) {
                root.passwordInput.text = ""
                root.passwordInput.forceActiveFocus()
            }
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: true

        surface: Component {
            WlSessionLockSurface {
                color: "#11111b"

                Item {
                    id: face
                    anchors.fill: parent

                    Image {
                        anchors.fill: parent
                        source: "file:///home/juanes/wallpaper/Anime-Fireworks.png"
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: "#cc11111b"
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        border.color: "#89b4fa"
                        border.width: 1
                        opacity: 0.18
                    }

                    Column {
                        anchors.centerIn: parent
                        width: Math.min(parent.width - 48, 440)
                        spacing: 12

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Qt.formatDateTime(root.currentTime, "hh:mm")
                            color: "#cdd6f4"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: Math.min(face.height * 0.16, 112)
                            font.weight: Font.Light
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.currentTime.toLocaleDateString(Qt.locale("es_CO"), "dddd, d 'de' MMMM")
                            color: "#a6adc8"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 16
                        }

                        Item { width: 1; height: 20 }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Sesión bloqueada"
                            color: "#cdd6f4"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 17
                            font.weight: Font.Medium
                        }

                        TextField {
                            id: passwordField
                            width: parent.width
                            height: 52
                            placeholderText: "Introduce tu contraseña"
                            echoMode: TextInput.Password
                            passwordCharacter: "●"
                            color: "#cdd6f4"
                            placeholderTextColor: "#6c7086"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 15
                            horizontalAlignment: TextInput.AlignHCenter
                            verticalAlignment: TextInput.AlignVCenter
                            selectByMouse: false
                            enabled: !pam.active
                            focus: true

                            background: Rectangle {
                                radius: 12
                                color: "#991e1e2e"
                                border.width: 1
                                border.color: passwordField.activeFocus ? "#89b4fa" : "#45475a"
                            }

                            onAccepted: {
                                if (text.length === 0 || pam.active)
                                    return
                                root.statusMessage = "Verificando…"
                                root.pendingPassword = text
                                root.waitingForPam = true
                                if (!pam.start()) {
                                    root.waitingForPam = false
                                    root.pendingPassword = ""
                                    root.statusMessage = "No se pudo iniciar la autenticación"
                                }
                            }

                            Keys.onEscapePressed: event => {
                                passwordField.clear()
                                root.statusMessage = ""
                                event.accepted = true
                            }

                            Component.onCompleted: {
                                root.passwordInput = passwordField
                                forceActiveFocus()
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.statusMessage
                            color: root.statusMessage === "Contraseña incorrecta" ? "#f38ba8" : "#a6adc8"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            visible: root.statusMessage.length > 0
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "ENTER  ·  Desbloquear       ESC  ·  Limpiar"
                            color: "#6c7086"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                        }
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 24
                        text: "FEDORA  ·  SWAY"
                        color: "#6c7086"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.letterSpacing: 2
                    }
                }
            }
        }
    }
}
