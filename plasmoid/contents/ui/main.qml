/*
    The itsova tray widget: lists areas, groups and monitors with their shortcuts and lets the
    user capture, edit, rename and delete them. All work happens in the itsova service; this
    widget talks to it over the session bus (io.github.m00sfett.itsova, /Control).
*/
import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid
import org.kde.plasma.workspace.dbus as DBus

PlasmoidItem {
    id: root

    readonly property string service: "io.github.m00sfett.itsova"
    readonly property string iface: "io.github.m00sfett.itsova.Control"
    readonly property bool running: serviceWatcher.registered
    property bool hasLastCapture: false
    property bool flashing: false
    property int delaySeconds: 0
    property bool keepDelayActive: false
    property bool countdownActive: false
    property int activeIntervalCount: 0
    property string lastError: ""
    property var historyEntries: []
    // Screen recording (#30): idle, starting, recording, paused or finishing.
    property string recordingState: "idle"
    property real recordingElapsedMs: 0
    property string recordingTarget: ""
    property bool recordingCanPause: true
    property string recordingStopHint: ""
    readonly property bool recording: recordingState !== "idle"

    // The popup must be gone before a capture or the frozen selection picture is taken.
    readonly property int closeDelay: 300

    Plasmoid.icon: recordingState === "paused" ? "io.github.m00sfett.itsova-tray-recording-paused"
                 : recording ? "io.github.m00sfett.itsova-tray-recording"
                 : flashing ? "io.github.m00sfett.itsova-tray-flash"
                 : activeIntervalCount > 0 ? "io.github.m00sfett.itsova-tray-interval"
                                           : "io.github.m00sfett.itsova-tray"
    Plasmoid.status: running ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
    toolTipMainText: "Itsova"
    toolTipSubText: !running ? i18n("Itsova is not running")
                  : recording ? recordingStatusText()
                                + ((recordingState === "recording" || recordingState === "paused") && recordingStopHint
                                   ? "\n" + recordingStopHint : "")
                  : activeIntervalCount > 0
                    ? i18np("1 interval capture active", "%1 interval captures active", activeIntervalCount)
                    : i18n("Capture fixed areas and monitors")

    ListModel {
        id: targetModel
    }

    function call(member, args, onReply) {
        DBus.SessionBus.asyncCall({
            service: root.service,
            path: "/Control",
            iface: root.iface,
            member: member,
            arguments: args || []
        }, function (reply) {
            if (onReply) {
                // Replies arrive as a pending-reply object whose value may itself wrap the D-Bus
                // value (for example a string as {value: "..."}).
                let value = reply ? reply.value : undefined;
                while (value !== null && typeof value === "object" && "value" in value) {
                    value = value.value;
                }
                onReply(value);
            }
        }, function (error) {
            console.warn("itsova:", member, error && error.message ? error.message : error);
        });
    }

    function refresh() {
        call("Targets", [], function (json) {
            let list = [];
            try {
                list = JSON.parse(json);
            } catch (e) {
                console.warn("itsova: invalid target list", e);
            }
            targetModel.clear();
            for (const target of list) {
                target.section = target.kind === "group" ? i18n("Groups")
                               : target.kind === "area" ? i18n("Areas")
                               : i18n("Monitors");
                targetModel.append(target);
            }
        });
        call("HasLastCapture", [], function (value) {
            root.hasLastCapture = value === true;
        });
        call("DelaySeconds", [], function (value) {
            root.delaySeconds = typeof value === "number" ? value : 0;
        });
        call("KeepDelayActive", [], function (value) {
            root.keepDelayActive = value === true;
        });
        call("CountdownActive", [], function (value) {
            root.countdownActive = value === true;
        });
        refreshHistory();
        refreshRecording();
        call("Intervals", [], function (json) {
            let list = [];
            try {
                list = JSON.parse(json);
            } catch (e) {
                list = [];
            }
            root.activeIntervalCount = Array.isArray(list) ? list.length : 0;
        });
    }

    function formatElapsed(ms) {
        const total = Math.max(0, Math.floor(ms / 1000));
        const hours = Math.floor(total / 3600);
        const minutes = Math.floor(total / 60) % 60;
        const seconds = String(total % 60).padStart(2, "0");
        return hours > 0 ? hours + ":" + String(minutes).padStart(2, "0") + ":" + seconds
                         : minutes + ":" + seconds;
    }

    function recordingStatusText() {
        switch (recordingState) {
        case "starting":
            return i18n("Starting the recording of %1…", recordingTarget);
        case "paused":
            return i18n("Recording of %1 paused at %2", recordingTarget, formatElapsed(recordingElapsedMs));
        case "finishing":
            return i18n("Saving the recording of %1…", recordingTarget);
        default:
            return i18n("Recording %1: %2", recordingTarget, formatElapsed(recordingElapsedMs));
        }
    }

    function refreshRecording() {
        call("RecordingState", [], function (json) {
            let state = {};
            try {
                state = JSON.parse(json);
            } catch (e) {
                state = {};
            }
            root.recordingState = state.state || "idle";
            root.recordingElapsedMs = state.elapsedMs || 0;
            root.recordingTarget = state.targetName || "";
            root.recordingCanPause = state.canPause !== false;
            root.recordingStopHint = state.stopHint || "";
        });
    }

    function refreshHistory() {
        call("History", [], function (json) {
            let list = [];
            try {
                list = JSON.parse(json);
            } catch (e) {
                console.warn("itsova: invalid history", e);
            }
            root.historyEntries = Array.isArray(list) ? list : [];
        });
    }

    function historyAction(action, entryId, path) {
        if (action !== "copy" && action !== "trash") {
            root.expanded = false;
        }
        call("HistoryAction", [action, entryId, path], function (error) {
            if (error) {
                console.warn("itsova:", error);
            }
        });
    }

    function afterClose(callback) {
        root.expanded = false;
        closeTimer.callback = callback;
        closeTimer.restart();
    }

    Timer {
        id: closeTimer
        property var callback
        interval: root.closeDelay
        onTriggered: if (callback) callback()
    }

    Timer {
        id: flashTimer
        interval: 220
        onTriggered: root.flashing = false
    }

    DBus.DBusServiceWatcher {
        id: serviceWatcher
        busType: DBus.BusType.Session
        watchedService: root.service
        onRegisteredChanged: {
            if (registered) {
                root.call("RegisterWidget");
                root.refresh();
            } else {
                targetModel.clear();
                root.historyEntries = [];
            }
        }
    }

    // The service announces changes and finished captures as D-Bus signals; the watcher calls the
    // matching dbus<Signal> function.
    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: root.service
        path: "/Control"
        iface: root.iface
        enabled: root.running

        function dbusChanged() {
            root.refresh();
        }

        function dbusIntervalsChanged() {
            root.refresh();
        }

        function dbusHistoryChanged() {
            root.refreshHistory();
        }

        function dbusRecordingChanged() {
            root.refreshRecording();
        }

        // The Print overlay closed (#167): show the new capture.
        function dbusShowWidget() {
            root.expanded = true;
        }

        function dbusCaptured(success) {
            if (success) {
                root.flashing = true;
                flashTimer.restart();
                root.hasLastCapture = true;
            }
        }
    }

    Component.onCompleted: if (running) {
        call("RegisterWidget");
        refresh();
    }

    onExpandedChanged: if (root.expanded && root.running) root.refresh()

    // While recording, a click on the icon stops it (Q6) instead of opening the popup.
    compactRepresentation: MouseArea {
        property bool wasExpanded: false
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        Accessible.name: root.recording ? i18n("Stop recording") : "Itsova"
        Accessible.role: Accessible.Button
        onPressed: wasExpanded = root.expanded
        onClicked: {
            if (root.recording && root.recordingState !== "finishing") {
                root.call("StopRecording");
            } else {
                root.expanded = !wasExpanded;
            }
        }

        Kirigami.Icon {
            anchors.fill: parent
            source: Plasmoid.icon
            active: parent.containsMouse
        }
    }

    // Targets of one kind for the three target menus (#167).
    function targetsOf(kinds) {
        let list = [];
        for (let i = 0; i < targetModel.count; ++i) {
            const target = targetModel.get(i);
            if (kinds.indexOf(target.kind) >= 0) {
                list.push({targetId: target.targetId, kind: target.kind, name: target.name,
                           shortcut: target.shortcut, available: target.available,
                           intervalActive: target.intervalActive === true});
            }
        }
        return list;
    }
    property var groupTargets: []
    property var areaTargets: []
    property var screenTargets: []
    function rebuildTargetLists() {
        groupTargets = targetsOf(["group"]);
        areaTargets = targetsOf(["area"]);
        screenTargets = targetsOf(["monitor", "all"]);
    }
    Connections {
        target: targetModel
        function onCountChanged() { root.rebuildTargetLists(); }
        function onDataChanged() { root.rebuildTargetLists(); }
    }

    fullRepresentation: PlasmaExtras.Representation {
        id: dialog

        // Large by default for a good overview of the recent captures; the popup can be resized
        // down to one row of tiles (#167).
        Layout.minimumWidth: Kirigami.Units.gridUnit * 20
        Layout.preferredWidth: Kirigami.Units.gridUnit * 30
        Layout.minimumHeight: Kirigami.Units.gridUnit * 17
        Layout.preferredHeight: Kirigami.Units.gridUnit * 34
        collapseMarginsHint: true

        header: PlasmaExtras.PlasmoidHeading {
            visible: root.running
            RowLayout {
                anchors.fill: parent
                spacing: Kirigami.Units.smallSpacing

                // Delay, record, color picker and new area as a small toolbar (#167). The system
                // tray draws its own title, so the name only shows in a standalone popup.
                PlasmaComponents3.ToolButton {
                    id: delayButton
                    icon.name: root.countdownActive ? "dialog-cancel" : "chronometer"
                    // The chosen delay stays visible next to the icon; without one the icon is enough.
                    display: root.countdownActive || root.delaySeconds > 0 ? PlasmaComponents3.AbstractButton.TextBesideIcon
                                                                           : PlasmaComponents3.AbstractButton.IconOnly
                    text: root.countdownActive ? i18n("Cancel")
                        : root.delaySeconds > 0 ? i18n("%1 s", root.delaySeconds)
                        : i18n("Delay")
                    Accessible.name: root.countdownActive ? i18n("Cancel the countdown") : i18n("Capture delay")
                    PlasmaComponents3.ToolTip.text: root.countdownActive ? i18n("Cancel the countdown") : i18n("Capture delay")
                    PlasmaComponents3.ToolTip.visible: hovered
                    checkable: !root.countdownActive
                    checked: !root.countdownActive && root.delaySeconds > 0
                    onClicked: {
                        if (root.countdownActive) {
                            root.call("CancelCountdown");
                        } else if (delayMenu.visible) {
                            delayMenu.close();
                        } else {
                            delayMenu.popup(0, delayButton.height);
                        }
                    }

                    PlasmaComponents3.Menu {
                        id: delayMenu
                        PlasmaComponents3.MenuItem {
                            text: i18n("No delay")
                            checkable: true
                            checked: root.delaySeconds === 0
                            onTriggered: root.call("SetDelay", [0, false])
                        }
                        PlasmaComponents3.MenuSeparator {}
                        PlasmaComponents3.MenuItem {
                            text: i18n("3 seconds")
                            checkable: true
                            checked: root.delaySeconds === 3
                            onTriggered: root.call("SetDelay", [3, root.keepDelayActive])
                        }
                        PlasmaComponents3.MenuItem {
                            text: i18n("5 seconds")
                            checkable: true
                            checked: root.delaySeconds === 5
                            onTriggered: root.call("SetDelay", [5, root.keepDelayActive])
                        }
                        PlasmaComponents3.MenuItem {
                            text: i18n("10 seconds")
                            checkable: true
                            checked: root.delaySeconds === 10
                            onTriggered: root.call("SetDelay", [10, root.keepDelayActive])
                        }
                        PlasmaComponents3.MenuSeparator {}
                        PlasmaComponents3.MenuItem {
                            text: i18n("Keep delay active")
                            checkable: true
                            checked: root.keepDelayActive
                            onTriggered: root.call("SetDelay", [checked ? (root.delaySeconds > 0 ? root.delaySeconds : 3) : 0, checked])
                        }
                    }
                }
                ToolIcon {
                    icon.name: "media-record"
                    text: i18n("Record…")
                    enabled: !root.recording
                    onClicked: root.afterClose(() => root.call("OpenRecordOverlay"))
                }
                ToolIcon {
                    icon.name: "color-picker"
                    text: i18n("Pick Color")
                    onClicked: root.afterClose(() => root.call("PickColor"))
                }
                ToolIcon {
                    icon.name: "list-add"
                    text: i18n("Add Area")
                    onClicked: root.afterClose(() => root.call("AddArea"))
                }
                PlasmaExtras.Heading {
                    Layout.fillWidth: true
                    Layout.leftMargin: Kirigami.Units.smallSpacing
                    level: 3
                    text: "Itsova"
                    elide: Text.ElideRight
                    opacity: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentDrawsPlasmoidHeading) ? 0 : 1
                }
                PlasmaComponents3.ToolButton {
                    // Stops what runs in the background: the recording first, else all intervals.
                    visible: root.recording || root.activeIntervalCount > 0
                    enabled: root.recordingState !== "finishing"
                    icon.name: "media-playback-stop"
                    display: PlasmaComponents3.AbstractButton.IconOnly
                    text: root.recording ? i18n("Stop Recording") : i18n("Stop All Intervals")
                    Accessible.name: text
                    PlasmaComponents3.ToolTip.text: text
                    PlasmaComponents3.ToolTip.visible: hovered
                    onClicked: root.call(root.recording ? "StopRecording" : "StopAllIntervals")
                }
                PlasmaComponents3.ToolButton {
                    icon.name: "configure"
                    display: PlasmaComponents3.AbstractButton.IconOnly
                    text: i18n("Configure Itsova…")
                    Accessible.name: text
                    PlasmaComponents3.ToolTip.text: text
                    PlasmaComponents3.ToolTip.visible: hovered
                    onClicked: {
                        root.expanded = false;
                        root.call("Configure", [""]);
                    }
                }
            }
        }

        footer: PlasmaExtras.PlasmoidHeading {
            visible: root.running
            position: PlasmaComponents3.ToolBar.Footer
            RowLayout {
                anchors.fill: parent
                spacing: Kirigami.Units.smallSpacing
                FooterButton {
                    icon.name: "document-open"
                    text: i18nc("@action:button short for Open Last Capture", "Open")
                    toolTip: i18n("Open Last Capture")
                    enabled: root.hasLastCapture
                    onClicked: {
                        root.expanded = false;
                        root.call("OpenLastCapture");
                    }
                }
                FooterButton {
                    icon.name: "document-edit"
                    text: i18nc("@action:button short for Edit Last Capture", "Edit")
                    toolTip: i18n("Edit Last Capture")
                    enabled: root.hasLastCapture
                    onClicked: {
                        root.expanded = false;
                        root.call("EditLastCapture");
                    }
                }
                FooterButton {
                    icon.name: "folder-pictures"
                    text: i18nc("@action:button short for Open Capture Folder", "Folder")
                    toolTip: i18n("Open Capture Folder")
                    onClicked: {
                        root.expanded = false;
                        root.call("OpenCaptureFolder");
                    }
                }
                Item {
                    Layout.fillWidth: true
                }
                PlasmaComponents3.ToolButton {
                    visible: root.historyEntries.length > 0
                    icon.name: "edit-clear-history"
                    display: PlasmaComponents3.AbstractButton.IconOnly
                    text: i18n("Clear History")
                    Accessible.name: text
                    PlasmaComponents3.ToolTip.text: i18n("Clear the recent captures (image files are kept)")
                    PlasmaComponents3.ToolTip.visible: hovered
                    onClicked: root.call("ClearHistory")
                }
            }
        }

        PlasmaExtras.PlaceholderMessage {
            anchors.centerIn: parent
            width: parent.width - Kirigami.Units.gridUnit * 4
            visible: !root.running
            iconName: "io.github.m00sfett.itsova"
            text: i18n("Itsova is not running")
            explanation: i18n("Shortcuts and captures need the Itsova service.")
            helpfulAction: Kirigami.Action {
                icon.name: "media-playback-start"
                text: i18n("Start Itsova")
                // Any call starts the service through D-Bus activation.
                onTriggered: root.call("HasLastCapture")
            }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: Kirigami.Units.smallSpacing
            visible: root.running

            // Groups, areas and screens: three equal buttons, each opening its target menu.
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.smallSpacing
                Layout.rightMargin: Kirigami.Units.smallSpacing
                spacing: Kirigami.Units.smallSpacing
                uniformCellSizes: true

                TargetMenuButton {
                    icon.name: "object-group"
                    text: i18nc("@action:button", "Groups")
                    count: root.groupTargets.length
                    menu: groupMenu
                }
                TargetMenuButton {
                    icon.name: "select-rectangular"
                    text: i18nc("@action:button", "Areas")
                    count: root.areaTargets.length
                    menu: areaMenu
                }
                TargetMenuButton {
                    icon.name: "monitor"
                    text: i18nc("@action:button", "Screens")
                    count: root.screenTargets.length
                    menu: screenMenu
                }
            }

            TargetMenu {
                id: groupMenu
                targets: root.groupTargets
                onCaptureRequested: id => root.afterClose(() => root.call("Trigger", [id]))
                onConfigureRequested: { root.expanded = false; root.call("Configure", [""]); }
            }
            TargetMenu {
                id: areaMenu
                targets: root.areaTargets
                offerAddArea: true
                onCaptureRequested: id => root.afterClose(() => root.call("Trigger", [id]))
                onAddAreaRequested: root.afterClose(() => root.call("AddArea"))
                onConfigureRequested: { root.expanded = false; root.call("Configure", [""]); }
            }
            TargetMenu {
                id: screenMenu
                targets: root.screenTargets
                onCaptureRequested: id => root.afterClose(() => root.call("Trigger", [id]))
                onConfigureRequested: { root.expanded = false; root.call("Configure", [""]); }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.smallSpacing
                Layout.rightMargin: Kirigami.Units.smallSpacing
                visible: root.recording
                spacing: Kirigami.Units.smallSpacing

                Kirigami.Icon {
                    Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                    Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                    source: root.recordingState === "paused" ? "media-playback-pause" : "media-record"
                }
                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    text: root.recordingStatusText()
                    elide: Text.ElideMiddle
                    font.features: { "tnum": 1 }
                }
                PlasmaComponents3.ToolButton {
                    visible: root.recordingCanPause && (root.recordingState === "recording" || root.recordingState === "paused")
                    icon.name: root.recordingState === "paused" ? "media-record" : "media-playback-pause"
                    text: root.recordingState === "paused" ? i18n("Resume") : i18n("Pause")
                    onClicked: root.call("PauseRecording", [root.recordingState !== "paused"])
                }
            }

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                visible: root.activeIntervalCount > 0 && !root.recording
                text: i18np("1 interval capture active", "%1 interval captures active", root.activeIntervalCount)
                font: Kirigami.Theme.smallFont
                elide: Text.ElideRight
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }

            RecentSection {
                Layout.fillWidth: true
                Layout.fillHeight: true
                entries: root.historyEntries
                onAction: (action, entryId, path) => root.historyAction(action, entryId, path)
            }
        }
    }
}
