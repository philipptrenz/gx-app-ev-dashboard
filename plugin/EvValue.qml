import QtQuick
import Victron.GuiPlugins

PluginDataItem {
    property string vehicleUid: ""
    property string vehiclePath: ""
    uid: vehicleUid.length > 0 ? vehicleUid + vehiclePath : ""
}
