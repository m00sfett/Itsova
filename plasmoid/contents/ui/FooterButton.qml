// A footer button with a short label and a slightly larger icon; the full action is the tooltip (#167).
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

PlasmaComponents3.ToolButton {
    property string toolTip: text
    icon.width: Kirigami.Units.iconSizes.smallMedium
    icon.height: Kirigami.Units.iconSizes.smallMedium
    Accessible.name: toolTip
    PlasmaComponents3.ToolTip.text: toolTip
    PlasmaComponents3.ToolTip.visible: hovered
}
