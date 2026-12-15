import QtQuick
import QtTest
import "../package/contents/ui"

TestCase {
    name: "SwitcherView"
    when: windowShown
    visible: true
    width: 800
    height: 600

    SwitcherView {
        id: view
        width: implicitWidth
        height: implicitHeight
        currentIndex: 0
    }

    function init() {
        view.currentIndex = 0;
        view.zoom = 1;
        view.maxHeight = Infinity;
        view.rows = ["previous", "pinned", "others", "others"].map((group, i) => ({
                    caption: "window " + i,
                    icon: "",
                    minimized: i === 2,
                    group: group,
                    key: ["", "N", "E", ""][i]
                }));
        // The new rows are only in place, for a click, once drawn
        waitForRendering(view);
    }

    SignalSpy {
        id: clicked
        target: view
        signalName: "clicked"
    }

    function texts(item) {
        const result = item.text === undefined ? [] : [item.text];
        for (const child of item.children) {
            result.push(...texts(child));
        }
        return result;
    }

    // One letter per row, and none left for the last one
    function test_texts() {
        compare(texts(view), ["↩", "window 0", "n", "window 1", "e", "(window 2)", "", "window 3"]);
    }

    // The computed height is the one of the blocks
    function test_height() {
        compare(view.implicitHeight, view.childrenRect.height);
        view.zoom = 2;
        tryVerify(() => view.childrenRect.height === view.implicitHeight);
    }

    function test_maxHeight() {
        view.zoom = 4;
        verify(view.implicitHeight > 200);
        view.maxHeight = 200;
        verify(view.implicitHeight <= 200);
        verify(view.rowZoom < 4);
        tryVerify(() => view.childrenRect.height === view.implicitHeight);
    }

    // The rows that go away must not be read again
    function test_fewerRows() {
        failOnWarning(/TypeError/);
        view.rows = view.rows.slice(0, 1);
        compare(texts(view), ["↩", "window 0"]);
    }

    SignalSpy {
        id: frames
        target: view.Window.window
        signalName: "frameSwapped"
    }

    // One frame would be enough to draw the step: see redraw in SwitcherView
    function test_redrawAfterStep() {
        // Once the frames of init are drawn
        wait(300);
        frames.clear();
        view.currentIndex = 1;
        wait(300);
        verify(frames.count >= 5, frames.count + " frames");
        verify(frames.count < 10, "it stops: " + frames.count + " frames");
    }

    function test_rowForKey() {
        compare(view.rowForKey(Qt.Key_E), 2);
        compare(view.rowForKey(Qt.Key_Escape), -1);
    }

    function test_click() {
        clicked.clear();
        mouseClick(view, view.width / 2, view.height - view.rowHeight / 2);
        compare(clicked.count, 1);
        compare(clicked.signalArguments[0][0], 3);
    }
}
