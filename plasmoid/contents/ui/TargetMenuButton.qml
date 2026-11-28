// One of the three equal target buttons (Groups, Areas, Screens); opens its target menu (#167).
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras

PlasmaComponents3.Button {
    id: button

    property PlasmaExtras.Menu menu
    property int count: 0

    Layout.fillWidth: true
    Layout.preferredWidth: 1 // with uniformCellSizes the three share the width equally
    icon.width: Kirigami.Units.iconSizes.smallMedium
    icon.height: Kirigami.Units.iconSizes.smallMedium
    Accessible.name: i18ncp("@action:button target menu and its size", "%2, 1 entry", "%2, %1 entries", count, text)
    PlasmaComponents3.ToolTip.text: Accessible.name
    PlasmaComponents3.ToolTip.visible: hovered
    Accessible.role: Accessible.ButtonMenu

    onClicked: {
        menu.visualParent = button;
        menu.placement = PlasmaExtras.Menu.BottomPosedLeftAlignedPopup;
        menu.openRelative();
    }
}
