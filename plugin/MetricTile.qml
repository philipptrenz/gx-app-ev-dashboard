import QtQuick
import Victron.GuiPlugins

Rectangle {
    id: tile
    property string label: ""
    property string reading: ""
    property string detail: ""
    readonly property real inset: Math.min(16, Math.max(12, width * 0.075))
    radius: 12
    color: PluginPalette.color_background_primary
    border.width: 1
    border.color: Qt.tint(color, Qt.alpha(PluginPalette.color_font_secondary, 0.18))
    PluginLabel {
        x: tile.inset; y: 12; width: parent.width - 2 * tile.inset
        text: tile.label
        color: PluginPalette.color_font_secondary
        fontSize: 13
        elide: Text.ElideRight
    }
    PluginLabel {
        id: readingLabel
        x: tile.inset; y: 34; width: parent.width - 2 * tile.inset
        text: tile.reading
        fontSize: Math.min(24, Math.max(19, width * 0.19))
        elide: Text.ElideRight
    }
    PluginLabel {
        x: tile.inset; width: parent.width - 2 * tile.inset
        anchors.top: readingLabel.bottom
        anchors.topMargin: 0
        text: tile.detail
        color: PluginPalette.color_font_secondary
        fontSize: 12
        elide: Text.ElideRight
    }
}
