/*
    One target menu of the widget (#167): the groups, areas or screens as a native menu, which
    scrolls and may use the whole screen when the list is long. A click captures the target; an
    active interval shows as a check mark. The last entries add an area or open the settings.
*/
import QtQuick
import QtQml

import org.kde.plasma.extras as PlasmaExtras

PlasmaExtras.Menu {
    id: menu

    property var targets: [] // entries of the service's Targets list
    property bool offerAddArea: false

    signal captureRequested(string targetId)
    signal addAreaRequested()
    signal configureRequested()

    function entryText(target) {
        const name = target.available ? target.name : i18nc("@item:inmenu unavailable target", "%1 (not connected)", target.name);
        return target.shortcut ? i18nc("@item:inmenu target and its shortcut", "%1\t%2", name, target.shortcut) : name;
    }

    property Instantiator _entries: Instantiator {
        model: menu.targets
        delegate: PlasmaExtras.MenuItem {
            required property var modelData
            text: menu.entryText(modelData)
            icon: modelData.kind === "group" ? "object-group"
                : modelData.kind === "area" ? "select-rectangular"
                : modelData.kind === "all" ? "view-fullscreen" : "monitor"
            enabled: modelData.available
            checkable: modelData.intervalActive === true
            checked: modelData.intervalActive === true
            onClicked: menu.captureRequested(modelData.targetId)
        }
        onObjectAdded: (index, object) => menu.addMenuItem(object, menu.footerStart)
        onObjectRemoved: (index, object) => menu.removeMenuItem(object)
    }

    // Kept after the targets: the Instantiator inserts in front of footerStart.
    property PlasmaExtras.MenuItem footerStart: PlasmaExtras.MenuItem {
        separator: true
        visible: menu.targets.length > 0
    }
    property PlasmaExtras.MenuItem placeholder: PlasmaExtras.MenuItem {
        text: i18n("Nothing here yet")
        enabled: false
        visible: menu.targets.length === 0
    }
    property PlasmaExtras.MenuItem addArea: PlasmaExtras.MenuItem {
        text: i18n("Add Area…")
        icon: "list-add"
        visible: menu.offerAddArea
        onClicked: menu.addAreaRequested()
    }
    property PlasmaExtras.MenuItem configure: PlasmaExtras.MenuItem {
        text: i18n("Manage in Settings…")
        icon: "configure"
        onClicked: menu.configureRequested()
    }

    Component.onCompleted: {
        menu.addMenuItem(footerStart, null);
        menu.addMenuItem(placeholder, null);
        menu.addMenuItem(addArea, null);
        menu.addMenuItem(configure, null);
    }
}
