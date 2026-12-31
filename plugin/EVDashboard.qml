import QtQuick
import Victron.GuiPlugins

PluginPage {
    id: root
    title: "EVs"
    focusPolicy: vehicles.count > 1 ? Qt.TabFocus : Qt.NoFocus

    // PluginDeviceModel returns the EVs sorted alphabetically by display name.
    PluginDeviceModel {
        id: vehicles
        serviceTypes: ["ev"]
    }
    property string preferredVehicle: ""
    property int modelSerial: 0
    Connections {
        target: vehicles
        function onDataChanged() { root.modelSerial += 1 }
        function onRowsMoved() { root.modelSerial += 1 }
        function onModelReset() { root.modelSerial += 1 }
    }
    function selectedIndex() {
        var serial = modelSerial
        for (var i = 0; i < vehicles.count; i++) {
            if (vehicles.serviceUidAt(i) === preferredVehicle) return i
        }
        return vehicles.count > 0 ? 0 : -1
    }
    readonly property int vehicleIndex: selectedIndex()
    readonly property string vehicleUid: {
        var revision = modelSerial
        var count = vehicles.count
        return vehicleIndex >= 0 && vehicleIndex < count ? vehicles.serviceUidAt(vehicleIndex) : ""
    }
    readonly property string displayName: {
        var revision = modelSerial
        var count = vehicles.count
        if (vehicleIndex < 0 || vehicleIndex >= count) return "No vehicle found"
        return vehicles.nameAt(vehicleIndex) || "Electric vehicle"
    }
    function chooseVehicle(index) {
        if (index >= 0 && index < vehicles.count)
            preferredVehicle = vehicles.serviceUidAt(index)
    }
    Keys.onLeftPressed: function(event) {
        if (vehicles.count > 1) {
            chooseVehicle((vehicleIndex + vehicles.count - 1) % vehicles.count)
            event.accepted = true
        }
    }
    Keys.onRightPressed: function(event) {
        if (vehicles.count > 1) {
            chooseVehicle((vehicleIndex + 1) % vehicles.count)
            event.accepted = true
        }
    }

    EvValue { id: soc; vehicleUid: root.vehicleUid; vehiclePath: "/Soc" }
    EvValue { id: range; vehicleUid: root.vehicleUid; vehiclePath: "/RangeToGo" }
    EvValue { id: target; vehicleUid: root.vehicleUid; vehiclePath: "/TargetSoc" }
    EvValue { id: capacity; vehicleUid: root.vehicleUid; vehiclePath: "/BatteryCapacity" }
    EvValue { id: acPower; vehicleUid: root.vehicleUid; vehiclePath: "/Ac/Power" }
    EvValue { id: chargeState; vehicleUid: root.vehicleUid; vehiclePath: "/ChargingState" }
    EvValue { id: odometer; vehicleUid: root.vehicleUid; vehiclePath: "/Odometer" }
    EvValue { id: atSite; vehicleUid: root.vehicleUid; vehiclePath: "/AtSite" }
    EvValue { id: connected; vehicleUid: root.vehicleUid; vehiclePath: "/Connected" }
    EvValue { id: brand; vehicleUid: root.vehicleUid; vehiclePath: "/Brand" }
    EvValue { id: vehicleModelName; vehicleUid: root.vehicleUid; vehiclePath: "/Model" }
    readonly property bool isKiaEV3: vehicleIndex >= 0 && (
        (brand.valid && vehicleModelName.valid && String(brand.value).toLowerCase() === "kia"
          && String(vehicleModelName.value).toLowerCase() === "ev3") ||
        ((!brand.valid || !vehicleModelName.valid) && displayName.toLowerCase().indexOf("kia ev3") >= 0))
    EvValue { id: contact; vehicleUid: root.vehicleUid; vehiclePath: "/LastUpdated/EvContact" }

    property double nowMillis: Date.now()
    Timer {
        interval: 30000
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: root.nowMillis = Date.now()
    }

    function numberOrNaN(item) {
        if (!item.valid || item.value === null || item.value === undefined ||
                item.value === "" || !isFinite(Number(item.value)))
            return NaN
        return Number(item.value)
    }

    readonly property real batteryPct: numberOrNaN(soc)
    readonly property real targetPct: numberOrNaN(target)
    readonly property real powerWatts: numberOrNaN(acPower)
    readonly property real remainingKm: numberOrNaN(range)
    readonly property real capacityKwh: numberOrNaN(capacity)
    readonly property real odoKm: numberOrNaN(odometer)
    readonly property real stateCode: numberOrNaN(chargeState)
    readonly property real contactSeconds: numberOrNaN(contact)
    readonly property bool isCharging: stateCode === 3
    readonly property bool socAvailable: isFinite(batteryPct) && batteryPct >= 0 && batteryPct <= 100
    readonly property bool validTarget: isFinite(targetPct) && targetPct >= 0 && targetPct <= 100
    readonly property bool dataAvailable: socAvailable || isFinite(stateCode) || isFinite(remainingKm)
    readonly property bool disconnected: connected.valid && Number(connected.value) === 0
    readonly property real ageMinutes: contactSeconds > 0
        && contactSeconds * 1000 <= nowMillis + 300000
        ? Math.max(0, (nowMillis - contactSeconds * 1000) / 60000) : NaN
    readonly property bool stale: disconnected || (isFinite(ageMinutes) && ageMinutes > 60)
    readonly property bool showTimeToTarget: isCharging && !disconnected
    readonly property bool estimatedTimeAvailable: isCharging && !stale && isFinite(ageMinutes)
        && powerWatts > 100 && capacityKwh > 0 && socAvailable && validTarget && targetPct > batteryPct
    // Approximate AC-to-battery efficiency; not an OEM-reported ETA.
    readonly property real minutesRemaining: estimatedTimeAvailable
        ? Math.ceil((targetPct - batteryPct) / 100 * capacityKwh / (powerWatts / 1000 * 0.90) * 60) : NaN

    function durationText(minutes) {
        if (!isFinite(minutes) || minutes < 0) return "—"
        var rounded = Math.ceil(minutes)
        var h = Math.floor(rounded / 60)
        var m = rounded % 60
        return (h > 0 ? h + "h " : "") + m + "m"
    }
    function stateLabel() {
        if (!dataAvailable) return "Waiting for vehicle"
        if (disconnected) return "Vehicle offline"
        switch (stateCode) {
        case 0: return "Not charging"
        case 1: return "Low power mode"
        case 3: return "Charging"
        case 244: return "Sustain"
        case 245: return "Wake up"
        case 250: return "Blocked"
        case 255: return "Unavailable"
        case 256: return "Discharging"
        case 259: return "Scheduled"
        default: return "State unavailable"
        }
    }
    function freshnessText() {
        if (!dataAvailable) return "Waiting for data"
        if (!isFinite(ageMinutes)) return "Update time unavailable"
        if (ageMinutes < 1) return "Updated just now"
        if (ageMinutes < 60) return "Updated " + Math.floor(ageMinutes) + "m ago"
        if (ageMinutes < 1440) return "Updated " + Math.floor(ageMinutes / 60) + "h ago"
        return "Updated " + Math.floor(ageMinutes / 1440) + "d ago"
    }
    function metric(n, decimals, units) {
        return isFinite(n) && n >= 0 ? n.toFixed(decimals) + (units ? " " + units : "") : "—"
    }

    function odometerText() {
        if (!isFinite(odoKm) || odoKm < 0) return "—"
        return odoKm.toFixed(0).replace(/\B(?=(\d{3})+(?!\d))/g, ".") + " km"
    }

    readonly property bool portraitLayout: PluginPalette.orientation === Qt.PortraitOrientation || root.height > root.width
    readonly property string vehicleModelLabel: vehicleIndex < 0 ? "—" : (vehicleModelName.valid ? String(vehicleModelName.value) : "EV")
    readonly property string siteStatus: vehicleIndex < 0 ? "" : atSite.valid
        ? (Number(atSite.value) === 1 ? "At site" : "Away from site") : "Site status unavailable"
    readonly property color accent: isCharging && !stale ? PluginPalette.color_success : PluginPalette.color_brand
    readonly property color subtle: PluginPalette.color_font_secondary

    Item {
        id: frame
        visible: !root.portraitLayout
        // Fit the design height to the page and stretch the width, so the content spans the page
        // like Overview and Settings do. Margins match gui-v2's page_content_horizontalMargin.
        readonly property real designHeight: 394 + (vehicles.count > 1 ? 46 : 0)
        readonly property real fitScale: Math.max(0.01, root.height / designHeight)
        readonly property real pageMargin: (root.width >= 1000 ? 40 : 24) / fitScale
        readonly property real gap: 12
        readonly property real innerWidth: width - 2 * pageMargin
        width: root.width / fitScale
        height: designHeight
        anchors.centerIn: parent
        scale: fitScale

        VehicleTabs {
            x: frame.pageMargin; y: 3; width: frame.innerWidth; height: 39
            visible: vehicles.count > 1
            model: vehicles
            selectedVehicleIndex: root.vehicleIndex
            onVehiclePicked: function(index) { root.chooseVehicle(index) }
        }

    Item {
        id: dashboard
        x: 0
        y: vehicles.count > 1 ? 46 : 0
        width: frame.width
        height: 394
        Rectangle {
            anchors.fill: parent
            color: PluginPalette.color_background_page
        }

        // Separate vehicle stage and battery information, rather than copying the OEM layout.
        Rectangle {
            id: stage
            x: frame.pageMargin; y: 10
            width: Math.round((frame.innerWidth - frame.gap) * 0.576)
            height: 250
            radius: 15
            gradient: Gradient {
                GradientStop { position: 0; color: PluginPalette.color_background_primary }
                GradientStop { position: 1; color: Qt.tint(PluginPalette.color_background_primary, Qt.alpha(root.accent, 0.13)) }
            }

            PluginLabel {
                x: 18; y: 14; width: parent.width - 36
                text: root.displayName
                fontSize: 25
                elide: Text.ElideRight
            }
            PluginLabel {
                x: 18; y: 47; width: parent.width - 36
                text: root.vehicleIndex < 0 ? "Connect an EV in VRM" : "Electric vehicle"
                color: root.subtle
                fontSize: 12
            }

            Image {
                id: vehicleImage
                x: 25; y: 62
                width: parent.width - 50
                height: parent.height - 92
                source: root.isKiaEV3 ? Qt.resolvedUrl("kia-ev3.png") : ""
                visible: root.isKiaEV3
                fillMode: Image.PreserveAspectFit
                smooth: true
                asynchronous: true
            }
            PluginLabel {
                anchors.centerIn: vehicleImage
                visible: !root.isKiaEV3 || vehicleImage.status === Image.Error
                text: root.vehicleModelLabel
                color: root.subtle
                fontSize: 48
            }

            PluginLabel {
                x: 18; y: parent.height - 26
                width: parent.width - 36
                text: root.siteStatus
                fontSize: 12
                color: root.subtle
            }
        }

        Rectangle {
            id: batteryPanel
            readonly property int contentOffset: root.showTimeToTarget ? 0 : 28
            x: stage.x + stage.width + frame.gap
            y: 10
            width: frame.innerWidth - stage.width - frame.gap
            height: 250
            radius: 15
            color: PluginPalette.color_background_primary

            Rectangle {
                x: 18; y: 16 + batteryPanel.contentOffset; width: 9; height: 9; radius: 5
                color: root.stale ? PluginPalette.color_warning : root.accent
            }
            PluginLabel {
                x: 34; y: 12 + batteryPanel.contentOffset; width: parent.width - 52
                text: root.stateLabel()
                color: root.stale ? PluginPalette.color_warning : root.accent
                fontSize: 15
                elide: Text.ElideRight
            }

            PluginLabel {
                x: 18; y: 40 + batteryPanel.contentOffset; width: parent.width - 36
                text: root.socAvailable ? root.batteryPct.toFixed(0) + "%" : "—%"
                fontSize: 53
            }
            PluginLabel {
                x: 20; y: 110 + batteryPanel.contentOffset
                text: "BATTERY CHARGE"
                color: root.subtle
                fontSize: 12
            }
            Rectangle {
                x: 20; y: 137 + batteryPanel.contentOffset; width: parent.width - 40; height: 12; radius: 6
                color: Qt.tint(PluginPalette.color_background_primary, Qt.alpha(root.subtle, 0.27))
                Rectangle {
                    width: root.socAvailable ? parent.width * root.batteryPct / 100 : 0
                    height: parent.height; radius: 6
                    color: root.accent
                }
                Rectangle {
                    visible: root.validTarget
                    x: Math.max(0, Math.min(parent.width - width, parent.width * root.targetPct / 100 - 1))
                    width: 2; height: parent.height
                    color: PluginPalette.color_font_primary
                }
            }
            PluginLabel {
                x: 20; y: 158 + batteryPanel.contentOffset; width: parent.width - 40
                visible: root.validTarget
                text: root.validTarget ? "Target  " + root.targetPct.toFixed(0) + "%" : ""
                fontSize: 14
                color: root.subtle
            }
            Rectangle {
                visible: root.showTimeToTarget
                x: 18; y: 187; width: parent.width - 36; height: 1
                color: Qt.alpha(root.subtle, 0.25)
            }
            PluginLabel {
                visible: root.showTimeToTarget
                x: 20; y: 198; width: parent.width - 40
                text: root.estimatedTimeAvailable ? "~ " + root.durationText(root.minutesRemaining) + " to target" :
                    (root.socAvailable && root.validTarget && root.batteryPct >= root.targetPct ? "Target reached" : "Time to target unavailable")
                fontSize: 19
                elide: Text.ElideRight
            }
            PluginLabel {
                visible: root.showTimeToTarget
                x: 20; y: 226; width: parent.width - 40
                text: root.estimatedTimeAvailable ? "Estimated at current AC power" : "Based on available vehicle data"
                fontSize: 11
                color: root.subtle
                elide: Text.ElideRight
            }
        }

        readonly property real tileWidth: root.showTimeToTarget
            ? (frame.innerWidth - 2 * frame.gap) / 3 : (frame.innerWidth - frame.gap) / 2
        MetricTile {
            x: frame.pageMargin; y: 272
            width: dashboard.tileWidth; height: 90
            label: "Range"; reading: root.metric(root.remainingKm, 0, "km"); detail: "Reported"
        }
        MetricTile {
            visible: root.showTimeToTarget
            x: frame.pageMargin + dashboard.tileWidth + frame.gap
            y: 272
            width: dashboard.tileWidth; height: 90
            label: "AC power"
            reading: root.metric(root.powerWatts / 1000, 1, "kW")
            detail: "Vehicle"
        }
        MetricTile {
            x: frame.pageMargin + (root.showTimeToTarget ? 2 : 1) * (dashboard.tileWidth + frame.gap)
            y: 272
            width: dashboard.tileWidth; height: 90
            label: "Odometer"
            reading: root.odometerText()
            detail: isFinite(root.capacityKwh) ? root.capacityKwh.toFixed(0) + " kWh battery" : "Vehicle distance"
        }
        PluginLabel {
            x: frame.pageMargin + 4; y: 374
            width: frame.innerWidth - 8
            text: (root.stale ? "Last known data  ·  " : "") + root.freshnessText()
            color: root.stale ? PluginPalette.color_warning : root.subtle
            fontSize: 12
            elide: Text.ElideRight
        }

    }
}
    PortraitDashboard {
        anchors.fill: parent
        visible: root.portraitLayout
        ev: root
        evModel: vehicles
        onVehiclePicked: function(index) { root.chooseVehicle(index) }
    }
}
