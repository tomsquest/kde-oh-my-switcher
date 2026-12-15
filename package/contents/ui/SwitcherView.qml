/*
 The switcher's look, without KWin: also loaded by ../../../preview.qml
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

Item {
    id: view

    // {caption, icon, minimized, group}, in display order
    property var rows: []
    property int currentIndex: -1
    // One letter per row, from the second one (the first is the previous
    // window). Colemak, right hand: home row from the index finger (N E I O,
    // then H, the index stretch), then the top row (L U Y J).
    property string hintKeys: "NEIOHLUYJ"
    property real zoom: 1.25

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
        if (key < Qt.Key_A || key > Qt.Key_Z) {
            return -1;
        }
        const row = hintKeys.indexOf(String.fromCharCode(key)) + 1;
        return row > 0 && row < rows.length ? row : -1;
    }

    readonly property int padding: Kirigami.Units.smallSpacing
    readonly property int rowHeight: Math.round(zoom * (Kirigami.Units.gridUnit + 2 * Kirigami.Units.smallSpacing))
    readonly property real fontSize: Kirigami.Theme.defaultFont.pointSize * zoom
    readonly property int blockSpacing: Kirigami.Units.largeSpacing
    readonly property int radius: Kirigami.Units.cornerRadius

    // Consecutive rows of the same group: [{start, count}]
    readonly property var groups: {
        const result = [];
        rows.forEach((row, i) => {
            if (i === 0 || rows[i - 1].group !== row.group) {
                result.push({
                    start: i,
                    count: 0
                });
            }
            result[result.length - 1].count++;
        });
        return result;
    }

    implicitWidth: Kirigami.Units.gridUnit * 30 * zoom
    implicitHeight: blocks.implicitHeight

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
                        model: block.modelData.count

                        Item {
                            id: rowItem
                            required property int index
                            readonly property int rowIndex: block.modelData.start + index
                            readonly property var row: view.rows[rowIndex]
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
                                    readonly property string key: rowItem.rowIndex === 0 ? "↩" : view.hintKeys.charAt(rowItem.rowIndex - 1).toLowerCase()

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
                                    Layout.preferredWidth: Kirigami.Units.iconSizes.small * view.zoom
                                    Layout.preferredHeight: Kirigami.Units.iconSizes.small * view.zoom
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
