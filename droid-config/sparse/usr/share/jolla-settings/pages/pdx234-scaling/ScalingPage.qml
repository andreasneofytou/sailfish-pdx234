// Display scaling for the Xperia 1 V port. Sailfish sizes its whole interface by
// /desktop/sailfish/silica/theme_pixel_ratio, which ports normally lock; this port
// leaves it unlocked so the value set here (in the user's dconf) wins over the port
// default. Each ratio needs its icon set; the port installs all the ones offered.
import QtQuick 2.0
import Sailfish.Silica 1.0
import Nemo.Configuration 1.0
import Nemo.DBus 2.0

Page {
    id: page

    // ratio, icon folder; 2.25 has no icon set of its own, the 2.5 one is scaled down.
    readonly property var ratios: [1.5, 1.75, 2.0, 2.25, 2.5]
    readonly property var iconDirs: ["z1.5", "z1.75", "z2.0", "z2.5", "z2.5"]
    // What the home screen was started with, to tell whether a restart is needed.
    readonly property real runningRatio: Theme.pixelRatio
    property bool changed: false
    property bool restarting: false

    ConfigurationValue {
        id: ratioValue
        key: "/desktop/sailfish/silica/theme_pixel_ratio"
        defaultValue: Theme.pixelRatio
    }

    ConfigurationValue {
        id: iconValue
        key: "/desktop/sailfish/silica/theme_icon_subdir"
    }

    DBusInterface {
        id: systemd
        bus: DBus.SessionBus
        service: "org.freedesktop.systemd1"
        path: "/org/freedesktop/systemd1"
        iface: "org.freedesktop.systemd1.Manager"
    }

    function choose(i) {
        // Written as a double: Silica reads the ratio as one.
        ratioValue.value = ratios[i] + 0.0
        iconValue.value = iconDirs[i]
        changed = Math.abs(ratios[i] - runningRatio) > 0.01
    }

    function indexOfRatio(r) {
        for (var i = 0; i < ratios.length; i++) {
            if (Math.abs(ratios[i] - r) < 0.01) return i
        }
        return -1
    }

    RemorsePopup { id: remorse }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column
            width: parent.width

            PageHeader {
                title: "Display scaling"
            }

            ComboBox {
                id: combo
                label: "Size of the interface"
                currentIndex: page.indexOfRatio(Number(ratioValue.value))
                menu: ContextMenu {
                    Repeater {
                        model: page.ratios
                        MenuItem {
                            text: modelData === 1.5 ? "Smallest" + " (1.5)"
                                : modelData === 2.5 ? "Largest" + " (2.5)"
                                : modelData.toFixed(2).replace(/0$/, "")
                            onClicked: page.choose(index)
                        }
                    }
                }
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryHighlightColor
                text: "Smaller values fit more on the screen. The new size applies after the home screen restarts, which locks the phone; open apps keep the old size until they are closed and opened again."
            }

            Item { width: 1; height: Theme.paddingLarge }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                enabled: page.changed
                text: "Restart home screen"
                onClicked: remorse.execute("Restarting home screen", function() {
                    // The old home screen keeps running for a few seconds while it shuts
                    // down; cover the page so that wait doesn't look like nothing happened.
                    page.restarting = true
                    systemd.call("RestartUnit", ["lipstick.service", "replace"])
                })
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: page.restarting
        color: Qt.rgba(0, 0, 0, 0.8)

        MouseArea { anchors.fill: parent }  // swallow taps until the screen goes black

        Column {
            anchors.centerIn: parent
            width: parent.width - 2 * Theme.horizontalPageMargin
            spacing: Theme.paddingLarge

            BusyIndicator {
                anchors.horizontalCenter: parent.horizontalCenter
                size: BusyIndicatorSize.Large
                running: page.restarting
            }

            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                color: Theme.highlightColor
                text: "Restarting home screen\u2026\nYou'll need to unlock the phone again."
            }
        }
    }
}
