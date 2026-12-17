/*
    Noctalia-inspired Unlock Card Block for KDE Plasma 6.8 Lock Screen
    Supports Password + Native ELAN Fingerprint Authentication cleanly.
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.kscreenlocker as ScreenLocker
import org.kde.breeze.components

ColumnLayout {
    id: sessionManager

    property bool passwordInputVisible: true
    readonly property alias mainPasswordBox: passwordBox
    property bool lockScreenUiVisible: false
    property alias showPassword: passwordBox.showPassword
    property string userNameText: ""
    property string userIconSource: ""
    property string notificationMessage: ""

    signal passwordResult(string password)

    spacing: 14

    function startLogin() {
        const password = passwordBox.text;
        loginButton.forceActiveFocus();
        passwordBox.showPassword = false;
        passwordResult(password);
    }

    // --- User Identity Header ----------------------------------------------
    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 12

        Rectangle {
            width: 38
            height: 38
            radius: 19
            color: Qt.rgba(1, 1, 1, 0.10)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.22)
            clip: true

            Image {
                anchors.fill: parent
                source: sessionManager.userIconSource
                fillMode: Image.PreserveAspectCrop
                visible: status === Image.Ready
            }

            Kirigami.Icon {
                anchors.centerIn: parent
                width: 20
                height: 20
                source: "user-identity"
                color: "#f5f7ff"
                visible: sessionManager.userIconSource === ""
            }
        }

        Text {
            text: sessionManager.userNameText
            color: "#f5f7ff"
            font.family: "Inter"
            font.pointSize: 13
            font.weight: Font.DemiBold
        }
    }

    // --- Sleek Rounded Password Pill + Unlock Button -----------------------
    RowLayout {
        id: passwordLayout
        visible: sessionManager.passwordInputVisible
        Layout.fillWidth: true
        spacing: 8

        PlasmaExtras.PasswordField {
            id: passwordBox
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            font.family: "Inter"
            font.pointSize: 10.5
            text: PasswordSync.password
            placeholderText: "Password"
            focus: true
            cursorVisible: visible

            onAccepted: {
                if (sessionManager.lockScreenUiVisible) {
                    sessionManager.startLogin();
                }
            }

            Connections {
                target: root
                function onClearPassword() {
                    passwordBox.forceActiveFocus();
                    passwordBox.text = "";
                    passwordBox.text = Qt.binding(() => PasswordSync.password);
                }
            }
        }

        Binding {
            target: PasswordSync
            property: "password"
            value: passwordBox.text
        }

        Rectangle {
            id: loginButton
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            radius: 12
            color: loginMouse.containsMouse ? "#ffffff" : Qt.rgba(1, 1, 1, 0.90)
            focus: false

            Kirigami.Icon {
                anchors.centerIn: parent
                width: 18
                height: 18
                source: "go-next"
                color: "#111114"
            }

            MouseArea {
                id: loginMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: sessionManager.startLogin()
            }

            Keys.onEnterPressed: sessionManager.startLogin()
            Keys.onReturnPressed: sessionManager.startLogin()
        }
    }

    // --- Status / Error / Caps Lock Notification ---------------------------
    Text {
        visible: sessionManager.notificationMessage.length > 0
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: sessionManager.notificationMessage
        color: "#f38ba8"
        font.family: "Inter"
        font.pointSize: 9.5
        font.weight: Font.Medium
    }

    // --- Native Fingerprint / Smartcard Pill -------------------------------
    component FailablePill : Rectangle {
        id: _failablePill
        required property int kind
        required property string label
        required property string iconName

        visible: authenticator.authenticatorTypes & kind
        Layout.alignment: Qt.AlignHCenter
        radius: 999
        color: Qt.rgba(1, 1, 1, 0.07)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.12)
        implicitWidth: _pillRow.implicitWidth + 22
        implicitHeight: 30

        property string currentText: label
        property bool hasError: false

        RowLayout {
            id: _pillRow
            anchors.centerIn: parent
            spacing: 7

            Kirigami.Icon {
                source: _failablePill.iconName
                implicitWidth: 14
                implicitHeight: 14
                color: _failablePill.hasError ? "#f38ba8" : "#e2e6f0"
            }

            Text {
                text: _failablePill.currentText
                color: _failablePill.hasError ? "#f38ba8" : Qt.rgba(0.90, 0.92, 0.96, 0.85)
                font.family: "Inter"
                font.pointSize: 9
                font.weight: Font.Medium
            }
        }

        RejectPasswordAnimation {
            id: _rejectAnimation
            target: _failablePill
            onFinished: _timer.restart()
        }

        Connections {
            target: authenticator
            function onNoninteractiveError(kind, authenticator) {
                if (kind & _failablePill.kind) {
                    _failablePill.hasError = true;
                    _failablePill.currentText = authenticator.errorMessage;
                    _rejectAnimation.start();
                }
            }
        }

        Timer {
            id: _timer
            interval: Kirigami.Units.humanMoment
            onTriggered: {
                _failablePill.hasError = false;
                _failablePill.currentText = _failablePill.label;
            }
        }
    }

    FailablePill {
        kind: ScreenLocker.Authenticator.Fingerprint
        iconName: "fingerprint"
        label: "Touch fingerprint sensor to unlock"
    }

    FailablePill {
        kind: ScreenLocker.Authenticator.Smartcard
        iconName: "auth-sim"
        label: "Scan smartcard to unlock"
    }
}
