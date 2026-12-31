import QtQuick
import Victron.GuiPlugins

ListView {
    id: tabs
    property int selectedVehicleIndex: -1
    signal vehiclePicked(int index)

    readonly property real minTabWidth: 120
    readonly property real tabWidth: count > 0 ? Math.max(minTabWidth, width / count) : width

    orientation: ListView.Horizontal
    clip: true
    spacing: 0
    boundsBehavior: Flickable.StopAtBounds
    currentIndex: selectedVehicleIndex
    highlightFollowsCurrentItem: true
    highlightMoveDuration: 180
    highlightResizeDuration: 0
    onSelectedVehicleIndexChanged: {
        if (selectedVehicleIndex >= 0 && selectedVehicleIndex < count)
            positionViewAtIndex(selectedVehicleIndex, ListView.Contain)
    }

    // Spans the scrolled content so the baseline stays continuous under all tabs.
    Rectangle {
        parent: tabs.contentItem
        x: 0
        y: tabs.height - height
        z: -1
        width: Math.max(tabs.width, tabs.contentWidth)
        height: 1
        color: Qt.alpha(PluginPalette.color_font_secondary, 0.3)
    }

    highlight: Item {
        z: 2
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            height: 3
            radius: 1.5
            color: PluginPalette.color_brand
        }
    }

    delegate: Item {
        id: tab
        required property int index
        required property string name
        readonly property bool selected: index === tabs.selectedVehicleIndex
        width: tabs.tabWidth
        height: tabs.height

        PluginLabel {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            anchors.bottomMargin: 3
            text: tab.name
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            fontSize: 15
            color: tab.selected ? PluginPalette.color_font_primary : PluginPalette.color_font_secondary
            elide: Text.ElideRight
        }

        MouseArea {
            anchors.fill: parent
            onClicked: tabs.vehiclePicked(tab.index)
        }
    }
}
