/*
    Pager showing a cached screenshot of each desktop, taken the last time
    it was switched to. Wayland has no live thumbnail API for background
    desktops, so this is the "last screenshot" approximation.
*/
import QtQuick
import QtQuick.Layouts
import QtCore
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import org.kde.plasma.plasma5support as Plasma5Support

import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    readonly property string cacheDir: StandardPaths.writableLocation(StandardPaths.HomeLocation) + "/.cache/deskpager/"

    TaskManager.VirtualDesktopInfo {
        id: virtualDesktopInfo
    }

    // bumped after a desktop switch; appended to Image sources as a query
    // string so they reload once the capture service has written the new PNG
    property int refreshTick: 0

    Connections {
        target: virtualDesktopInfo
        function onCurrentDesktopChanged() { refreshAfterSwitch.restart() }
    }

    Timer {
        id: refreshAfterSwitch
        interval: 1000 // give the capture service time to settle + shoot after landing
        onTriggered: root.refreshTick++
    }

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => disconnectSource(sourceName)
    }

    function switchTo(desktopId) {
        executable.connectSource(
            "qdbus org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.current '" + desktopId + "'"
        )
    }

    preferredRepresentation: fullRepresentation
    compactRepresentation: tilesComponent
    fullRepresentation: tilesComponent

    Component {
        id: tilesComponent

        RowLayout {
            spacing: 2
            implicitHeight: Kirigami.Units.gridUnit * 1.4

            Repeater {
                model: virtualDesktopInfo.desktopIds

                delegate: Rectangle {
                    id: tile
                    required property string modelData
                    required property int index

                    readonly property bool isCurrent: modelData === virtualDesktopInfo.currentDesktop

                    Layout.fillHeight: true
                    Layout.preferredWidth: height * 16 / 9
                    color: Kirigami.Theme.backgroundColor
                    border.width: isCurrent ? 2 : 1
                    border.color: isCurrent ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                    opacity: isCurrent ? 1 : 0.75
                    clip: true

                    Image {
                        anchors.fill: parent
                        anchors.margins: tile.border.width
                        fillMode: Image.PreserveAspectCrop
                        cache: false
                        asynchronous: true
                        source: root.cacheDir + tile.modelData + ".png?" + root.refreshTick
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.switchTo(tile.modelData)
                    }
                }
            }
        }
    }
}
