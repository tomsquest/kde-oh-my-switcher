/*
 The switcher's look, without KWin: also loaded by dev/preview.qml
 with fake windows.

 One block per group of rows (previous window, pinned apps, other apps),
 with empty space between the blocks. The blocks are drawn here, not by the
 Plasma theme: its popup background is translucent, made for the blur that
 KWin only adds behind a whole popup.
 */
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "logic.js" as Logic

Item {
    id: view

    // {caption, icon, minimized, group}, in display order
    property var rows: []
    property int currentIndex: -1
    // One letter per row, from the second one
    property string keys: ""
    property real zoom: 1
    // With too many rows for this height, they get smaller: all of them stay
    // visible
    property real maxHeight: Infinity

    // Dracula, as Wox's theme
    property color blockColor: "#282a36"
    property color borderColor: "#44475a"
    property color textColor: "#f8f8f2"
    property color dimTextColor: "#6272a4"
    property color currentColor: "#44475a"
    property color accentColor: "#bd93f9"

    signal clicked(int index)

    // The row a key selects, or -1
    function rowForKey(key) {
        return Logic.rowForKey(key >= Qt.Key_A && key <= Qt.Key_Z ? String.fromCharCode(key) : "", keys, rows.length);
    }

    readonly property int padding: Kirigami.Units.smallSpacing
    readonly property int baseRowHeight: Kirigami.Units.gridUnit + 2 * Kirigami.Units.smallSpacing
    // The height of everything but the rows
    readonly property int blocksPadding: groups.length * 2 * padding + Math.max(0, groups.length - 1) * blockSpacing
    readonly property int rowHeight: Math.max(1, Math.min(Math.round(zoom * baseRowHeight), Math.floor((maxHeight - blocksPadding) / Math.max(1, rows.length))))
    readonly property real rowZoom: Math.min(zoom, rowHeight / baseRowHeight)
    readonly property real fontSize: Kirigami.Theme.defaultFont.pointSize * rowZoom
    readonly property int blockSpacing: Kirigami.Units.largeSpacing
    readonly property int radius: Kirigami.Units.cornerRadius

    readonly property var groups: Logic.groupRows(rows)

    implicitWidth: Kirigami.Units.gridUnit * 30 * zoom
    // Computed, not blocks.implicitHeight: the column lays itself out later, and
    // the dialog would keep the previous height
    implicitHeight: rows.length * rowHeight + blocksPadding

    // With the NVIDIA driver, KWin sometimes shows an older frame of the list.
    // Nothing changes between two steps, so it would stay, with the wrong row
    // selected: draw a few more frames to replace it.
    onCurrentIndexChanged: redraw.restart()
    onRowsChanged: redraw.restart()

    FrameAnimation {
        id: redraw
        onTriggered: {
            view.Window.window?.update();
            if (currentFrame >= 5) {
                stop();
            }
        }
    }

    // On opening, count them from the first frame shown: the window may take
    // longer than that to appear
    Connections {
        property bool opening: false

        target: view.Window.window
        function onVisibleChanged() {
            opening = view.Window.window.visible;
        }
        function onFrameSwapped() {
            if (opening) {
                opening = false;
                redraw.restart();
            }
        }
    }

    Column {
        id: blocks
        width: view.width
        spacing: view.blockSpacing

        Repeater {
            model: view.groups

            Rectangle {
                id: block
                required property var modelData

                width: blocks.width
                height: blockRows.implicitHeight + 2 * view.padding
                radius: view.radius + view.padding
                color: view.blockColor
                border.color: view.borderColor

                Column {
                    id: blockRows
                    x: view.padding
                    y: view.padding
                    width: block.width - 2 * view.padding

                    Repeater {
                        model: block.modelData.rows.length

                        Item {
                            id: rowItem
                            required property int index
                            readonly property int rowIndex: block.modelData.start + index
                            readonly property var row: block.modelData.rows[index]
                            readonly property bool current: rowIndex === view.currentIndex

                            width: blockRows.width
                            height: view.rowHeight

                            Rectangle {
                                anchors.fill: parent
                                visible: rowItem.current
                                radius: view.radius
                                color: view.currentColor

                                // Wox's active row indicator
                                Rectangle {
                                    anchors {
                                        left: parent.left
                                        top: parent.top
                                        bottom: parent.bottom
                                        margins: view.padding
                                    }
                                    width: 4
                                    radius: 2
                                    color: view.accentColor
                                }
                            }

                            RowLayout {
                                anchors {
                                    fill: parent
                                    leftMargin: 3 * view.padding
                                    rightMargin: 2 * view.padding
                                }
                                opacity: rowItem.row.minimized ? 0.6 : 1.0
                                spacing: 2 * Kirigami.Units.smallSpacing

                                // The shortcut, as a keycap
                                Rectangle {
                                    readonly property string key: rowItem.rowIndex === 0 ? "↩" : Logic.keyForRow(rowItem.rowIndex, view.keys).toLowerCase()

                                    // Hidden, not removed: the icons stay aligned
                                    opacity: key !== "" ? 1 : 0
                                    radius: view.radius
                                    color: view.currentColor
                                    border.color: view.dimTextColor
                                    Layout.preferredWidth: Math.round(view.rowHeight * 0.75)
                                    Layout.preferredHeight: Math.round(view.rowHeight * 0.75)
                                    Layout.rightMargin: Kirigami.Units.largeSpacing

                                    Text {
                                        anchors.centerIn: parent
                                        text: parent.key
                                        color: view.textColor
                                        font.family: "JetBrains Mono"
                                        font.weight: Font.DemiBold
                                        font.pointSize: view.fontSize * 0.85
                                    }
                                }
                                Kirigami.Icon {
                                    source: rowItem.row.icon
                                    Layout.preferredWidth: Kirigami.Units.iconSizes.small * view.rowZoom
                                    Layout.preferredHeight: Kirigami.Units.iconSizes.small * view.rowZoom
                                }
                                Text {
                                    text: rowItem.row.minimized ? "(" + rowItem.row.caption + ")" : rowItem.row.caption
                                    textFormat: Text.PlainText
                                    color: view.textColor
                                    font.pointSize: view.fontSize
                                    elide: Text.ElideMiddle
                                    Layout.fillWidth: true
                                }
                            }

                            TapHandler {
                                onTapped: view.clicked(rowItem.rowIndex)
                            }
                        }
                    }
                }
            }
        }
    }
}
