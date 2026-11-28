// An icon-only tool button whose text is the tooltip and the accessible name (#167).
import QtQuick
import org.kde.plasma.components as PlasmaComponents3

PlasmaComponents3.ToolButton {
    display: PlasmaComponents3.AbstractButton.IconOnly
    Accessible.name: text
    PlasmaComponents3.ToolTip.text: text
    PlasmaComponents3.ToolTip.visible: hovered
}
