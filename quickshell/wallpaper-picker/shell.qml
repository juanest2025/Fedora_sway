
import QtQuick
import QtQuick.Controls
import Qt.labs.folderlistmodel
import Quickshell

PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    focusable: true
    aboveWindows: true
    color: "transparent"

    property string wallpaperDir:
        "file://" + Quickshell.env("HOME") + "/wallpaper"

    function imageAt(offset) {
        let i = gallery.currentIndex + offset
        if (i < 0 || i >= wallpapers.count)
            return ""
        return wallpapers.get(i, "fileUrl")
    }

    FolderListModel {
        id: wallpapers
        folder: root.wallpaperDir
        nameFilters: [
            "*.jpg", "*.jpeg", "*.png",
            "*.webp", "*.bmp"
        ]
        showDirs: false
        showFiles: true
        caseSensitive: false
    }

    Rectangle {
        anchors.fill: parent
        color: "#bd080b12"

        Item {
            id: keyboard
            anchors.fill: parent
            focus: true

            Component.onCompleted: forceActiveFocus()

            Keys.onPressed: (event) => {
                // CERRAR
                if (event.key === Qt.Key_Escape) {
                    Qt.quit()
                    event.accepted = true
                }

                // DERECHA: L o flecha derecha
                else if (event.key === Qt.Key_L ||
                         event.key === Qt.Key_Right) {
                    gallery.incrementCurrentIndex()
                    event.accepted = true
                }

                // IZQUIERDA: H o flecha izquierda
                else if (event.key === Qt.Key_H ||
                         event.key === Qt.Key_Left) {
                    gallery.decrementCurrentIndex()
                    event.accepted = true
                }

                // APLICAR WALLPAPER
                else if (event.key === Qt.Key_Return ||
                         event.key === Qt.Key_Enter) {

                    if (wallpapers.count > 0) {
                        let path = wallpapers.get(
                            gallery.currentIndex, "filePath"
                        )

                        Quickshell.execDetached([
                            "bash", "-c",
                            'mkdir -p "$HOME/.config/sway"; ' +
                            'printf "%s\\n" "$1" > "$HOME/.config/sway/scripts/wallpaper"; ' +
                            'pkill -x swaybg 2>/dev/null; ' +
                            'swaybg -i "$1" -m fill >/dev/null 2>&1 &',
                            "wallpaper-picker",
                            path
                        ])

                        Qt.quit()
                    }

                    event.accepted = true
                }
            }
        }

        Rectangle {
            id: card

            width: Math.min(parent.width - 60, 1100)
            height: Math.min(parent.height - 60, 660)

            anchors.centerIn: parent

            radius: 24
            color: "#ee171b28"
            border.color: "#454d62"
            border.width: 1

            Text {
                anchors.top: parent.top
                anchors.topMargin: 25
                anchors.horizontalCenter: parent.horizontalCenter

                text: "WALLPAPER GALLERY"
                color: "#e5e9f0"
                font.pixelSize: 19
                font.bold: true
                font.letterSpacing: 3
            }

            Text {
                anchors.top: parent.top
                anchors.topMargin: 55
                anchors.horizontalCenter: parent.horizontalCenter

                text: wallpapers.count + " wallpapers"
                color: "#8993a8"
                font.pixelSize: 12
            }

            Image {
                anchors.left: parent.left
                anchors.leftMargin: 65
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -30

                width: 170
                height: 250

                source: root.imageAt(-1)
                fillMode: Image.PreserveAspectCrop
                opacity: 0.35
                visible: source != ""
            }

            Image {
                anchors.right: parent.right
                anchors.rightMargin: 65
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -30

                width: 170
                height: 250

                source: root.imageAt(1)
                fillMode: Image.PreserveAspectCrop
                opacity: 0.35
                visible: source != ""
            }

            Rectangle {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -30

                width: Math.min(card.width * 0.52, 560)
                height: 340

                radius: 12
                color: "#252b3b"
                border.color: "#a6b5d0"
                border.width: 2
                clip: true

                Image {
                    anchors.fill: parent
                    anchors.margins: 3

                    source: wallpapers.count > 0
                        ? wallpapers.get(gallery.currentIndex, "fileUrl")
                        : ""

                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                }
            }

            ListView {
                id: gallery

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 55

                width: parent.width - 100
                height: 110

                orientation: ListView.Horizontal
                spacing: 14
                clip: true

                model: wallpapers
                currentIndex: 0

                onCurrentIndexChanged:
                    positionViewAtIndex(currentIndex, ListView.Center)

                delegate: Rectangle {
                    required property int index
                    required property url fileUrl
                    required property string fileName

                    width: 125
                    height: 90

                    radius: 8
                    color: "#252b3b"

                    border.width: gallery.currentIndex === index ? 3 : 1
                    border.color: gallery.currentIndex === index
                        ? "#b4c5ff" : "#41495c"

                    clip: true

                    Image {
                        anchors.fill: parent
                        anchors.margins: 3

                        source: fileUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: gallery.currentIndex = index
                    }
                }
            }

            Text {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 17
                anchors.horizontalCenter: parent.horizontalCenter

                text: "H / L  Navigate       ENTER  Apply       ESC  Close"
                color: "#a6adc8"
                font.pixelSize: 12
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 25
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 17

                text: wallpapers.count > 0
                    ? (gallery.currentIndex + 1) + " / " + wallpapers.count
                    : "No images found"

                color: "#8993a8"
                font.pixelSize: 11
            }
        }
    }
}

