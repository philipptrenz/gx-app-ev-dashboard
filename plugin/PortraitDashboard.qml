import QtQuick
import Victron.GuiPlugins

Item {
    id: phone
    required property var ev
    required property var evModel
    signal vehiclePicked(int index)

    readonly property real sideMargin: Math.max(10, Math.min(24, width * 0.04))
    readonly property real cardGap: 12
    readonly property color secondaryText: PluginPalette.color_font_secondary

    Rectangle {
        anchors.fill: parent
        color: PluginPalette.color_background_page
    }

    // Fixed, independently horizontally scrollable vehicle selector.
    VehicleTabs {
        id: phoneTabs
        x: phone.sideMargin
        y: 3
        width: Math.max(0, phone.width - 2 * phone.sideMargin)
        height: visible ? 48 : 0
        visible: phone.evModel.count > 1
        model: phone.evModel
        selectedVehicleIndex: phone.ev.vehicleIndex
        onVehiclePicked: function(index) { phone.vehiclePicked(index) }
    }

    // Width-based layout; shorter phones scroll instead of shrinking the type.
    Flickable {
        id: scroller
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: phoneTabs.bottom
        anchors.topMargin: phoneTabs.visible ? 6 : 0
        anchors.bottom: parent.bottom
        clip: true
        contentWidth: width
        contentHeight: stack.implicitHeight + 20
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        Column {
            id: stack
            x: phone.sideMargin
            y: 7
            width: Math.max(0, scroller.width - 2 * phone.sideMargin)
            spacing: phone.cardGap

            Rectangle {
                id: hero
                width: stack.width
                readonly property real imageHeight: Math.max(150, Math.min(290, width * 0.59))
                height: 205 + imageHeight + 35
                radius: 16
                gradient: Gradient {
                    GradientStop { position: 0; color: PluginPalette.color_background_primary }
                    GradientStop {
                        position: 1
                        color: Qt.tint(PluginPalette.color_background_primary, Qt.alpha(phone.ev.accent, 0.12))
                    }
                }

                PluginLabel {
                    x: 16; y: 16; width: hero.width - 32
                    text: phone.ev.displayName
                    fontSize: 25
                    elide: Text.ElideRight
                }
                Rectangle {
                    x: 17; y: 56; width: 9; height: 9; radius: 5
                    color: phone.ev.stale ? PluginPalette.color_warning : phone.ev.accent
                }
                PluginLabel {
                    x: 33; y: 51; width: hero.width - 49
                    text: phone.ev.stateLabel()
                    color: phone.ev.stale ? PluginPalette.color_warning : phone.ev.accent
                    fontSize: 15
                    elide: Text.ElideRight
                }

                PluginLabel {
                    id: socText
                    x: 16; y: 76; width: (hero.width - 32) * 0.60
                    text: phone.ev.socAvailable ? phone.ev.batteryPct.toFixed(0) + "%" : "—%"
                    fontSize: Math.min(50, Math.max(34, width * 0.25))
                    elide: Text.ElideRight
                }
                PluginLabel {
                    x: 17; y: 139; width: socText.width
                    text: "Battery charge"
                    fontSize: 13
                    color: phone.secondaryText
                }
                PluginLabel {
                    id: rangeText
                    x: hero.width * 0.60; y: 91; width: hero.width - x - 16
                    text: phone.ev.metric(phone.ev.remainingKm, 0, "km")
                    fontSize: Math.min(29, Math.max(19, width * 0.19))
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                }
                PluginLabel {
                    x: rangeText.x; y: 139; width: rangeText.width
                    text: "Range"
                    fontSize: 13
                    color: phone.secondaryText
                    horizontalAlignment: Text.AlignRight
                }
                Rectangle {
                    id: batteryTrack
                    x: 16; y: 161; width: hero.width - 32; height: 12
                    radius: 6
                    color: Qt.tint(PluginPalette.color_background_primary, Qt.alpha(phone.secondaryText, 0.27))
                    Rectangle {
                        width: phone.ev.socAvailable ? parent.width * phone.ev.batteryPct / 100 : 0
                        height: parent.height
                        radius: 6
                        color: phone.ev.accent
                    }
                    Rectangle {
                        visible: phone.ev.validTarget
                        width: 2; height: parent.height
                        x: Math.max(0, Math.min(parent.width - width, parent.width * phone.ev.targetPct / 100 - 1))
                        color: PluginPalette.color_font_primary
                    }
                }
                PluginLabel {
                    x: 16; y: 184; width: hero.width - 32
                    visible: phone.ev.validTarget
                    text: phone.ev.validTarget ? "Target " + phone.ev.targetPct.toFixed(0) + "%" : ""
                    fontSize: 13
                    color: phone.secondaryText
                    horizontalAlignment: Text.AlignRight
                }
                Image {
                    id: car
                    x: 8; y: 205
                    width: hero.width - 16
                    height: hero.imageHeight
                    source: phone.ev.isKiaEV3 ? Qt.resolvedUrl("kia-ev3.png") : ""
                    fillMode: Image.PreserveAspectFit
                    visible: phone.ev.isKiaEV3
                    asynchronous: true
                    smooth: true
                }
                PluginLabel {
                    anchors.centerIn: car
                    visible: !phone.ev.isKiaEV3 || car.status === Image.Error
                    text: phone.ev.vehicleModelLabel
                    fontSize: 44
                    color: phone.secondaryText
                }
                PluginLabel {
                    x: 16; y: hero.height - 25; width: hero.width - 32
                    text: phone.ev.siteStatus
                    fontSize: 13
                    color: phone.secondaryText
                    elide: Text.ElideRight
                }
            }

            // Charging-only row collapses when the vehicle is not charging.
            Row {
                visible: phone.ev.showTimeToTarget
                width: stack.width
                height: visible ? 90 : 0
                spacing: phone.cardGap
                MetricTile {
                    width: (parent.width - parent.spacing) / 2
                    height: parent.height
                    label: "AC power"
                    reading: phone.ev.metric(phone.ev.powerWatts / 1000, 1, "kW")
                    detail: "Vehicle"
                }
                MetricTile {
                    width: (parent.width - parent.spacing) / 2
                    height: parent.height
                    visible: phone.ev.showTimeToTarget
                    label: "Time to target"
                    reading: phone.ev.estimatedTimeAvailable ? "~ " + phone.ev.durationText(phone.ev.minutesRemaining) :
                        (phone.ev.socAvailable && phone.ev.validTarget && phone.ev.batteryPct >= phone.ev.targetPct ? "Reached" : "—")
                    detail: phone.ev.estimatedTimeAvailable ? "Estimated" : "Not reported"
                }
            }

            Row {
                width: stack.width
                height: 90
                spacing: phone.cardGap
                MetricTile {
                    width: (parent.width - parent.spacing) / 2
                    height: parent.height
                    label: "Odometer"
                    reading: phone.ev.odometerText()
                }
                MetricTile {
                    width: (parent.width - parent.spacing) / 2
                    height: parent.height
                    label: "Battery capacity"
                    reading: phone.ev.metric(phone.ev.capacityKwh, 0, "kWh")
                    detail: "Reported"
                }
            }

            Item {
                width: stack.width
                height: 34
                PluginLabel {
                    x: 5; y: 6; width: parent.width - 8
                    color: phone.ev.stale ? PluginPalette.color_warning : phone.secondaryText
                    text: (phone.ev.stale ? "Last known data · " : "") + phone.ev.freshnessText()
                    fontSize: 13
                    elide: Text.ElideRight
                }
            }
        }
        Rectangle {
            // Small position indicator, shown only when there is more to scroll.
            parent: scroller
            visible: scroller.contentHeight > scroller.height && scroller.moving
            x: scroller.width - 4
            y: scroller.visibleArea.yPosition * scroller.height
            width: 3
            height: Math.max(18, scroller.visibleArea.heightRatio * scroller.height)
            radius: 2
            color: Qt.alpha(phone.secondaryText, 0.7)
            z: 5
        }
    }
}
