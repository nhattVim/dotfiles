pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property UPowerDevice primaryDevice: UPower.displayDevice

    readonly property bool available: primaryDevice !== null && primaryDevice.type === UPowerDeviceType.Battery
    readonly property real percentage: available ? (primaryDevice.percentage * 100) : 0
    readonly property bool isCharging: available && primaryDevice.state === UPowerDeviceState.Charging
    readonly property bool isPluggedIn: available && (primaryDevice.state === UPowerDeviceState.Charging || primaryDevice.state === UPowerDeviceState.FullyCharged)
}
