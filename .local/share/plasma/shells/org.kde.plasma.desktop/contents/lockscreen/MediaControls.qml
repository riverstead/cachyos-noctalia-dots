/*
    Noctalia-inspired Frosted Media Pill for KDE Plasma 6.8 Lock Screen
*/

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

Item {
    id: mediaRoot
    visible: instantiator.count > 0
    implicitHeight: instantiator.count > 0 ? 64 : 0
    implicitWidth: 360

    Repeater {
        id: instantiator
        model: Mpris.MultiplexerModel {}

        Rectangle {
            id: mediaCard
            anchors.fill: parent
            radius: 16
            color: Qt.rgba(14 / 255, 14 / 255, 16 / 255, 0.82)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.13)
            clip: true

            property real progressRatio: (model.length > 0 && model.position >= 0)
                ? Math.min(1.0, Math.max(0.0, model.position / model.length))
                : 0.0

            // Subtle 2px progress line along the very bottom edge (never covers text!)
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 2
                color: Qt.rgba(1, 1, 1, 0.08)
                visible: model.length > 0

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * mediaCard.progressRatio
                    color: Qt.rgba(0.95, 0.96, 0.98, 0.78)
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                anchors.bottomMargin: 2
                spacing: 10
                enabled: model.canControl

                // Rounded album art
                Rectangle {
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 44
                    radius: 10
                    color: Qt.rgba(1, 1, 1, 0.08)
                    clip: true

                    Image {
                        anchors.fill: parent
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        source: model.artUrl
                        visible: status === Image.Ready
                    }

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 22
                        height: 22
                        source: "media-playback-start"
                        color: "#cfd6e6"
                        visible: parent.children[0].status !== Image.Ready
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        text: model.track.length > 0
                            ? model.track
                            : (model.playbackStatus > Mpris.PlaybackStatus.Stopped ? "Playing" : "Paused")
                        color: "#f5f7ff"
                        font.family: "Inter"
                        font.pointSize: 10
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        text: model.artist || model.identity
                        color: Qt.rgba(0.82, 0.85, 0.90, 0.72)
                        font.family: "Inter"
                        font.pointSize: 8.8
                    }
                }

                RowLayout {
                    spacing: 2

                    PlasmaComponents3.ToolButton {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        visible: model.canGoBack || model.canGoNext
                        enabled: model.canGoPrevious
                        icon.name: "media-skip-backward"
                        onClicked: model.container.Previous()
                    }

                    PlasmaComponents3.ToolButton {
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        icon.name: model.playbackStatus === Mpris.PlaybackStatus.Playing
                            ? "media-playback-pause" : "media-playback-start"
                        onClicked: model.container.PlayPause()
                    }

                    PlasmaComponents3.ToolButton {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        visible: model.canGoBack || model.canGoNext
                        enabled: model.canGoNext
                        icon.name: "media-skip-forward"
                        onClicked: model.container.Next()
                    }
                }
            }
        }
    }
}
