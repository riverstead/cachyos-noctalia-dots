/*
    Noctalia-inspired Editorial Lock Screen for KDE Plasma 6.8
    Preserves 100% of KDE Plasma 6.8 PAM, Fingerprint, and SessionManagement logic.
*/

pragma ComponentBehavior: Bound

import QtQml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.private.accessibility
import org.kde.plasma.workspace.components as PW
import org.kde.plasma.workspace.keyboardlayout as Keyboards
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.kirigami as Kirigami
import org.kde.kscreenlocker as ScreenLocker
import org.kde.ki18n

import org.kde.plasma.private.sessions
import org.kde.breeze.components

Item {
    id: lockScreenUi

    readonly property bool softwareRendering: GraphicsInfo.api === GraphicsInfo.Software
    property bool expectingPrompt: false
    property bool showPrompt: false
    property string pendingPassword

    // Live date/time updated every second
    property date now: new Date()
    // Clock display font — installed options: "Cinzel", "Cormorant Garamond", "Bebas Neue", "Syne"
    property string clockFont: "Cinzel"

    function handleMessage(msg) {
        if (!msg) {
            return;
        }
        if (!root.notification) {
            root.notification += msg;
        } else if (root.notification.includes(msg)) {
            root.notificationRepeated();
        } else {
            root.notification += "\n" + msg;
        }
        lockScreenRoot.uiVisible = true;
    }

    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: lockScreenUi.now = new Date()
    }

    Connections {
        target: authenticator
        function onFailed(kind) {
            if (kind != 0) {
                return;
            }
            const msg = i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "Unlocking failed");
            lockScreenUi.handleMessage(msg);
            root.clearPassword();
            authenticator.startAuthenticating();
            notificationRemoveTimer.restart();
            rejectPasswordAnimation.start();
        }

        function onSucceeded() {
            authenticator.stopAuthenticating();

            if (!lockScreenUi.expectingPrompt) {
                Qt.quit();
            }
            if (authenticator.hadPrompt) {
                Qt.quit();
            } else {
                mainStack.replace(null, Qt.resolvedUrl("NoPasswordUnlock.qml"),
                    {
                        userListModel: users
                    },
                    StackView.Immediate,
                );
                mainStack.forceActiveFocus();
            }
        }

        function onInfoMessageChanged() {
            lockScreenUi.handleMessage(authenticator.infoMessage);
        }

        function onErrorMessageChanged() {
            lockScreenUi.handleMessage(authenticator.errorMessage);
        }

        function onPromptChanged() {
            lockScreenUi.handleMessage(authenticator.prompt);
        }

        function onPromptForSecretChanged() {
            mainBlock.showPassword = false;
            mainBlock.mainPasswordBox.forceActiveFocus();
            if (lockScreenUi.showPrompt) {
                lockScreenUi.handleMessage(authenticator.promptForSecret);
            }
        }
    }

    SessionManagement {
        id: sessionManagement
    }

    AccessibilityStatus {
        id: accessibilityStatus
    }

    KeyboardIndicator.KeyState {
        id: capsLockState
        key: Qt.Key_CapsLock
    }

    Connections {
        target: sessionManagement
        function onAboutToSuspend() {
            root.clearPassword();
        }
    }

    RejectPasswordAnimation {
        id: rejectPasswordAnimation
        target: unlockCardContainer
    }

    MouseArea {
        id: lockScreenRoot

        property bool uiVisible: false
        property bool seenPositionChange: false
        property bool blockUI: containsMouse && (mainStack.depth > 1 || mainBlock.mainPasswordBox.text.length > 0 || Keyboards.KWinVirtualKeyboard.visible)

        x: parent.x
        y: parent.y
        width: parent.width
        height: parent.height
        hoverEnabled: true
        cursorShape: uiVisible ? Qt.ArrowCursor : Qt.BlankCursor
        drag.filterChildren: true

        onPressed: uiVisible = true
        onPositionChanged: {
            uiVisible = seenPositionChange;
            seenPositionChange = true;
        }

        onUiVisibleChanged: {
            if (uiVisible) {
                Window.window.requestActivate();
            }

            if (blockUI) {
                fadeoutTimer.running = false;
            } else if (uiVisible) {
                fadeoutTimer.restart();
            }

            if (uiVisible) {
                authenticator.startAuthenticating();
            } else {
                authenticator.stopAuthenticating();
            }
        }

        Timer {
            interval: 1000
            running: !authenticator.unlocked && parent.uiVisible
            repeat: true
            onTriggered: authenticator.startAuthenticating()
        }

        onBlockUIChanged: {
            if (blockUI) {
                fadeoutTimer.running = false;
                uiVisible = true;
            } else {
                fadeoutTimer.restart();
            }
        }

        ScreenLocker.ActiveScreenMonitor {
            id: activeScreenMonitor
            lockscreenState: ScreenLocker.LockscreenState
            window: lockScreenRoot.Window.window
            onActiveChanged: {
                if (!active) {
                    lockScreenRoot.uiVisible = false;
                }
            }
        }

        Keys.onEscapePressed: {
            if (uiVisible) {
                uiVisible = false;
                if (Keyboards.KWinVirtualKeyboard.visible) {
                    Keyboards.KWinVirtualKeyboard.active = false;
                }
                root.clearPassword();
            }
        }

        Keys.onPressed: event => {
            uiVisible = true;
            event.accepted = false;
        }

        Timer {
            id: fadeoutTimer
            interval: 12000
            onTriggered: {
                if (!lockScreenRoot.blockUI) {
                    mainBlock.mainPasswordBox.showPassword = false;
                    lockScreenRoot.uiVisible = false;
                }
            }
        }

        Timer {
            id: notificationRemoveTimer
            interval: 3500
            onTriggered: root.notification = ""
        }

        PropertyAnimation {
            id: launchAnimation
            target: lockScreenRoot
            property: "opacity"
            from: 0
            to: 1
            duration: 320
            easing.type: Easing.OutCubic
        }

        Component.onCompleted: launchAnimation.start()

        // Gentle dark scrim — keeps wallpaper razor-sharp (no muddy blur!)
        Rectangle {
            id: scrim
            anchors.fill: parent
            color: "#000000"
            opacity: lockScreenRoot.uiVisible ? 0.36 : 0.12
            Behavior on opacity {
                NumberAnimation {
                    duration: 280
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Subtle top vignette so editorial clock stays legible on bright wallpapers too
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: parent.height * 0.38
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.42) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.0) }
            }
        }

        // ====================================================================
        // Editorial Clock (Upper Center, glides smoothly when unlock card opens)
        // ====================================================================
        Item {
            id: clockBlock
            visible: config.alwaysShowClock && (!config.hideClockWhenIdle || lockScreenRoot.uiVisible)
            anchors.horizontalCenter: parent.horizontalCenter
            y: lockScreenRoot.uiVisible ? Math.max(36, parent.height * 0.11) : Math.max(48, parent.height * 0.16)
            width: clockColumn.implicitWidth
            height: clockColumn.implicitHeight

            Behavior on y {
                NumberAnimation {
                    duration: 320
                    easing.type: Easing.OutCubic
                }
            }

            ColumnLayout {
                id: clockColumn
                anchors.centerIn: parent
                spacing: 2

                Text {
                    id: dateLabel
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDateTime(lockScreenUi.now, "dddd  ·  d MMMM").toUpperCase()
                    color: Qt.rgba(0.95, 0.96, 0.98, 0.86)
                    font.family: lockScreenUi.clockFont
                    font.pointSize: 12.5
                    font.weight: Font.Medium
                    font.letterSpacing: 4.0
                    renderType: Text.QtRendering
                }

                Text {
                    id: timeLabel
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDateTime(lockScreenUi.now, "HH:mm")
                    color: "#f5f7ff"
                    font.family: lockScreenUi.clockFont
                    font.pointSize: 82
                    font.weight: Font.Normal
                    font.letterSpacing: 3.0
                    renderType: Text.QtRendering
                }
            }
        }

        DropShadow {
            anchors.fill: clockBlock
            source: clockBlock
            visible: !lockScreenUi.softwareRendering && clockBlock.visible
            radius: 16
            samples: 25
            verticalOffset: 3
            spread: 0.15
            color: Qt.rgba(0, 0, 0, 0.65)
        }

        ListModel {
            id: users
            Component.onCompleted: {
                users.append({
                    name: kscreenlocker_userName,
                    realName: kscreenlocker_userName,
                    icon: kscreenlocker_userImage !== ""
                          ? "file://" + kscreenlocker_userImage.split("/").map(encodeURIComponent).join("/")
                          : "",
                });
            }
        }

        Connections {
            target: authenticator
            function onPamTimeoutChanged(): void {
                if (!authenticator.pamTimeout && lockScreenUi.pendingPassword.length > 0) {
                    authenticator.respond(lockScreenUi.pendingPassword);
                    lockScreenUi.pendingPassword = "";
                    mainBlock.enabled = true;
                }
            }
        }

        // ====================================================================
        // Frosted Noctalia-Style Unlock Glass Card (Center)
        // ====================================================================
        Item {
            id: unlockCardContainer
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(clockBlock.y + clockBlock.height + 32, parent.height * 0.37)
            width: Math.min(368, parent.width - 48)
            height: mainCardColumn.implicitHeight
            opacity: lockScreenRoot.uiVisible ? 1.0 : 0.0
            scale: lockScreenRoot.uiVisible ? 1.0 : 0.96
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                id: mainCardColumn
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 12

                // Main frosted glass unlock card
                Rectangle {
                    id: glassCard
                    Layout.fillWidth: true
                    implicitHeight: mainStack.implicitHeight + 40
                    radius: 20
                    color: Qt.rgba(14 / 255, 14 / 255, 16 / 255, 0.84)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.14)

                    StackView {
                        id: mainStack
                        anchors.fill: parent
                        anchors.margins: 20
                        implicitHeight: currentItem ? currentItem.implicitHeight : 140
                        focus: true

                        initialItem: MainBlock {
                            id: mainBlock
                            lockScreenUiVisible: lockScreenRoot.uiVisible
                            userNameText: kscreenlocker_userName
                            userIconSource: kscreenlocker_userImage !== ""
                                ? "file://" + kscreenlocker_userImage.split("/").map(encodeURIComponent).join("/")
                                : ""

                            StackView.onStatusChanged: {
                                if (StackView.status === StackView.Activating) {
                                    mainPasswordBox.clear();
                                    mainPasswordBox.focus = true;
                                    root.notification = "";
                                }
                            }

                            notificationMessage: {
                                const parts = [];
                                if (capsLockState.locked) {
                                    parts.push(i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "Caps Lock is on"));
                                }
                                if (accessibilityStatus.slowKeysEnabled) {
                                    parts.push(i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "Slow Keys are enabled"));
                                }
                                if (root.notification) {
                                    parts.push(root.notification);
                                }
                                return parts.join(" · ");
                            }

                            onPasswordResult: password => {
                                if (authenticator.pamTimeout) {
                                    lockScreenUi.pendingPassword = password;
                                    mainBlock.enabled = false;
                                } else {
                                    authenticator.respond(password);
                                }
                            }

                            // Keep KDE's AuthenticatorModel wired up cleanly for PAM + Fingerprint
                            Repeater {
                                id: authenticationTypeRepeater
                                model: ScreenLocker.AuthenticatorModel
                                delegate: Item {
                                    required property int type
                                    required property bool passwordField
                                    required property bool expectingPrompt
                                    required property bool showPrompt
                                    required property bool functional

                                    visible: false
                                    width: 0
                                    height: 0

                                    function activateAuth() {
                                        authenticator.authenticator = type;
                                        mainBlock.passwordInputVisible = passwordField;
                                        lockScreenUi.expectingPrompt = expectingPrompt;
                                        lockScreenUi.showPrompt = showPrompt;
                                    }

                                    Component.onCompleted: {
                                        if (authenticator.authenticator === type && functional) {
                                            activateAuth();
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ====================================================================
        // Floating Noctalia-Style Media Pill (visible when media is active!)
        // ====================================================================
        Loader {
            id: mediaPillLoader
            active: config.showMediaControls
            source: "MediaControls.qml"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: footerBar.top
            anchors.bottomMargin: 18
            width: Math.min(368, parent.width - 48)
            height: item ? item.implicitHeight : 0
        }

        // Subtle idle unlock hint when UI is hidden
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: mediaPillLoader.visible && mediaPillLoader.height > 0 ? mediaPillLoader.top : footerBar.top
            anchors.bottomMargin: 16
            visible: !lockScreenRoot.uiVisible
            opacity: lockScreenRoot.uiVisible ? 0.0 : 0.78
            radius: 999
            color: Qt.rgba(14 / 255, 14 / 255, 16 / 255, 0.72)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.10)
            implicitWidth: hintRow.implicitWidth + 28
            implicitHeight: 32

            Behavior on opacity {
                NumberAnimation { duration: 220 }
            }

            RowLayout {
                id: hintRow
                anchors.centerIn: parent
                spacing: 8

                Kirigami.Icon {
                    source: (authenticator.authenticatorTypes & ScreenLocker.Authenticator.Fingerprint)
                        ? "fingerprint" : "lock"
                    implicitWidth: 14
                    implicitHeight: 14
                    color: "#e2e6f0"
                }

                Text {
                    text: (authenticator.authenticatorTypes & ScreenLocker.Authenticator.Fingerprint)
                        ? "Press any key or move mouse to unlock"
                        : "Press any key to unlock"
                    color: Qt.rgba(0.92, 0.94, 0.98, 0.86)
                    font.family: "Inter"
                    font.pointSize: 9.5
                    font.weight: Font.Medium
                }
            }
        }

        Loader {
            z: 2
            active: root.viewVisible
            source: "LockOsd.qml"
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: footerBar.top
                bottomMargin: 64
            }
        }

        // ====================================================================
        // Clean Frosted Pill Footer (Sleep / Switch User / Battery)
        // ====================================================================
        RowLayout {
            id: footerBar
            anchors {
                bottom: parent.bottom
                left: parent.left
                right: parent.right
                leftMargin: 20
                rightMargin: 20
                bottomMargin: 16
            }
            spacing: 10

            // Left frosted action pill (only visible when active)
            Rectangle {
                radius: 999
                color: Qt.rgba(14 / 255, 14 / 255, 16 / 255, 0.78)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.12)
                implicitWidth: leftActionsRow.implicitWidth + 16
                implicitHeight: 36
                opacity: lockScreenRoot.uiVisible ? 1.0 : 0.0
                visible: opacity > 0.01

                Behavior on opacity {
                    NumberAnimation { duration: 220 }
                }

                RowLayout {
                    id: leftActionsRow
                    anchors.centerIn: parent
                    spacing: 4

                    PlasmaComponents3.ToolButton {
                        visible: sessionManagement.canSuspend
                        icon.name: "system-suspend"
                        text: "Sleep"
                        display: AbstractButton.TextBesideIcon
                        font.pointSize: 9.5
                        onClicked: sessionManagement.suspend()
                    }

                    PlasmaComponents3.ToolButton {
                        visible: sessionManagement.canSwitchUser
                        icon.name: "system-switch-user"
                        text: "Switch"
                        display: AbstractButton.TextBesideIcon
                        font.pointSize: 9.5
                        onClicked: sessionManagement.switchUser()
                    }

                    PlasmaComponents3.ToolButton {
                        visible: Keyboards.KWinVirtualKeyboard.available
                        icon.name: Keyboards.KWinVirtualKeyboard.visible ? "input-keyboard-virtual-on" : "input-keyboard-virtual-off"
                        display: AbstractButton.IconOnly
                        PlasmaComponents3.ToolTip.text: "Virtual Keyboard"
                        PlasmaComponents3.ToolTip.visible: hovered
                        onClicked: {
                            if (Keyboards.KWinVirtualKeyboard.visible) {
                                Keyboards.KWinVirtualKeyboard.active = false;
                            } else {
                                mainBlock.mainPasswordBox.forceActiveFocus();
                                Keyboards.KWinVirtualKeyboard.forceActivate();
                            }
                        }
                    }

                    PlasmaComponents3.ToolButton {
                        id: keyboardButton
                        icon.name: "input-keyboard"
                        text: keyboardLayoutSwitcher.layoutNames.shortName
                        display: AbstractButton.TextBesideIcon
                        visible: keyboardLayoutSwitcher.hasMultipleKeyboardLayouts
                        onClicked: keyboardLayoutSwitcher.keyboardLayout.switchToNextLayout()

                        PW.KeyboardLayoutSwitcher {
                            id: keyboardLayoutSwitcher
                            anchors.fill: parent
                            acceptedButtons: Qt.NoButton
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // Right frosted battery pill (matches Noctalia top bar!)
            Rectangle {
                radius: 999
                color: Qt.rgba(14 / 255, 14 / 255, 16 / 255, 0.78)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.12)
                implicitWidth: batteryWrap.implicitWidth + 20
                implicitHeight: 36

                RowLayout {
                    id: batteryWrap
                    anchors.centerIn: parent
                    Battery {}
                }
            }
        }
    }
}
