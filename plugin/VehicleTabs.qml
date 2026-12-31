import QtQuick
import Victron.GuiPlugins

ListView {
    id: tabs
    property int selectedVehicleIndex: -1
    signal vehiclePicked(int index)

    orientation: ListView.Horizontal
    clip: true
    spacing: 8
    boundsBehavior: Flickable.StopAtBounds
    currentIndex: selectedVehicleIndex
    onSelectedVehicleIndexChanged: {
        if (selectedVehicleIndex >= 0 && selectedVehicleIndex < count)
            positionViewAtIndex(selectedVehicleIndex, ListView.Contain)
    }

    delegate: Rectangle {
        id: tab
        required property int index
        required property string name
        width: Math.min(196, Math.max(136, tabs.width * 0.46))
        height: tabs.height - 2
        radius: 9
        readonly property bool selected: index === tabs.selectedVehicleIndex
        color: selected
            ? Qt.tint(PluginPalette.color_background_primary, Qt.alpha(PluginPalette.color_brand, 0.22))
            : PluginPalette.color_background_primary
        border.width: selected ? 2 : 1
        border.color: selected ? PluginPalette.color_brand : Qt.alpha(PluginPalette.color_font_secondary, 0.25)

        PluginLabel {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            text: tab.name
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            fontSize: 15
            elide: Text.ElideRight
        }

        MouseArea {
            anchors.fill: parent
            onClicked: tabs.vehiclePicked(tab.index)
        }
    }
}
